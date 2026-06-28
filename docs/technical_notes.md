# Technical Notes — Tone-Vocoder Speech Synthesis & Perception

These notes document the method and design choices behind the implementation.
They are reconstructed from the source code and the team's project slides; no
numerical results are invented here.

## 1. Motivation

A tone vocoder reduces speech to the temporal-envelope cues of a handful of
frequency bands. This is the signal model behind cochlear-implant hearing: the
listener does not receive fine spectral detail, only how energy in each band
rises and falls over time. Studying this model answers two practical questions:

- **How many bands** are needed for intelligible speech?
- **How fast** must the envelope be tracked (envelope cutoff) to preserve speech
  cues?

## 2. Signal pipeline

For an input speech signal `x` sampled at `fs`:

1. **Filterbank.** Split `[200, 7000] Hz` into `N` bands. Band edges are placed
   by one of three strategies (Section 3). Each band uses a 4th-order
   Butterworth bandpass filter.
2. **Envelope extraction.** Full-wave rectify each band (`abs`), then low-pass
   filter (4th-order Butterworth) at cutoff `fcut`. The cutoff controls how much
   temporal detail of the envelope is retained.
3. **Carrier re-synthesis.** Multiply each envelope by a sine carrier at the
   band centre frequency.
4. **Summation + normalisation.** Sum the bands and rescale so the output energy
   matches the input (`s = s/‖s‖ · ‖x‖`).

The core routine is `tone_vocoder.m`; `task*` scripts drive it across parameter
sweeps.

## 3. Band-division strategies

- **Greenwood (cochlear) mapping.** The cochlea maps frequency to position
  logarithmically. Using the Greenwood function

  ```
  d = log10(f/165.4 + 1) / 0.06       (frequency → position)
  f = 165.4 · (10^(0.06·d) − 1)       (position → frequency)
  ```

  the band edges are spaced uniformly in cochlear position, which allocates more
  bands to the perceptually-important low frequencies.

- **Linear division.** Equal-width bands in Hz — a baseline that over-represents
  high frequencies relative to perception.

- **Logarithmic division.** `logspace` band edges; used in the baseline script.

The three are compared so the effect of perceptually-matched spacing can be seen
in the reconstructions and the SNR/segmental-SNR metrics.

## 4. Parameter studies

- **Band count `N`.** Swept over `{1, 2, 4, 6, 8}` in the baseline and up to 16
  elsewhere. More bands restore more spectral structure.
- **Envelope cutoff `fcut`.** Compared at `20 / 50 / 100 / 400 Hz`. A low cutoff
  smooths the envelope (loses fast transients / high-frequency temporal detail);
  a high cutoff preserves them. The spectrogram comparison in
  `task3_envelope_cutoff.m` visualises this trade-off, and a short summary table
  reports high-frequency energy and temporal-fluctuation variance per cutoff.
- **Noise robustness.** `task4_band_division_noise.m` generates **speech-shaped
  noise** by filtering white noise with an FIR filter whose magnitude response
  matches the speech long-term spectrum (estimated with `pwelch`), then mixes it
  at a target SNR (−5 dB) to test reconstruction under noise.

## 5. Evaluation

Two objective measures are computed between the original and reconstructed
signals:

- **SNR** — global signal-to-distortion ratio.
- **Segmental SNR** — averaged over short (~30 ms) frames, more sensitive to
  local degradation.

These are plotted against band count for the linear and Greenwood strategies.
Perceptual quality was also judged informally by listening; no formal
listening-test scores are reported.

## 6. Implementation notes

- All filtering uses MATLAB `butter` / `fir1` / `fir2` + `filter` / `filtfilt`.
- The Greenwood-mapped core uses causal `filter`; the band-division study uses
  zero-phase `filtfilt` to avoid phase distortion when comparing strategies.
- Scripts expect a 16 kHz mono input; a course-provided sample (`C_01_02.wav`)
  was used.

## 7. Limitations / future work

- Objective SNR does not fully capture intelligibility; a formal listening test
  would strengthen the conclusions.
- Carriers are pure tones; noise-band or harmonic carriers could be compared.
- Fixed Butterworth order; filter order and band overlap were not swept.
