# llama.cpp on Windows

One script that downloads a pinned [llama.cpp](https://github.com/ggml-org/llama.cpp) CUDA build and serves a model with an OpenAI-compatible API.

Built for an NVIDIA RTX 3080 Ti (12 GB VRAM) with 128 GB RAM. The default model is a mixture-of-experts (MoE) model: the experts stay in system RAM and the rest runs on the GPU.

## Requirements

- Windows 11, PowerShell
- NVIDIA GPU with a current driver (the CUDA 12.4 build runs on newer drivers)
- About 21 GB of disk for the default model, plus a few GB for llama.cpp

## Usage

```powershell
.\run-llama.ps1
```

First run downloads llama.cpp to `%LOCALAPPDATA%\llama.cpp\<tag>` and the model from Hugging Face (cached afterwards). The web UI and API are at <http://localhost:8080>.

| Parameter | Default | Purpose |
|---|---|---|
| `-Model` | `unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q4_K_M` | Hugging Face repo and quant |
| `-CpuMoe` | `24` | MoE layers whose experts stay in RAM. `0` puts everything on the GPU |
| `-Port` | `8080` | Server port |
| `-Tag` | `b12903` | llama.cpp release to use. Bump it to upgrade |

## Tuning `-CpuMoe`

Run the model and watch VRAM in `nvidia-smi`. Lower `-CpuMoe` until VRAM is nearly full, which is fastest. Raise it if you run out of memory. 24 is a starting value, not a measured one.

## Other models

Any GGUF repo works, for example `.\run-llama.ps1 -Model ggml-org/gpt-oss-20b-GGUF -CpuMoe 0`. For dense (non-MoE) models, set `-CpuMoe 0`.
