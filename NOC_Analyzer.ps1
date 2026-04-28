<#
.SYNOPSIS
    Automated Network Protocol Analyzer
.DESCRIPTION
    Performs a 30-second capture of protocol hierarchy statistics using TShark 
    and processes the metadata via a local LLM for behavioral analysis.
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

# Adapter Detection logic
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

# Stage 2: Inference
if ($Mock) {
    $AnalysisResult = "The network shows standard traffic patterns. 80% TCP, 15% UDP, 5% ICMP. No anomalies detected."
} else {
    Write-Host "[*] ANALYZING: Processing metadata via local LLM..." -ForegroundColor Cyan
    $SystemPrompt = "Analyze this TShark Protocol Hierarchy report. Identify dominant protocols and flag any anomalies like broadcast storms or UDP spikes. Provide a 3-sentence technical summary."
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
Write-Host "                 NETWORK ANALYSIS SUMMARY                 " -ForegroundColor Magenta
Write-Host "==========================================================`n" -ForegroundColor Magenta
Write-Host $AnalysisResult.Trim() -ForegroundColor White
Write-Host "`n==========================================================" -ForegroundColor Magenta
