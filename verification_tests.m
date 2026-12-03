%% 

clear; close all;
record = '100';   %which file is being tested on: only have 100, 101, 103, and 106 in data folder right now
dataDir = 'data';
durationSec = 300;      % first 5 minutes
trainSec = 60;          % template built from the first 60 seconds

%% Step 1: load_ecg


[x, Fs, tm, beatLoc, beatType] = load_ecg(record, dataDir, durationSec);

fprintf('Step 1: Fs = %d Hz, %d samples, %d beats\n', Fs, numel(x), numel(beatLoc));

% Count each beat type (base MATLAB, no toolbox needed)
[types, ~, typeIdx] = unique(beatType);
counts = accumarray(typeIdx, 1);
for k = 1:numel(types)
    fprintf('   %c: %d\n', types(k), counts(k));
end

show = beatLoc <= 10*Fs;
figure('Name', 'Step 1: load_ecg')
plot(tm(1:10*Fs), x(1:10*Fs)); hold on
plot(tm(beatLoc(show)), x(beatLoc(show)), 'ro')
xlabel('Time (s)'); ylabel('mV'); title(['Record ' record ', first 10 s'])

%% Step 2: preprocess_ecg


[xClean, baseline] = preprocess_ecg(x, Fs);

idx = 1:10*Fs;
figure('Name', 'Step 2: preprocess_ecg')
subplot(2,1,1)
plot(tm(idx), x(idx)); hold on
plot(tm(idx), baseline(idx), 'r', 'LineWidth', 1.5)
title('Raw ECG with estimated baseline'); ylabel('mV')

subplot(2,1,2)
plot(tm(idx), xClean(idx)); hold on
plot(tm(beatLoc(show)), xClean(beatLoc(show)), 'ro')
title('After baseline removal'); xlabel('Time (s)'); ylabel('mV')

%% Step 3: build_template


[h, beats, info] = build_template(xClean, Fs, beatLoc, beatType, trainSec);

fprintf('Step 3: template built from %d beats, length %d samples\n', ...
        info.nBeats, numel(h));
fprintf('   Energy check: sum(h.^2) = %.4f\n', sum(h.^2));

% Time axis in ms, centered on the R-peak (works for any window length)
n = size(beats, 2);
t_ms = ((1:n) - (n+1)/2) / Fs * 1000;

