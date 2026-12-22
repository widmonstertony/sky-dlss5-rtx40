param([string]$GameExe = "")

. (Join-Path $PSScriptRoot "common.ps1")
$skyExe = Find-SkyExe -ExplicitExe $GameExe
$skyDir = Split-Path $skyExe -Parent

foreach ($name in @("dlss5-feed.log", "OptiScaler.log", "ReShade.log")) {
    $p = Join-Path $skyDir $name
    Write-Host "================ $name ================" -ForegroundColor Cyan
    if (Test-Path $p) {
        Select-String -Path $p -Pattern "2\.0\.0|DLSS5|Neural|DLSS-NR|OptiScaler|feature 18|Vulkan|ENGAGED|Error|FAIL|WARN" | Select-Object -First 40 | ForEach-Object {
            Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
        }
    } else {
        Write-Host "  (not found yet)" -ForegroundColor Yellow
    }
}
