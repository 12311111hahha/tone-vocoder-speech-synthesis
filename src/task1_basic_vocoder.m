% task1_basic_vocoder.m
% Baseline tone vocoder: logarithmic band division, envelope extraction with a
% 50 Hz low-pass filter, sinusoidal carriers at band geometric centres.
% Sweeps the band count N over {1,2,4,6,8} and writes one WAV per N.
%
% Expected input: a 16 kHz mono speech file (e.g. C_01_02.wav) on the path.

clc; clear; close all;

fs_target = 16000;
[s, fs0] = audioread('C_01_02.wav');
if fs0 ~= fs_target
    error('Input audio must be sampled at %d Hz.', fs_target);
end
fs = fs_target;
L  = length(s);
t  = (0:L-1)' / fs;

% Envelope-extraction low-pass filter (4th-order, 50 Hz cutoff)
lpf_fc = 50; % Hz
[b_lpf, a_lpf] = butter(4, lpf_fc/(fs/2), 'low');
figure; freqz(b_lpf, a_lpf, 1024, fs);
title('Envelope LPF magnitude response (4th-order, 50 Hz cutoff)');

% Tone-vocoder synthesis over a range of band counts
band_numbers = [1, 2, 4, 6, 8];
f_low  = 200;   % Hz
f_high = 7000;  % Hz

for N = band_numbers
    y_out   = zeros(L,1);
    E_clean = sum(s.^2);

    % Logarithmically spaced band edges
    edges = logspace(log10(f_low), log10(f_high), N+1);

    for k = 1:N
        % Bandpass filter for band k
        Wn = edges(k:k+1)/(fs/2);
        [b_bp, a_bp] = butter(4, Wn, 'bandpass');

        % Envelope detection: bandpass -> rectify -> low-pass
        yk    = filter(b_bp, a_bp, s);
        env_k = filter(b_lpf, a_lpf, abs(yk));

        % Carrier at the geometric centre frequency
        fc      = sqrt(edges(k)*edges(k+1));
        carrier = sin(2*pi*fc*t);

        y_out = y_out + env_k .* carrier;

        if k == 1
            env_example = env_k; % keep first band envelope for plotting
        end
    end

    % Energy normalisation
    E_out_pre = sum(y_out.^2);
    y_out = y_out * sqrt(E_clean / E_out_pre);

    % Write reconstructed audio
    outname = sprintf('vocoder_clean_N%02d.wav', N);
    audiowrite(outname, y_out, fs);

    % --- Plots ---
    figure('Position',[200,100,1000,900]);

    subplot(4,1,1);
    plot(t, s,'LineWidth',1);
    xlabel('Time (s)'); ylabel('Amplitude');
    title('Original signal'); grid on; xlim([0,1]);

    subplot(4,1,2);
    plot(t, env_example,'LineWidth',1);
    xlabel('Time (s)'); ylabel('Amplitude');
    title(sprintf('Band 1 envelope (%.0f-%.0f Hz), N=%d', edges(1), edges(2), N));
    grid on; xlim([0,0.05]);

    subplot(4,1,3);
    plot(t, y_out,'LineWidth',1);
    xlabel('Time (s)'); ylabel('Amplitude');
    title(sprintf('Reconstructed signal (time domain), N=%d', N));
    grid on; xlim([0,0.1]);

    Nfft2 = length(y_out);
    Y = fftshift(fft(y_out, Nfft2))/Nfft2;
    f = linspace(-fs/2, fs/2, Nfft2);
    subplot(4,1,4);
    plot(f, abs(Y),'LineWidth',1);
    xlabel('Frequency (Hz)'); ylabel('Magnitude');
    title(sprintf('Reconstructed signal spectrum, N=%d', N));
    grid on; xlim([-8000, 8000]);
end
