% task4_band_division_noise.m
% Two studies combined:
%   (A) Band-division strategy: linear vs. Greenwood cochlear spacing, swept
%       over several band counts, compared with SNR / segmental-SNR metrics.
%   (B) Noise robustness: synthesise speech-shaped noise (SSN) matched to the
%       speech long-term spectrum and mix it with the speech at a target SNR.
%
% Expected input: a 16 kHz mono speech file (e.g. C_01_02.wav).

clear; clc; close all;

%% Load and pre-process
[signal, fs] = audioread('C_01_02.wav');
signal = mean(signal, 2);                 % force mono
signal = signal / max(abs(signal));       % normalise
t = (0:length(signal)-1)/fs;

%% (A) Band-division strategy comparison -----------------------------------
% Quantitative evaluation helpers
compute_snr = @(orig, proc) 10*log10(sum(orig.^2)/sum((orig-proc).^2));
compute_segsnr = @(orig, proc, frame_len) mean( ...
    arrayfun(@(k) 10*log10(sum(orig(k:k+frame_len-1).^2) / ...
                          sum((orig(k:k+frame_len-1)-proc(k:k+frame_len-1)).^2)), ...
    1:frame_len:length(orig)-frame_len));

experiments = {
    struct('name','linear_low',    'type','linear',    'N_values',[1,2,3,4,5]), ...
    struct('name','linear_high',   'type','linear',    'N_values',[50,60,70,80,90]), ...
    struct('name','greenwood_low', 'type','greenwood', 'N_values',[1,2,3,4,5]), ...
    struct('name','greenwood_high','type','greenwood', 'N_values',[50,60,70,80,90]) };

results = cell(length(experiments), 1);
for exp_idx = 1:length(experiments)
    current_exp = experiments{exp_idx};
    num_N = length(current_exp.N_values);
    metrics = struct('SNR', zeros(num_N,1), 'SegSNR', zeros(num_N,1));

    for n_idx = 1:num_N
        N = current_exp.N_values(n_idx);

        % Band edges: linear vs. Greenwood cochlear spacing
        if strcmp(current_exp.type, 'linear')
            edges = linspace(200, 2000, N+1);
        else
            A = 165.4; a = 0.06; k0 = 1;
            x_min = log10(200/A  + k0)/a;
            x_max = log10(7000/A + k0)/a;
            coch_pos = linspace(x_min, x_max, N+1);
            edges = A*(10.^(a*coch_pos) - k0);
        end

        % Filterbank reconstruction (zero-phase FIR per band)
        synth_signal = zeros(size(signal));
        for k = 1:length(edges)-1
            Wn = [edges(k), edges(k+1)]/(fs/2);
            b  = fir1(128, Wn, 'bandpass', hamming(129));
            synth_signal = synth_signal + filtfilt(b, 1, signal);
        end
        synth_signal = synth_signal / max(abs(synth_signal));

        metrics.SNR(n_idx)    = compute_snr(signal, synth_signal);
        metrics.SegSNR(n_idx) = compute_segsnr(signal, synth_signal, round(0.03*fs));
    end

    results{exp_idx} = metrics;
    fprintf('\n===== %s metrics =====\n', current_exp.name);
    disp(array2table([current_exp.N_values', metrics.SNR, metrics.SegSNR], ...
        'VariableNames', {'N', 'SNR_dB', 'SegSNR_dB'}));
end

% Metric summary plot
figure('Position', [100,100,1000,400]);
subplot(1,2,1); hold on;
for exp_idx = 1:length(experiments)
    plot(experiments{exp_idx}.N_values, results{exp_idx}.SNR, '-o', 'LineWidth', 2);
end
xlabel('N (bands)'); ylabel('SNR (dB)'); title('SNR vs. band count');
legend(cellfun(@(e) e.name, experiments, 'UniformOutput', false), ...
    'Location','best','Interpreter','none'); grid on;
subplot(1,2,2); hold on;
for exp_idx = 1:length(experiments)
    plot(experiments{exp_idx}.N_values, results{exp_idx}.SegSNR, '-o', 'LineWidth', 2);
end
xlabel('N (bands)'); ylabel('Segmental SNR (dB)'); title('Segmental SNR vs. band count');
grid on;

%% (B) Speech-shaped noise (SSN) generation --------------------------------
x = signal(:)';
window = hamming(1024);
[Pxx, w] = pwelch(x, window, 512, 1024, fs);
b_ssn = fir2(3000, w/(fs/2), sqrt(Pxx)/max(sqrt(Pxx)));   % spectral-shaping FIR

Nlen  = length(x);
noise = 1 - 2*rand(1, Nlen);            % white noise
SSN   = filter(b_ssn, 1, noise);        % shape to speech spectrum
SSN   = SSN / max(abs(SSN));

% Scale SSN to a target SNR and mix
targetSNR = -5; % dB
P_s   = mean(x.^2);
P_ssn = mean(SSN.^2);
gain  = sqrt( P_s/P_ssn * 10^(-targetSNR/10) );
SSN   = SSN * gain;
s_noisy = x + SSN;

real_SNR = 10*log10(sum(x.^2)/sum(SSN.^2));
fprintf('\nTarget SNR: %d dB, measured SNR: %.2f dB\n', targetSNR, real_SNR);

figure;
subplot(3,1,1); plot(x);       title('Clean speech');
subplot(3,1,2); plot(SSN);     title('Speech-shaped noise (SSN)');
subplot(3,1,3); plot(s_noisy); title(sprintf('Noisy signal (SNR = %d dB)', targetSNR));

audiowrite('clean_speech.wav', x,       fs);
audiowrite('SSN_noise.wav',    SSN,     fs);
audiowrite('mixed_signal.wav', s_noisy, fs);
