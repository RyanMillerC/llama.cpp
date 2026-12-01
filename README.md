# llama.cpp on Windows

One script that downloads the newest [llama.cpp](https://github.com/ggml-org/llama.cpp) CUDA build and serves a model with an OpenAI-compatible API.

Built for an NVIDIA RTX 3080 Ti (12 GB VRAM) with 128 GB RAM. The default model is a mixture-of-experts (MoE) model: the experts stay in system RAM and the rest runs on the GPU.

## Requirements

- Windows 11, PowerShell
- NVIDIA GPU with a current driver (the CUDA 12.4 build runs on newer drivers)
- About 21 GB of disk on the `$INSTALL_DIR` drive (default `V:`) for the default model, plus a few GB for llama.cpp

## Usage

```powershell
.\run-llama.ps1
```

Each run looks up the newest release and downloads it to `$INSTALL_DIR\bin\<tag>` if it isn't there yet, so every new release adds a few GB; delete old folders when you like. If the lookup fails (offline, rate-limited), it reuses the newest installed build. The model comes from Hugging Face on first run and is cached in `$INSTALL_DIR\models`. The web UI and API are at <http://localhost:8080>.

The script takes no arguments. Edit the settings at the top of `run-llama.ps1`:

| Setting | Default | Purpose |
|---|---|---|
| `$MODEL` | `unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q4_K_M` | Hugging Face repo and quant |
| `$CPU_MOE` | `24` | MoE layers whose experts stay in RAM. `0` puts everything on the GPU |
| `$PORT` | `8080` | Server port |
| `$CTX_SIZE` | `32768` | Context window in tokens. The server runs one slot, so one chat gets all of it. Larger uses more VRAM |
| `$INSTALL_DIR` | `V:\llama.cpp` | Where llama.cpp builds and models are stored. Keeps the large files off `C:` |
| `$TAG` | `''` (newest release) | llama.cpp release to use, e.g. `'b12903'`. Set it to pin a version |

## Tuning `$CPU_MOE`

Run the model and watch VRAM in `nvidia-smi`. Lower `$CPU_MOE` until VRAM is nearly full, which is fastest. Raise it if you run out of memory. 24 is a starting value, not a measured one.

## Other models

Any GGUF repo works. For example, set `$MODEL = 'ggml-org/gpt-oss-20b-GGUF'` and `$CPU_MOE = 0`. For dense (non-MoE) models, set `$CPU_MOE = 0`.
