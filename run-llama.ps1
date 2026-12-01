# Downloads a pinned llama.cpp CUDA build (once) and serves a model with an OpenAI-compatible API.
# Usage: .\run-llama.ps1 [-Model owner/repo[:quant]] [-CpuMoe 24] [-Port 8080] [-Tag b12903]
param(
    [string]$Model = 'unsloth/Qwen3.6-35B-A3B-GGUF:UD-Q4_K_M',  # pulled from Hugging Face on first run, then cached
    [int]$CpuMoe = 24,  # MoE layers whose experts stay in RAM; lower until VRAM is nearly full, 0 = all on GPU
    [int]$Port = 8080,
    [string]$Tag = 'b12903'                          # bump deliberately to upgrade
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # makes Invoke-WebRequest much faster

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
