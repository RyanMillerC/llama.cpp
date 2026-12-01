# Measures speed against a running run-llama.ps1 server. Read-only; run it in a second window.
# Usage: .\test-llama.ps1   (edit the settings below; the results are copied to the clipboard)

# ---- Settings ----
$PORT = 8080 # Must match run-llama.ps1
$SHORT_PROMPT = 'Write a 300-word story about a lighthouse.' # Measures generation speed
$MAX_TOKENS = 1024 # Cap on the reply, thinking included, so a test cannot run for minutes
$LONG_REPEATS = 300 # Repeats of one sentence (about 9 tokens each) for the prompt-processing test
# ------------------

$ErrorActionPreference = 'Stop'
$url = "http://localhost:$PORT"

function Invoke-Chat($Content, $Max, $Cache) {
    $body = @{ messages = @(@{ role = 'user'; content = $Content }); max_tokens = $Max; cache_prompt = $Cache } | ConvertTo-Json -Depth 5
    Invoke-RestMethod "$url/v1/chat/completions" -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 900
}

try {
    $models = Invoke-RestMethod "$url/v1/models"
} catch { throw "No server at $url. Start .\run-llama.ps1 first. ($_)" }
$name = $models.data[0].id

Write-Host 'Generation test...'
$short = Invoke-Chat $SHORT_PROMPT $MAX_TOKENS $true
$t = $short.timings
$msg = $short.choices[0].message
$thinkChars = if ($msg.reasoning_content) { $msg.reasoning_content.Length } else { 0 }
$text = [string]$msg.content
if ($text.Length -gt 150) { $text = $text.Substring(0, 150) + '...' }

Write-Host 'Prompt-processing test...'
# cache_prompt = $false so a repeat run does not reuse the server's cached prompt
$long = Invoke-Chat (('The quick brown fox jumps over the lazy dog. ' * $LONG_REPEATS) + 'Summarize the above in one sentence.') 64 $false
$l = $long.timings

$vram = 'nvidia-smi not found'
if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    $vram = (nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader) -join '; '
}

$lines = @(
    "Model: $name",
    "VRAM used, total: $vram",
    ('Generation: {0} tokens in {1} s = {2} tok/s (finish: {3}; reasoning text: {4} chars)' -f $t.predicted_n, [math]::Round($t.predicted_ms / 1000), [math]::Round($t.predicted_per_second, 1), $short.choices[0].finish_reason, $thinkChars),
    ('Prompt processing: {0} tokens at {1} tok/s' -f $l.prompt_n, [math]::Round($l.prompt_per_second, 1)),
    "Reply starts: $text"
)
$lines | Write-Host
Set-Clipboard -Value ($lines -join "`n")
Write-Host 'Copied to the clipboard.'
