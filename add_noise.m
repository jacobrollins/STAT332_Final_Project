function [xNoisy, sigma] = add_noise(x, snr, Ps)

%adds gaussian noise at a desired SNR, correlating to a certain st dev of
%the noise distribution
%
% example:  [xNoisy, sigma] = add_noise(xClean, 5)
%    or     [xNoisy, sigma] = add_noise(xClean, 5, Ps)
%
%    Ps    - (optional) signal power to use as the reference.
%             Default: mean(x.^2). Pass it in to keep the reference
%             fixed when x changes (e.g. testing on a different segment).

if nargin < 3 || isempty(Ps)
    Ps = mean(x.^2);
end

%rearrange SNR equation to find sigma for known SNR
sigma = sqrt(Ps / (10^(snr / 10)));  %power of noise signal is just sigma squared since mean is zero
xNoisy = x +  normrnd(0, sigma, size(x));   %gaussian white noise with desired st dev