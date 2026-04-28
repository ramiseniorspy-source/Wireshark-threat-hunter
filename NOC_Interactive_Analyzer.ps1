<#
.SYNOPSIS
    Interactive Network Protocol Analyzer
.DESCRIPTION
    Captures traffic statistics and allows the user to query the analysis engine
    for specific details or patterns.
.PARAMETER Mock
    Skips live capture and LLM call, providing simulated output for testing.
#>

param(
    [switch]$Mock
)

# Configuration
$TargetAdapter  = "Wi-Fi"
$CaptureSeconds = 30
$OllamaApiUrl   = "http://localhost:11434/api/generate"
$AiModel        = "qwen2.5-coder:14b"

Write-Host "[*] CHECKING INTERFACES..." -ForegroundColor Cyan

$ActiveAdapter = Get-NetAdapter | Where-Object { $_.Status -eq "Up" -and ($_.Name -match $TargetAdapter -or $_.InterfaceDescription -match $TargetAdapter) } | Select-Object -First 1
if (-not $ActiveAdapter) {
    $ActiveAdapter = Get-NetAdapter | Where-Object { $_.Status -eq "Up" -and $_.ConnectorPresent } | Select-Object -First 1
}

if (-not $ActiveAdapter) {
    Write-Host "[-] Error: No active network interface detected." -ForegroundColor Red
    exit
}

Write-Host "[+] Interface Selected: $($ActiveAdapter.Name)" -ForegroundColor Green
$InterfaceName = $ActiveAdapter.Name

# Stage 1: Data Collection
Write-Host "[*] CAPTURING: Starting $CaptureSeconds-second protocol hierarchy snapshot..." -ForegroundColor Cyan
if ($Mock) {
    $TSharkOutput = "Protocol Hierarchy Statistics (Mock Data)"
} else {
    try {
        $TSharkOutput = & tshark.exe -i $InterfaceName -a duration:$CaptureSeconds -q -z io,phs 2>$null | Out-String
    } catch {
        Write-Host "[-] Error: TShark execution failed." -ForegroundColor Red
        exit
    }
}

if ([string]::IsNullOrWhiteSpace($TSharkOutput)) {
    Write-Host "[-] Warning: No traffic captured." -ForegroundColor Yellow
    exit
}

# Stage 2: Interaction
Write-Host ""
Write-Host "-----------------------------------------------------------------" -ForegroundColor Yellow
Write-Host " Analysis Ready! What would you like to investigate?" -ForegroundColor Yellow
Write-Host " (e.g. 'Identify unusual protocols' or 'Summarize HTTP traffic')" -ForegroundColor Yellow
Write-Host "-----------------------------------------------------------------" -ForegroundColor Yellow
$UserQuery = Read-Host "[?] Enter Query (Leave empty for default summary)"

if ($Mock) {
    $AnalysisResult = "MOCK RESPONSE: Query '$UserQuery' analyzed. Traffic remains within normal operational parameters."
} else {
    Write-Host "[*] ANALYZING: Processing query via local LLM..." -ForegroundColor Cyan
    if ([string]::IsNullOrWhiteSpace($UserQuery)) {
        $SystemPrompt = "Analyze this TShark report and provide a 3-sentence technical summary of network health."
    } else {
        $SystemPrompt = "Analyze this TShark report and specifically address the following query: '$UserQuery'. Be concise and technical."
    }
    
    $FullPrompt = "$SystemPrompt`n`n--- REPORT ---`n$TSharkOutput"
    $Payload = @{ model = $AiModel; prompt = $FullPrompt; stream = $false } | ConvertTo-Json -Depth 2 -Compress

    try {
        $Response = Invoke-RestMethod -Uri $OllamaApiUrl -Method Post -Body $Payload -ContentType "application/json" -ErrorAction Stop
        $AnalysisResult = $Response.response
    } catch {
        Write-Host "[-] Error: Connection to inference engine failed." -ForegroundColor Red
        exit
    }
}

# Stage 3: Reporting
Write-Host "`n==========================================================" -ForegroundColor Magenta
Write-Host "                   ANALYSIS RESULTS                       " -ForegroundColor Magenta
Write-Host "==========================================================`n" -ForegroundColor Magenta
Write-Host $AnalysisResult.Trim() -ForegroundColor White
Write-Host "`n==========================================================" -ForegroundColor Magenta
