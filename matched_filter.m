function y = matched_filter(x, h)
%   MATCHED_FILTER  Correlate a signal with a template.
%
%   At each sample n, y(n) is the dot product of the template with the
%   stretch of signal centered on n (i.e the convolusion sum)
%
%   So y(n) is large when the signal around n looks like the template.
%   Because the template's R-peak is at its center, peaks in y land on
%   the R-peaks in x with no offset.
%       
%   However, if the signal is noise, then we expect y(n) over a small
%   window to be around zero, since the positive and negatives of the noise
%   will not match that of the filter. since the template has a mean of
%   zero, random noise will cause y to go to zero
%
%   Inputs
%     x - niosy ecg
%     h - template with an odd number of samples (from build_template)
%
%   Output
%     y - filter output, same length as x. With a unit-energy template,
%         the noise-only part of y has standard deviation sigma, the
%         same as the added noise.

    if mod(numel(h), 2) == 0
        error('matched_filter:evenTemplate', ...
              'Template length must be odd so its center sample is the R-peak.');
    end

    % Convolving with the time-reversed template is the same as
    % correlating with the template. 'same' keeps the output the same
    % length as x and centered, so y(n) lines up with x(n).
    y = conv(x(:), flipud(h(:)), 'same');
end