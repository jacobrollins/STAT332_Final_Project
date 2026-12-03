function results = score_detections(detLoc, beatLoc, Fs, evalRange, tolSec)
%    Match detections to annotated beats and count errors.
%
%    exsample:  res = score_detections(detLoc, beatLoc, Fs, [info.trainEnd+1, numel(x)])
%
%   A detection matches an annotated beat if it is within tolSec of it.
%   Each beat matches at most one detection, and vice versa. Only beats
%   and detections inside evalRange are scored.
%
%   Inputs
%     detLoc    - sample index of each detection (from detect_beats)
%     beatLoc   - sample index of each annotated beat (from load_ecg)
%     Fs        - sampling rate in Hz
%     evalRange - [firstSample, lastSample] to score, e.g. the test region
%     tolSec    - (optional) matching tolerance each side, default 0.075 s
%                 
%
%   Output struct results
%     TP, FN, FP - counts of true positives, missed beats, false detections
%     Se         - sensitivity  = TP / (TP + FN)  (fraction of beats found)
%     PPV        - positive predictive value = TP / (TP + FP)
%                  (fraction of detections that were real beats)
%     inEval     - true for each beat in beatLoc that was scored
%     detected   - true for each beat in beatLoc that was detected
%                  (both have the same length as beatLoc, so you can
%                  break results down by beat type, e.g. normal vs PVC)

    if nargin < 5 || isempty(tolSec)
        tolSec = 0.075;
    end
    tol = round(tolSec * Fs);

    % Keep only what falls inside the evaluation range
    inEval = beatLoc >= evalRange(1) & beatLoc <= evalRange(2);
    beats  = beatLoc(inEval);
    dets   = detLoc(detLoc >= evalRange(1) & detLoc <= evalRange(2));
    beats  = beats(:);
    dets   = sort(dets(:));

    % Walk through beats and detections together, in time order.
    % i points at the current beat, j at the current detection.
    beatMatched = false(numel(beats), 1);   %empty success vector
    i = 1;
    j = 1;
    TP = 0;
    while i <= numel(beats) && j <= numel(dets)
        gap = dets(j) - beats(i);
        if abs(gap) <= tol
            TP = TP + 1;                 % close enough: a match
            beatMatched(i) = true;
            i = i + 1;
            j = j + 1;
        elseif gap < 0
            j = j + 1;                   % detection is too early: unmatched
        else
            i = i + 1;                   % beat is too early: unmatched
        end
    end

    results.TP = TP;
    results.FN = numel(beats) - TP;
    results.FP = numel(dets) - TP;
    results.Se  = TP / max(TP + results.FN, 1);
    results.PPV = TP / max(TP + results.FP, 1);

    % Per-beat results, aligned with the original beatLoc
    results.inEval = inEval(:);
    results.detected = false(numel(beatLoc), 1);
    results.detected(inEval) = beatMatched;
end