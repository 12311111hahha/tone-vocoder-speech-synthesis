# Tone-Vocoder Speech Synthesis & Perception

A MATLAB implementation of a **tone vocoder** that reconstructs speech from only
the slowly-varying temporal envelopes of a small number of frequency bands —
the same envelope-cue representation that a cochlear-implant listener receives.
The project studies how speech is affected by the **number of bands**, the
**envelope low-pass cutoff**, the **band-division strategy** (linear vs. the
Greenwood cochlear frequency map), and **additive speech-shaped noise**.

> Course project for *Signals & Systems*. Team project; all components were
> built collaboratively by the team.

---

## What a tone vocoder does

For each frequency band the pipeline:

1. **Bandpass-filters** the speech (4th-order Butterworth filterbank).
2. **Extracts the temporal envelope** — full-wave rectification followed by a
   low-pass filter.
3. **Re-modulates** a sinusoidal carrier placed at the band centre with that
   envelope.
4. **Sums** the bands and **energy-normalises** to the input level.

The reconstructed speech therefore carries the *temporal envelope* of each band
but discards the fine spectral structure — a direct model of envelope-cue
hearing.

```
speech ──► bandpass filterbank ──► | rectify ──► LPF (envelope) ──► × carrier(f_c) | ──► Σ ──► normalise ──► vocoded speech
              (N bands)                       repeated per band
```

## Architecture diagram

![Tone-vocoder speech synthesis workflow](assets/diagrams/architecture.png)

---

## Repository layout

```
tone-vocoder-speech-synthesis/
├── src/
│   ├── tone_vocoder.m              # core vocoder (Greenwood-mapped filterbank)
│   ├── task1_basic_vocoder.m       # baseline: log band division, N = 1..8
│   ├── task3_envelope_cutoff.m     # envelope LPF cutoff study: 20/50/100/400 Hz
│   └── task4_band_division_noise.m # linear vs. Greenwood + speech-shaped noise
├── docs/
│   └── technical_notes.md          # method write-up and design choices
├── assets/
│   ├── figures/                    # result figures (band/energy/metric comparisons)
│   └── audio/                      # original + representative reconstructions
└── .gitignore
```

## Methods implemented

- **Butterworth bandpass filterbank** with selectable band count `N`.
- **Greenwood frequency-position mapping** for perceptually-spaced bands, and
  **linear** / **logarithmic** division for comparison.
- **Full-wave rectification + low-pass envelope extraction**, with the envelope
  cutoff swept over **20 / 50 / 100 / 400 Hz**.
- **Sinusoidal carrier re-synthesis** and **energy normalisation**.
- **Band-count sweep** (`N = 1 … 16`).
- **Speech-shaped noise (SSN)** generation matched to the speech long-term
  spectrum, mixed at a target SNR for a noise-robustness study.
- Quantitative comparison via **SNR** and **segmental SNR**.

## Running it

Requires MATLAB with the Signal Processing Toolbox. Place your own 16 kHz mono
speech WAV file on the MATLAB path, then update the input filename in the task
script if needed before running it, e.g.:

```matlab
>> task3_envelope_cutoff   % runs N = 6 at four envelope cutoffs and plots/saves results
```

`task1_basic_vocoder.m` and `task4_band_division_noise.m` are self-contained;
`task3_envelope_cutoff.m` calls `tone_vocoder.m`, so keep `src/` on the path.

## Results

`assets/figures/` contains real outputs from the scripts:

| Figure | Shows |
|---|---|
| `greenwood_division_N1-8_*` | Reconstructions and SNR/SegSNR metrics under Greenwood band division |
| `linear_division_N1-8_*` | The same under linear band division (for comparison) |
| `frequency_band_comparison.png` | Filterbank band layout |
| `energy_distribution_comparison.png` | Per-band energy distribution |
| `time_domain_comparison.png` | Original vs. reconstructed waveforms |

`assets/audio/` holds the original sample plus representative reconstructions
(Greenwood/linear at N = 8, and envelope-cutoff 20 Hz vs. 400 Hz) so the
perceptual effect can be heard directly.

> Listening intelligibility was assessed informally by the team; no formal
> listening-test scores are reported here.

## References (cited, not redistributed)

- Greenwood, D. D. (1990). *A cochlear frequency-position function for several
  species — 29 years later.* J. Acoust. Soc. Am. 87(6), 2592–2605.
- Shannon, R. V. et al. (1995). *Speech recognition with primarily temporal
  cues.* Science 270, 303–304.

## Notes

- Built and tested in MATLAB on the course-provided speech sample.
- No external/instructor course materials are redistributed in this repository.
