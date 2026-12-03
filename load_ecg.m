function [x, Fs, tm, beatLoc, beatType] = load_ecg(recordName, dataDir, durationSec)
%   Loads one ECG record and its beat annotations.
%
%   example:  [x, Fs, tm, beatLoc, beatType] = load_ecg('100', 'data', 300)
%
%   Inputs
%     recordName  - record number as text, e.g. '100'
%     dataDir     - folder holding the data file
%     durationSec - (optional) duration of signal to readok 
%                   omit or use [] for the full 30-minute record
%
%   Outputs
%     x        - ECG signal from lead 1 (MLII), in millivolts (column)
%     Fs       - sampling rate in Hz (360 for MIT-BIH)
%     tm       - time of each sample in seconds (column)
%     beatLoc  - sample index of each annotated beat (R-peak)
%     beatType - one character per beat, e.g. 'N' normal, 'V' PVC

    if nargin < 3   %allows you to still call the function without the durationSec input
        durationSec = [];
    end

    % rdsamp/rdann only look in the current folder, so switch into the
    % data folder and switch back automatically when the function ends
    oldDir = cd(dataDir);
    cleanup = onCleanup(@() cd(oldDir)); %was crashing sometimes. originally just had cd(oldDir) at the end of the function, but if it crashes part way thru it breaks. this means it will always return to the main directory even if it crashes

    [x, Fs, tm] = rdsamp(recordName, 1);   % channel 1 = MLII, this is the lead that has clearer ECG
    [ann, anntype] = rdann(recordName, 'atr');

    % The annotation file also marks non-beat events (rhythm changes,
    % noise flags, etc.). Keep only true heartbeat labels.
    beatCodes = 'NLRBAaJSVrFejnE/fQ?';  %every code that is a real heartbeat. dont ask me what they all mean
    isBeat   = ismember(anntype, beatCodes); 
    beatLoc  = ann(isBeat);
    beatType = anntype(isBeat);

    % Optionally keep only the first durationSec seconds
    if ~isempty(durationSec)
        nKeep = min(round(durationSec * Fs), numel(x));
        x  = x(1:nKeep);
        tm = tm(1:nKeep);
        keep = beatLoc <= nKeep;
        beatLoc  = beatLoc(keep);
        beatType = beatType(keep);
    end
end