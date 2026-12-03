%%Monte Carlo study of matched-filter beat detection vs SNR.
clear; clc; close all;

%% Settings
dataDir = 'data';
ECG_FILE = '100';            % record to test: 100 is healthy normal heartbeat, 106 is an arrythmia
snr_values = [20, 15, 10, 5, 0,-5,-10,-15];      % SNR values to test
n = 20;           % Monte Carlo trials per SNR (100 for simulations used in report)
trainSec = 30;               % seconds used to build the template
c  = 3;                % threshold: c standard deviations above noise
floorFrac = 0.3;              % threshold floor, as a fraction of a typical beat
rng(123);                    %rng seed for reproducable results

%% Setup  (none of this depends on the noise)
[x, Fs, tm, beatLoc, beatType] = load_ecg(ECG_FILE, dataDir);
xClean = preprocess_ecg(x, Fs);
[h, beats, info] = build_template(xClean, Fs, beatLoc, beatType, trainSec);
evalRange = [info.trainEnd + 1, numel(x)];       % score only after training

% Clean filter output: what each beat produces with no noise (H1 means)
yClean = matched_filter(xClean, h);
trainBeats  = beatLoc(beatType == 'N' & beatLoc <= info.trainEnd);
typicalPeak = median(yClean(trainBeats));
floorTau    = floorFrac * typicalPeak;           % at high SNR, fraction of the typical peak is higher than c*sigma (simga is low), prevents false positives from smaller beats in ECG wave

% Signal power, for converting SNR to sigma (same formula as add_noise)
Ps = mean(xClean.^2);

% H1 mean for the theory curve
testBeats = beatLoc(beatLoc >= evalRange(1) & beatLoc <= evalRange(2));
mu1_ideal = norm(info.rawTemplate - mean(info.rawTemplate)); % typical beat

%% Monte Carlo loop
nS = numel(snr_values);
TP = zeros(nS, n);
FN = zeros(nS, n);
FP = zeros(nS, n);
PD_ideal   = zeros(nS, 1);

for s = 1:nS
    snr   = snr_values(s);
    sigma = sqrt(Ps / 10^(snr / 10));
    tau   = max(c * sigma, floorTau);

    % Theory (no randomness, so computed once per SNR)

    %Pd is the succesful detection probability, i.e. the sensitivity when talking about the actual trials
    PD_ideal(s)   = normcdf((mu1_ideal - tau) / sigma);  %ideal Pd from theory, assuming all beats are exactly like the template

    for t = 1:n
        xNoisy = add_noise(xClean, snr, Ps);     % fresh noise every trial
        y = matched_filter(xNoisy, h);
        detLoc = detect_beats(y, Fs, tau);
        r = score_detections(detLoc, beatLoc, Fs, evalRange);
        TP(s,t) = r.TP; %true positive for given trial and SNR
        FN(s,t) = r.FN; %false negative (missed beat) for " "
        FP(s,t) = r.FP; %false positive (beat detected when there is none) for " "
    end
end

%% Combine trials
% Pool counts over all trials at each SNR. Each beat in each trial is one
% Bernoulli trial (1: detected, 0: not detected), so n = total beats scored.
nBeats = sum(TP + FN, 2);
Se     = sum(TP, 2) ./ nBeats;  %sensitivity is our sample statistic for Pd. i.e p(hat)
Se_ci  = 1.96 * sqrt(Se .* (1 - Se) ./ nBeats);  % 95% CI half-width
PPV    = sum(TP, 2) ./ max(sum(TP + FP, 2), 1);  %"positive prediction value" percent of detected beats that were real

%% Print summary
fprintf('Record %s, %d trials per SNR, %d test beats per trial\n\n', ...
        ECG_FILE, n, numel(testBeats));
fprintf('  SNR (dB)   Se       95%% CI          PPV     PD ideal\n');
for s = 1:nS
    fprintf('  %6.1f    %.3f   [%.3f, %.3f]   %.3f    %.3f\n', ...
            snr_values(s), Se(s), Se(s) - Se_ci(s), Se(s) + Se_ci(s), ...
            PPV(s), PD_ideal(s));
end

%% Plot
figure('Name', 'Detection vs SNR');
subplot(2,1,1); hold on; grid on
errorbar(snr_values, Se, Se_ci, 'ko', 'MarkerSize', 3, 'MarkerFaceColor', 'k', 'CapSize', 10)
plot(snr_values, PD_ideal, 'b-', 'LineWidth', 1.5)
ylabel('Detection probability (P_D)')
legend('Measured sensitivity (95% CI)', 'Theory: typical beat', ...
       'Location', 'southeast')
title(sprintf('Record %s: matched filter detection vs SNR', ECG_FILE))

subplot(2,1,2); hold on; grid on
plot(snr_values, PPV, 'ko-', 'MarkerFaceColor', 'k')
xlabel('SNR (dB)'); ylabel('PPV')
title('Fraction of detections that were real beats')
