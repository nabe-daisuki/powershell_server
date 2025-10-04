
$scriptFileName = "srv/localhost20000.ps1"
$scriptPath = Join-Path $PSScriptRoot $scriptFileName

Start-Process powershell.exe -ArgumentList "-ExecutionPolicy bypass -NoProfile -WindowStyle Hidden -File `"$scriptPath`"" -WindowStyle Hidden

Write-Host @"

‚±‚ÌÂ‰æ–Ê‚Í•Â‚¶‚Ä‚à‘åä•v‚Å‚·B
~‚ğ‰Ÿ‚µ‚Ä•Â‚¶‚Ä‚­‚¾‚³‚¢B
"@ -BackgroundColor Black -ForegroundColor Yellow

exit