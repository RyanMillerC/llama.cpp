# llama.cpp on Windows

One script that downloads the newest [llama.cpp](https://github.com/ggml-org/llama.cpp) CUDA build and serves a model with an OpenAI-compatible API.

Built for an NVIDIA RTX 3080 Ti (12 GB VRAM) with 128 GB RAM. The default model, Gemma 4 12B at Q5 (8 GB), fits entirely in VRAM with room for a 64k context, so it runs fast. Larger mixture-of-experts (MoE) models can keep their experts in system RAM (`$CPU_MOE`), at a cost in speed.

## Requirements

- Windows 11, PowerShell
- NVIDIA GPU with a current driver (the CUDA 12.4 build runs on newer drivers)
- About 8 GB of disk on the `$INSTALL_DIR` drive (default `V:`) for the default model, plus a few GB for llama.cpp

## Usage

```powershell
.\run-llama.ps1
```

Each run looks up the newest release and downloads it to `$INSTALL_DIR\bin\<tag>` if it isn't there yet, so every new release adds a few GB; delete old folders when you like. If the lookup fails (offline, rate-limited), it reuses the newest installed build. The model comes from Hugging Face on first run and is cached in `$INSTALL_DIR\models`. The web UI and API are at <http://localhost:8080>.

The script takes no arguments. Edit the settings at the top of `run-llama.ps1`:

| Setting | Default | Purpose |
|---|---|---|
| `$MODEL` | `unsloth/gemma-4-12b-it-GGUF:UD-Q5_K_XL` | Hugging Face repo and quant |
| `$CPU_MOE` | `0` | For MoE models: layers whose experts stay in RAM. `0` puts everything on the GPU |
| `$PORT` | `8080` | Server port |
| `$LISTEN` | `0.0.0.0` | Address to listen on. `0.0.0.0` serves the whole network; `127.0.0.1` serves only this machine |
| `$CTX_SIZE` | `65536` | Context window in tokens. The server runs one slot, so one chat gets all of it. Larger uses more VRAM |
| `$REASONING` | `off` | Thinking before answering: `on`, `off` or `auto` (the model template's default). Off is faster; agents make many calls |
| `$INSTALL_DIR` | `V:\llama.cpp` | Where llama.cpp builds and models are stored. Keeps the large files off `C:` |
| `$TAG` | `''` (newest release) | llama.cpp release to use, e.g. `'b12903'`. Set it to pin a version |

## Network access

With `$LISTEN = '0.0.0.0'`, other machines can reach `http://<this-machine>:8080`. Allow the port through Windows Firewall once, in an admin PowerShell:

```powershell
New-NetFirewallRule -DisplayName 'llama-server' -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow -Profile Private -RemoteAddress LocalSubnet
```

The server has no authentication and uses plain HTTP. Anyone on the network can use it, so keep it on a trusted LAN and don't port-forward it to the internet.

## Testing

With the server running, open a second PowerShell window and run `.\test-llama.ps1`. It prints generation speed, prompt-processing speed and VRAM use, and copies the results to the clipboard. Its settings are at the top of the script.

## Tuning `$CPU_MOE`

Only for MoE models that don't fit in VRAM. Run the model and watch VRAM in `nvidia-smi`. Lower `$CPU_MOE` until VRAM is nearly full, which is fastest. Raise it if you run out of memory. For Qwen3.6-35B-A3B, 24 worked.

## Other models

Any GGUF repo works. For a larger, slower model, set `$MODEL = 'unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q4_K_M'` and `$CPU_MOE = 24`. Measured on an RTX 3080 Ti with 128 GB RAM: about 36.5 tokens per second, with about 11 GB of VRAM used at a 32k context. For dense (non-MoE) models, set `$CPU_MOE = 0`.
