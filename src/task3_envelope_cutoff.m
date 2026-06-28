% task3_envelope_cutoff.m
% Effect of the envelope low-pass cutoff frequency on vocoder output.
% Runs the tone vocoder at a fixed band count (N=6) for four envelope cutoffs
% (20 / 50 / 100 / 400 Hz) and compares the reconstructions in the time
% domain, the envelope domain, the spectrum, and the spectrogram.
%
% Requires tone_vocoder.m on the path.
% Expected input: a 16 kHz mono speech file (e.g. C_01_02.wav).

clear; close all; clc;

[x, fs] = audioread('C_01_02.wav');
x = x(:);
t = (0:length(x)-1)/fs;
N = 6;
nfft   = length(x);
f_axis = linspace(-fs/2, fs/2, nfft);

% Run the vocoder for four envelope cutoff frequencies
[s1, env1, ~, spec1] = tone_vocoder(N, x, 20,  fs);
[s2, env2, ~, spec2] = tone_vocoder(N, x, 50,  fs);
[s3, env3, ~, spec3] = tone_vocoder(N, x, 100, fs);
[s4, env4, ~, spec4] = tone_vocoder(N, x, 400, fs);

signals     = {s1, s2, s3, s4};
envelopes   = {env1, env2, env3, env4};
spectra     = {spec1, spec2, spec3, spec4};
fcut_labels = {'20Hz', '50Hz', '100Hz', '400Hz'};

% --- Time-domain reconstructions ---
figure;
for k = 1:4
    subplot(4,1,k);
    plot(t, signals{k}); xlabel('t (s)'); ylabel('Amplitude'); legend(fcut_labels{k});
    if k == 1, title('Reconstructed signals (time domain)'); end
end
xlim([0,1]);

% --- Envelopes ---
figure;
for k = 1:4
    subplot(4,1,k);
    plot(t, envelopes{k}); xlabel('t (s)'); ylabel('Amplitude'); legend(fcut_labels{k});
    if k == 1, title('Summed band envelopes'); end
end

% --- Spectra ---
figure;
for k = 1:4
    subplot(4,1,k);
    plot(f_axis, spectra{k}); xlabel('Frequency (Hz)'); ylabel('Magnitude'); legend(fcut_labels{k});
    if k == 1, title('Reconstructed signal spectra'); end
end

% --- Spectrogram comparison ---
win_length = 256;
overlap    = round(win_length*0.75);
nfft_spec  = 1024;

figure('Name','Spectrogram comparison','Position',[100 100 1200 800]);
subplot(5,1,1);
spectrogram(x, hamming(win_length), overlap, nfft_spec, fs, 'yaxis');
title('Original speech'); colormap('jet'); colorbar; clim([-100 -20]);
for k = 1:4
    subplot(5,1,k+1);
    spectrogram(signals{k}, hamming(win_length), overlap, nfft_spec, fs, 'yaxis');
    title([fcut_labels{k} ' LPF reconstruction']);
    colormap('jet'); colorbar; clim([-100 -20]);
end

% --- Quantitative high-frequency energy / temporal fluctuation summary ---
fprintf('Cutoff\t\tHF energy (dB)\tTime variance\n');
for k = 1:4
    [S, F, ~] = spectrogram(signals{k}, hamming(win_length), overlap, nfft_spec, fs);
    S_db = 10*log10(abs(S));
    high_energy = mean(S_db(F > 2000, :), 'all');
    time_var    = var(mean(S_db, 1));
    fprintf('%s\t\t%.2f\t\t%.4f\n', fcut_labels{k}, high_energy, time_var);
end

% --- Save reconstructions ---
audiowrite('vocoded_20Hz.wav',  s1/max(abs(s1)), fs);
audiowrite('vocoded_50Hz.wav',  s2/max(abs(s2)), fs);
audiowrite('vocoded_100Hz.wav', s3/max(abs(s3)), fs);
audiowrite('vocoded_400Hz.wav', s4/max(abs(s4)), fs);