figure('Name', 'Step 3: build_template')
plot(t_ms, beats', 'Color', [0.8 0.8 0.8]); hold on
plot(t_ms, info.rawTemplate, 'r', 'LineWidth', 2)
xlabel('Time from R-peak (ms)'); ylabel('mV')
title('Individual normal beats (gray) and average template (red)')

%% Step 4: add_noise

rng(1);                                  
snrs = [20 5 0 -5];
idx = 1:5*Fs;                             % first 5 seconds

fprintf('Step 4:\n');
figure('Name', 'Step 4: add_noise')
for k = 1:numel(snrs)
    [xNoisy, sigma] = add_noise(xClean, snrs(k));
    measured = 10*log10(mean(xClean.^2) / var(xNoisy - xClean));
    fprintf('   target %3d dB -> measured %6.2f dB (sigma = %.3f mV)\n', ...
            snrs(k), measured, sigma);

    subplot(numel(snrs), 1, k)
    plot(tm(idx), xNoisy(idx))
    title(sprintf('SNR = %d dB', snrs(k)))
end
xlabel('Time (s)')

%% Step 5: matched_filter

% (a) Alignment: on the clean signal, find where y peaks near each beat
yClean = matched_filter(xClean, h);
testBeats = beatLoc(beatLoc > info.trainEnd + 20 & beatLoc < numel(x) - 20);
offsets = zeros(size(testBeats));
for k = 1:numel(testBeats)
    [~, i] = max(yClean(testBeats(k)-20 : testBeats(k)+20));
    offsets(k) = i - 21;                  % 0 means exactly on the R-peak
end
fprintf('Step 5: peak offset from R-peak: mean %.2f, max |%d| samples\n', ...
        mean(offsets), max(abs(offsets)));

% (b) Noise-only output should have std = sigma (unit-energy template)
sigmaTest = 0.1;
yNoise = matched_filter(sigmaTest * randn(size(xClean)), h);
fprintf('   noise-only output std = %.4f (expected %.4f)\n', std(yNoise), sigmaTest);

% (c) Noisy signal vs filter output at 0 dB
rng(2);
[xNoisy, sigma] = add_noise(xClean, 0);
y = matched_filter(xNoisy, h);

idx = info.trainEnd + (1:10*Fs);          % 10 s of test data
showB = beatLoc(beatLoc >= idx(1) & beatLoc <= idx(end));

figure('Name', 'Step 5: matched_filter')
subplot(2,1,1)
plot(tm(idx), xNoisy(idx)); hold on
plot(tm(showB), xNoisy(showB), 'ro')
title('Noisy ECG, SNR = 0 dB'); ylabel('mV')

subplot(2,1,2)
plot(tm(idx), y(idx)); hold on
plot(tm(showB), y(showB), 'ro')
yline(3*sigma, 'k--', '3\sigma');
title('Matched filter output'); xlabel('Time (s)')

%% Step 6: detect_beats

c = 3;
yClean = matched_filter(xClean, h);
trainBeats = beatLoc(beatType == 'N' & beatLoc <= info.trainEnd);
typicalPeak = median(yClean(trainBeats));
floorFrac = 0.3;

inTest = @(locs) locs(locs > info.trainEnd);
nTrue = numel(inTest(beatLoc));
fprintf('Step 6: %d annotated beats in the test region\n', nTrue);

rng(3);
for snr = [20 10 0 -5]
    [xNoisy, sigma] = add_noise(xClean, snr);
    y = matched_filter(xNoisy, h);
    nTheory = numel(inTest(detect_beats(y, Fs, c*sigma)));
    nFloor  = numel(inTest(detect_beats(y, Fs, max(c*sigma, floorFrac*typicalPeak))));
    fprintf('   SNR %3d dB: %4d detections (c*sigma only), %4d (with floor)\n', ...
            snr, nTheory, nFloor);
end

% Plot detections at 0 dB
rng(4);
[xNoisy, sigma] = add_noise(xClean, 0);
y = matched_filter(xNoisy, h);
tau = max(c*sigma, floorFrac*typicalPeak);
detLoc = detect_beats(y, Fs, tau);

idx = info.trainEnd + (1:10*Fs);
showB = beatLoc(beatLoc >= idx(1) & beatLoc <= idx(end));
showD = detLoc(detLoc >= idx(1) & detLoc <= idx(end));

figure('Name', 'Step 6: detect_beats')
plot(tm(idx), y(idx)); hold on
plot(tm(showB), y(showB), 'ro', 'MarkerSize', 10)
plot(tm(showD), y(showD), 'kx', 'MarkerSize', 10, 'LineWidth', 1.5)
yline(tau, 'k--', '\tau');
legend('filter output', 'annotated beats', 'detections')
title('Detections at SNR = 0 dB'); xlabel('Time (s)')


%% Step 7: score_detections

% (a) test example with a known answer (tolerance 0.075 s = 27 samples)
testBeats = [100; 500; 900];
testDets  = [105; 520; 700];          % 105 & 520 match; 700 is false; 900 missed
r = score_detections(testDets, testBeats, 360, [1 1000]);
fprintf('Step 7 test: TP=%d FN=%d FP=%d (expected 2, 1, 1)\n', r.TP, r.FN, r.FP);

% (b) Full pipeline on the test region
evalRange = [info.trainEnd + 1, numel(x)];
rng(5);
fprintf('   SNR    TP   FN   FP    Se     PPV\n');
for snr = [20 10 5 0 -5 -10]
    [xNoisy, sigma] = add_noise(xClean, snr);
    y = matched_filter(xNoisy, h);
    tau = max(c*sigma, floorFrac*typicalPeak);
    detLoc = detect_beats(y, Fs, tau);
    r = score_detections(detLoc, beatLoc, Fs, evalRange);
    fprintf('   %3d  %4d %4d %4d  %.3f  %.3f\n', snr, r.TP, r.FN, r.FP, r.Se, r.PPV);
end

% Detection rate by beat type at 0 dB (uses the per-beat output)
rng(6);
[xNoisy, sigma] = add_noise(xClean, 0);
detLoc = detect_beats(matched_filter(xNoisy, h), Fs, max(c*sigma, floorFrac*typicalPeak));
r = score_detections(detLoc, beatLoc, Fs, evalRange);
for t = unique(beatType(r.inEval))'
    m = r.inEval & beatType == t;
    fprintf('   type %c: %d of %d detected\n', t, sum(r.detected(m)), sum(m));
end