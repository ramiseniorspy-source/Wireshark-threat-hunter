# Wireshark Threat Hunter - Test Suite

Write-Host "--- Wireshark Threat Hunter Test Suite ---" -ForegroundColor Cyan

# 1. Dependency Check
Write-Host "`n[1] Checking Dependencies..." -ForegroundColor Yellow
$tsharkPath = Get-Command tshark -ErrorAction SilentlyContinue
if ($tsharkPath) {
    Write-Host "[+] TShark found: $($tsharkPath.Source)" -ForegroundColor Green
} else {
    Write-Host "[-] TShark NOT FOUND. Please install Wireshark." -ForegroundColor Red
}

# 2. Test PCAP Analysis
Write-Host "`n[2] Testing Protocol Hierarchy Statistics extraction from 'test.pcap'..." -ForegroundColor Yellow
if (Test-Path "test.pcap") {
    $phsOutput = & tshark -r test.pcap -z io,phs -q | Out-String
    if ($phsOutput -match "Protocol Hierarchy Statistics") {
        Write-Host "[+] Successfully extracted PHS from test.pcap" -ForegroundColor Green
        Write-Host "    Sample Stats: $($phsOutput.Substring(0, 100).Replace("`n"," ")) ..." -ForegroundColor Gray
    } else {
        Write-Host "[-] Failed to extract PHS from test.pcap" -ForegroundColor Red
    }
} else {
    Write-Host "[!] test.pcap not found. Skipping." -ForegroundColor DarkGray
}

# 3. Functional Test (NOC_Analyzer.ps1 -Mock)
Write-Host "`n[3] Testing NOC_Analyzer.ps1 with Mock AI..." -ForegroundColor Yellow
try {
    # We use a shorter capture for the test if possible, or just mock it all
    # For the test, we just want to see if the script runs to completion.
    # Note: Capture requires Admin, so this might fail in some environments.
    & .\NOC_Analyzer.ps1 -Mock
    Write-Host "[+] NOC_Analyzer.ps1 (Mock) completed successfully." -ForegroundColor Green
} catch {
    Write-Host "[-] NOC_Analyzer.ps1 failed: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n--- Test Suite Complete ---" -ForegroundColor Cyan
