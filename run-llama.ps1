# Downloads the newest llama.cpp CUDA build (once per release) and serves a model with an OpenAI-compatible API.
# Usage: .\run-llama.ps1   (edit the settings below; the script takes no arguments)

# ---- Settings ----
$Model  = 'unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q4_K_M'  # Hugging Face repo[:quant]; pulled on first run, then cached
$CpuMoe = 24                                         # MoE layers whose experts stay in RAM; lower until VRAM is nearly full, 0 = all on GPU
$Port   = 8080
$Tag    = ''                                         # llama.cpp release to pin, e.g. 'b12903'; empty = newest
# ------------------

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # makes Invoke-WebRequest much faster

if (-not $Tag) {
    # /releases/latest is not used: it can point at a non-build release (e.g. v1.1.0)
    try {
        $Tag = (Invoke-RestMethod 'https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=10' |
            Where-Object tag_name -match '^b\d+$' | Select-Object -First 1).tag_name
    } catch { Write-Warning "Could not look up the newest release: $_" }
    if (-not $Tag) {  # offline or rate-limited: reuse the newest build already installed
        $Tag = (Get-ChildItem "$env:LOCALAPPDATA\llama.cpp" -Directory -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
    }
    if (-not $Tag) { throw 'No release found and none installed. Set $Tag.' }
}

$dir = Join-Path $env:LOCALAPPDATA "llama.cpp\$Tag"
if (-not (Test-Path "$dir\llama-server.exe")) {
    # cuda-12.4 runs on any newer driver; cudart zip bundles the CUDA runtime DLLs
    $base = "https://github.com/ggml-org/llama.cpp/releases/download/$Tag"
    foreach ($f in "llama-$Tag-bin-win-cuda-12.4-x64.zip", 'cudart-llama-bin-win-cuda-12.4-x64.zip') {
        $zip = Join-Path $env:TEMP $f
        Invoke-WebRequest "$base/$f" -OutFile $zip
        Expand-Archive $zip $dir -Force
        Remove-Item $zip
    }
}

# -ngl 99 offloads all layers to the GPU, then --n-cpu-moe moves the first N layers' experts back to RAM
$extra = if ($CpuMoe -gt 0) { '--n-cpu-moe', $CpuMoe } else { @() }
& "$dir\llama-server.exe" -hf $Model --port $Port -ngl 99 @extra
# Web UI + API: http://localhost:$Port
