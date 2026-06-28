function [s_vocoded, envelope_sum, band_signals, spectrum] = tone_vocoder(N, x, fcut, fs)
% TONE_VOCODER  Tone vocoder based on the Greenwood cochlear frequency map.
%
%   Splits the input speech into N bands with a Butterworth filterbank whose
%   band edges follow the Greenwood frequency-position function, extracts the
%   temporal envelope of each band (full-wave rectification + low-pass filter),
%   re-modulates a sinusoidal carrier placed at each band centre, and sums the
%   bands back into a reconstructed signal. This models the envelope-only
%   speech cues available to a cochlear-implant listener.
%
%   Inputs:
%     N     - number of frequency bands
%     x     - input speech signal (column vector)
%     fcut  - cutoff frequency (Hz) of the envelope-extraction low-pass filter
%     fs    - sampling rate (Hz)
%
%   Outputs:
%     s_vocoded    - reconstructed (vocoded) signal, energy-matched to x
%     envelope_sum - sum of the per-band envelopes
%     band_signals - per-band bandpass-filtered signals (length(x) x N)
%     spectrum     - magnitude spectrum of the vocoded signal (fftshift'd)

% Greenwood-map frequency range
f_low  = 200;
f_high = 7000;

% Map the frequency range to cochlear position (Greenwood, 1990)
d_low  = log10(f_low  / 165.4 + 1) / 0.06;
d_high = log10(f_high / 165.4 + 1) / 0.06;
d_step = (d_high - d_low) / N;

% Time axis
t = (0:length(x)-1) / fs;

% Output initialisation
s_out        = zeros(size(x));
envelope_sum = zeros(size(x));
band_signals = zeros(length(x), N);

% Envelope-extraction low-pass filter (4th-order Butterworth)
[b_env, a_env] = butter(4, fcut / (fs/2), 'low');

for i = 1:N
    % Greenwood band edges in cochlear position, mapped back to frequency
    d_start = d_low + (i - 1) * d_step;
    d_end   = d_low + i * d_step;

    f_start = 165.4 * (10^(0.06 * d_start) - 1);
    f_end   = 165.4 * (10^(0.06 * d_end)   - 1);

    % Bandpass filter for this band
    [b_bp, a_bp] = butter(4, [f_start f_end] / (fs/2), 'bandpass');
    band = filter(b_bp, a_bp, x);
    band_signals(:, i) = band;

    % Full-wave rectification
    rectified = abs(band);

    % Envelope extraction
    envelope = filter(b_env, a_env, rectified);
    envelope_sum = envelope_sum + envelope;

    % Sinusoidal carrier at the band centre frequency
    f_center  = (f_start + f_end) / 2;
    sine_wave = sin(2 * pi * f_center * t);

    % Accumulate the re-modulated band into the reconstruction
    s_out = s_out + envelope .* sine_wave(:);
end

% Energy normalisation to match the input level
s_vocoded = s_out / norm(s_out) * norm(x);

% Magnitude spectrum
spectrum = abs(fftshift(fft(s_vocoded, length(x))));
end
