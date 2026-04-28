<#
.SYNOPSIS
    Advanced Batch-Processing Network Analyzer
.DESCRIPTION
    Captures live packet summaries and processes them in manageable segments
    to maintain analysis depth across large datasets.
.PARAMETER Mock
    Skips live capture and LLM calls, providing simulated output for testing.
#>

param(
    [switch]$Mock
)

# Configuration
$TargetAdapter  = "Wi-Fi"
$CaptureSeconds = 30
$OllamaApiUrl   = "http://localhost:11434/api/generate"
$AiModel        = "qwen2.5-coder:14b"
$BatchSizeLines = 1000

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
$PcapFile = "$env:TEMP\network_capture.pcap"
Write-Host "[*] CAPTURING: Starting $CaptureSeconds-second packet capture..." -ForegroundColor Cyan

if ($Mock) {
    $RawCapture = "1 0.00 10.0.0.1 -> 10.0.0.2 TCP 443`n2 0.01 10.0.0.1 -> 8.8.8.8 DNS query google.com"
} else {
    try {
        & tshark.exe -i $InterfaceName -p -a duration:$CaptureSeconds -w $PcapFile 2>$null
        $RawCapture = & tshark.exe -r $PcapFile 2>$null | Out-String
        Remove-Item $PcapFile -ErrorAction SilentlyContinue
    } catch {
        Write-Host "[-] Error: TShark execution failed." -ForegroundColor Red
        exit
    }
}

$AllLines = $RawCapture -split '\r?\n' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
Write-Host "[+] COLLECTION COMPLETE: Extracted $($AllLines.Count) packets." -ForegroundColor Green

# Stage 2: Batch Segment Analysis
if ($Mock) {
    $FinalSummary = "Segment analysis indicates standard DNS and HTTPS traffic flow. No anomalous patterns identified in the batch sample."
} else {
    Write-Host "[*] PROCESSING: Analyzing segments..." -ForegroundColor Cyan
    $BatchSummaries = @()
    $TotalBatches = [Math]::Ceiling($AllLines.Count / $BatchSizeLines)

    for ($i = 0; $i -lt $TotalBatches; $i++) {
        $ChunkData = $AllLines[($i * $BatchSizeLines)..([Math]::Min((($i + 1) * $BatchSizeLines) - 1, $AllLines.Count - 1))] -join "`n"
        $Payload = @{ 
            model = $AiModel
            prompt = "Analyze this traffic segment for anomalies. Identify notable patterns. Segment:`n$ChunkData"
            stream = $false 
        } | ConvertTo-Json -Depth 2 -Compress

        try {
            $Response = Invoke-RestMethod -Uri $OllamaApiUrl -Method Post -Body $Payload -ContentType "application/json" -ErrorAction Stop
            $BatchSummaries += $Response.response.Trim()
        } catch {
            Write-Host "[-] Warning: Segment $($i+1) analysis failed." -ForegroundColor Yellow
        }
    }

    # Final Synthesis
    $FullPrompt = "Synthesize these individual segment reports into one cohesive technical executive summary (max 4 sentences):`n" + ($BatchSummaries -join "`n")
    $Payload = @{ model = $AiModel; prompt = $FullPrompt; stream = $false } | ConvertTo-Json -Depth 2 -Compress
    $Response = Invoke-RestMethod -Uri $OllamaApiUrl -Method Post -Body $Payload -ContentType "application/json"
    $FinalSummary = $Response.response.Trim()
}

# Stage 3: Reporting
Write-Host "`n==========================================================" -ForegroundColor Magenta
Write-Host "               TECHNICAL EXECUTIVE SUMMARY                " -ForegroundColor Magenta
Write-Host "==========================================================`n" -ForegroundColor Magenta
Write-Host $FinalSummary -ForegroundColor White
Write-Host "`n==========================================================" -ForegroundColor Magenta
