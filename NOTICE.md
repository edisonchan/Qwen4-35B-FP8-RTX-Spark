# Notices

This repository is the **Windows 11 ARM64 port** of the Qwen4-35B-A3B-FP8 serving recipe published
by **MiaAI-Lab** as [`MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark`](https://github.com/MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark),
forked to [`edisonchan/Qwen4-35B-FP8-RTX-Spark`](https://github.com/edisonchan/Qwen4-35B-FP8-RTX-Spark).

The upstream **Apache License 2.0 is kept unchanged in [`LICENSE`](LICENSE)**, copyright notice
intact, as the licence requires. The upstream recipe is preserved verbatim in
[`README.upstream.md`](README.upstream.md) and the upstream `NOTICE` is kept as-is; every file
inherited from an upstream source keeps its original header. Changes made for this port are listed
in [`README.md`](README.md) and below, and are released under the same Apache-2.0 terms.

## Thanks to the upstream authors

None of this stands on its own. In rough order of how much of this repository is theirs:

| Upstream project | Author | What this repository took from it | Licence |
|---|---|---|---|
| `MiaAI-Lab/Qwen4-35B-FP8-DGX-Spark` | **MiaAI-Lab** | The whole recipe: the Linux/Docker serving scripts, the configuration vocabulary, the quality/benchmark suite, and the original README kept as `README.upstream.md` | Apache-2.0, © 2026 MiaAI-Lab |
| [TensorFold](https://github.com/ashhart/TensorFold) | **Ash Hart** and the TensorFold contributors | The Zig + CUDA/Metal inference engine (`flashnext`) this port builds and runs — the vendored `TensorFold/` tree | Apache-2.0 |
| `Qwen/Qwen4-35B-A3B-FP8` | **the Qwen team** | The model weights — referenced only, never redistributed | see the model card |
| DFlash2 FlashNext adaptation | **drowzeys** (`keys-TF-Qwen4-35B-NVFP4-DFlash2-DGX-Spark`) | The DFlash2 drafter adaptation present in the vendored engine (this port runs with `DFLASH=0`) | Apache-2.0 |
| Looped-Qwen4-35B-A3B | **Jason Titus** (`sliderforthewin`) | The optional recurrent-depth bridges present in the vendored engine | MIT |

If an upstream author would like the credit worded differently, a name spelled another way, or an
entry removed, an issue will get it changed.

## What this port changed

The Windows-specific work lives in `start.ps1`, `stop.ps1`, `scripts/*.ps1` (`config`, `prepare`,
`winproc`, `banner`) and the three anchored platform patches **W1 / W2 / W3** applied to the
vendored `TensorFold/` tree by `prepare.ps1`:

- a native `sm_121` build of the TensorFold engine (`vcvarsarm64` → `zig build native -Dsm=121`),
  replacing the upstream Docker `tensorfold:builder` image;
- native process management (`winproc.ps1`: CreateProcess with a dedicated hidden console, Ctrl+C
  shutdown, log redirection), replacing the upstream container lifecycle;
- PowerShell launch/stop/config/build equivalents of the upstream shell scripts, with two-direction
  environment hygiene (the recipe wipes its own variables before reading `.env` and restores the
  caller's whole environment on every exit path);
- native Windows ARM64 vision-dependency provisioning (`turbojpeg.dll`, `webpdecoder.dll`,
  `tfgrammar.dll`) with a lock + cache so re-runs never re-download;
- the W1/W2/W3 platform patches (build glue, a loader name table, diagnostic clocks) — **no runtime
  inference code is touched**.

The model, the engine maths and the recipe are upstream work, not this fork's.

## Model weights

Not redistributed. Obtain `Qwen/Qwen4-35B-A3B-FP8` from its official source and accept its licence;
point `MODEL_DIR` at the folder.

## Binaries

No GPLv2+ FFmpeg/x264/x265/vmaf binaries are included. The release bundles three prebuilt,
non-copyleft native libraries for the optional vision / structured-output support; each is
redistributed under its own permissive licence, and the full licence texts are reproduced in
[`THIRD-PARTY-LICENSES.md`](THIRD-PARTY-LICENSES.md):

| DLL | Component | Licence |
|---|---|---|
| `turbojpeg.dll` | libjpeg-turbo 3.1.4.1 (TurboJPEG) | IJG License + Modified (3-clause) BSD |
| `webpdecoder.dll` | libwebp 1.6.0 (decoder) | BSD 3-clause (Google) |
| `tfgrammar.dll` | TensorFold grammar | Apache-2.0 |
