# Downloads the newest llama.cpp CUDA build (once per release) and serves a model with an OpenAI-compatible API.
# Usage: .\run-llama.ps1   (edit the settings below; the script takes no arguments)

# ---- Settings ----
$MODEL = 'bartowski/NousResearch_Hermes-4-14B-GGUF:Q4_K_M' # Hugging Face repo[:quant]; pulled on first run, then cached. Alternatives are in the README
$CPU_MOE = 0 # MoE layers whose experts stay in RAM (MoE models only); lower until VRAM is nearly full, 0 = all on GPU
$PORT = 8080 # Server port
$LISTEN = '0.0.0.0' # Address to listen on: 0.0.0.0 = reachable from the network (no authentication!), 127.0.0.1 = this machine only
$CTX_SIZE = 16384 # Context window in tokens for the single slot. Larger uses more VRAM; 16k fits Hermes 4 14B Q4 with a q8_0 KV cache
$KV_CACHE = 'q8_0' # Precision of the context memory: f16 = best, q8_0 = half the VRAM
$REASONING = 'off' # Thinking before answering: on, off or auto (auto = whatever the model's template does). Off is faster
$INSTALL_DIR = 'V:\llama.cpp' # Everything big goes here: llama.cpp builds (bin\) and models (models\)
$TAG = '' # llama.cpp release to pin, e.g. 'b12903'; empty = newest
# ------------------

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # makes Invoke-WebRequest much faster
$env:LLAMA_CACHE = "$INSTALL_DIR\models"  # llama-server stores -hf models here instead of under C:
New-Item -ItemType Directory -Force "$INSTALL_DIR\bin" | Out-Null

$release = $TAG
if (-not $release) {
    # /releases/latest is not used: it can point at a non-build release (e.g. v1.1.0)
    try {
        # Assign first, then pipe: Windows PowerShell 5.1 passes Invoke-RestMethod's array down a pipe as one object
        $releases = Invoke-RestMethod 'https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=10'
        $release = ($releases | Where-Object tag_name -match '^b\d+$' | Select-Object -First 1).tag_name
        if (-not $release) { Write-Warning 'The release list had no b<number> tags.' }
    } catch { Write-Warning "Could not look up the newest release: $_" }
    if (-not $release) {  # offline or rate-limited: reuse the newest build already installed
        $release = (Get-ChildItem "$INSTALL_DIR\bin" -Directory -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
    }
    if (-not $release) { throw 'No release found and none installed. Set $TAG.' }
}

$dir = "$INSTALL_DIR\bin\$release"
if (-not (Test-Path "$dir\llama-server.exe")) {
    # cuda-12.4 runs on any newer driver; cudart zip bundles the CUDA runtime DLLs
    $base = "https://github.com/ggml-org/llama.cpp/releases/download/$release"
    foreach ($f in "llama-$release-bin-win-cuda-12.4-x64.zip", 'cudart-llama-bin-win-cuda-12.4-x64.zip') {
        $zip = Join-Path $INSTALL_DIR $f  # not $env:TEMP, which is on C:
        Invoke-WebRequest "$base/$f" -OutFile $zip
        Expand-Archive $zip $dir -Force
        Remove-Item $zip
    }
}

# -ngl 99 offloads all layers to the GPU, then --n-cpu-moe moves the first N layers' experts back to RAM
# -np 1 gives the whole context to one slot (the default 4 slots split it, 4096 tokens each); --no-mmproj skips the vision projector to save VRAM
$extra = if ($CPU_MOE -gt 0) { '--n-cpu-moe', $CPU_MOE } else { @() }
& "$dir\llama-server.exe" -hf $MODEL --host $LISTEN --port $PORT -ngl 99 -c $CTX_SIZE -ctk $KV_CACHE -ctv $KV_CACHE -fa on -np 1 --no-mmproj --reasoning $REASONING @extra
# Web UI + API: http://localhost:$PORT
