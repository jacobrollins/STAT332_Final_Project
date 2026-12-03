function [h, beats, info] = build_template(x, Fs, beatLoc, beatType, trainingTime, Width)
%BUILD_TEMPLATE  Average normal beats into a matched-filter template.
%
%   [h, beats, info] = build_template(xClean, Fs, beatLoc, beatType, 60)
%
%   Uses only normal ('N') beats whose R-peak lies in the first trainSec
%   seconds. Each beat is cut out with a window centered on its R-peak,
%   the windows are averaged, and the result is made zero-mean and
%   unit-energy. Evaluate detection only AFTER info.trainEnd so the
%   template is not tested on the beats it was built from.
%
%   Inputs
%     x            - preprocessed ECG 
%     Fs           - sampling rate (hz)
%     beatLoc      - sample index of each beat (R peak)
%     beatType     - beat code of each beat 
%     trainingTime - seconds at the start used to build the template
%     Width - (optional) window width in seconds;
%                    default 0.25 s, so the window spans 250 ms enough to cover the QRS complex
%
%   Outputs
%     h     - template: zero mean, unit energy, R-peak at the center
%     beats - matrix of the individual beats used (one per row)
%     info  - struct with nBeats, Width (samples), trainEnd (sample),
%             and rawTemplate (average beat in mV, before normalizing)

    if nargin < 6 || isempty(Width)
        Width = 0.25; %250ms
    end

    hw = round(Width * Fs / 2);            % half-width in samples
    trainEnd = min(round(trainingTime * Fs), numel(x));

    % Normal beats in the training portion whose full window fits
    use = beatType == 'N' & beatLoc - hw >= 1 & beatLoc + hw <= trainEnd;
    locs = beatLoc(use);


    % cuts out every beat window by using matlab's automatic expansion.
    % each value between -hw and hw gets added to the center of the beat
    % to create the desired window. matlab creates a matrix of the same
    % shape when you index a vector with a matrix

    %each row is one beat, each column is one position, they are layered on
    %top of eachother and averaged to create the template
    offsets = -hw:hw;
    beats = x(locs + offsets);

    % Average the beats, then normalize
    rawTemplate = mean(beats, 1)';
    h = rawTemplate - mean(rawTemplate);      % zero mean
    h = h / sqrt(sum(h.^2));                          % unit energy: sum(h(t)^2) = 1

    info.nBeats = numel(locs);
    info.Width = Width;
    info.trainEnd = trainEnd;
    info.rawTemplate = rawTemplate;
end