function detLoc = detect_beats(y, Fs, tau, minDistSec)
% Find beats as peaks in the matched filter output.
%
%   detLoc = detect_beats(y, Fs, tau)
%   detLoc = detect_beats(y, Fs, tau, minDistSec)
%
%   A sample counts as a detection if it is
%     1. a local peak of y (higher than both neighbors)
%     2. above the threshold tau, and
%     3. at least minDistSec away from any taller detection
%   Rule 3 is the refractory period: the heart cannot beat twice within
%   about 250 ms, so of two nearby peaks only the taller one is kept
%
%   Inputs
%     y          - matched filter output (column vector)
%     Fs         - sampling rate in Hz
%     tau        - detection threshold, e.g. c*sigma
%     minDistSec - (optional) refractory period in seconds, default 0.25
%
%   Output
%     detLoc - sample index of each detected beat, sorted in time order

    if nargin < 4 || isempty(minDistSec)
        minDistSec = 0.25;
    end
    minDist = round(minDistSec * Fs);
    y = y(:);
    N = numel(y);

    % 1 + 2: local peaks above the threshold
    isPeak = [false; y(2:end-1) > y(1:end-2) & y(2:end-1) >= y(3:end); false];
    cand = find(isPeak & y > tau); %cantidates for step 3

    % 3: refractory period. Go through candidates from tallest to
    % shortest; keep one only if no taller detection is already nearby,
    % then block out the samples around it.
    [~, order] = sort(y(cand), 'descend');
    blocked = false(N, 1);
    keep = false(numel(cand), 1);
    for k = order'
        loc = cand(k);
        if ~blocked(loc)
            keep(k) = true;
            blocked(max(1, loc - minDist) : min(N, loc + minDist)) = true;
        end
    end

    detLoc = cand(keep);      % cand is already in time order
end