function [xCleaned, baseline] = preprocess_ecg(x, Fs)
%   Removes baseline drift (from breathing and body movement)
%
%   example: [xCleaned, baseline] = preprocess_ecg(x, Fs)
%
%   Uses a two-stage moving median to estimate the slow baseline drift,
%   then subtracts it:
%     stage 1 (200 ms window) removes QRS complexes and P waves
%     stage 2 (600 ms window) removes T waves
%   What remains is the baseline. Both windows are centered, so the
%   R-peaks stay at their annotated sample locations.


    w1 = makeOdd(round(0.200 * Fs)); %window must be odd for movmedian to be centered and not shift the annotated peaks
    w2 = makeOdd(round(0.600 * Fs));   

    stage1   = movmedian(x, w1);
    baseline = movmedian(stage1, w2);

    xCleaned = x - baseline;
end

function w = makeOdd(w)
    if mod(w, 2) == 0
        w = w + 1;
    end
end