param([string]$GameExe = "")

. (Join-Path $PSScriptRoot "common.ps1")
$skyExe = Find-SkyExe -ExplicitExe $GameExe
$skyDir = Split-Path $skyExe -Parent

Write-Host "================ HKLM Vulkan ImplicitLayers ================" -ForegroundColor Cyan
$hklm = Get-Item "HKLM:\SOFTWARE\Khronos\Vulkan\ImplicitLayers" -ErrorAction SilentlyContinue
if ($hklm) {
    $hklm.Property | ForEach-Object {
        Write-Host ("  {0} = {1}" -f $_, (Get-ItemProperty "HKLM:\SOFTWARE\Khronos\Vulkan\ImplicitLayers").$_)
    }
}

Write-Host "================ ghostframe-4x Status ================" -ForegroundColor Cyan
$gfDir = Join-Path $env:LOCALAPPDATA "ghostframe"
$cfgPath = Join-Path $gfDir "games.cfg"
if (Test-Path $cfgPath) {
    Write-Host "games.cfg:" -ForegroundColor Green
    Get-Content $cfgPath | ForEach-Object { Write-Host "  $_" }
} else {
    Write-Host "  games.cfg not found" -ForegroundColor Yellow
}
$tray = Get-Process -Name "ghostframe-tray" -ErrorAction SilentlyContinue
Write-Host ("ghostframe-tray running: " + [bool]$tray)
$sessionsDir = Join-Path $gfDir "sessions"
if (Test-Path $sessionsDir) {
    Get-ChildItem $sessionsDir -Filter "*.json" -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host ("  Session $($_.Name): " + (Get-Content $_.FullName -Raw))
    }
}

Write-Host "================ Sky OptiScaler.ini [DlssNr] ================" -ForegroundColor Cyan
$optiIni = Join-Path $skyDir "OptiScaler.ini"
if (Test-Path $optiIni) {
    Select-String -Path $optiIni -Pattern "^\[DlssNr\]|^(Enabled|Passes|WorkingScale|Preset|Style)=" | ForEach-Object {
        Write-Host ("  L{0}: {1}" -f $_.LineNumber, $_.Line)
    }
}

foreach ($name in @("dlss5-feed.log", "OptiScaler.log", "ReShade.log")) {
    $p = Join-Path $skyDir $name
    Write-Host "================ $name ================" -ForegroundColor Cyan
    if (Test-Path $p) {
        Select-String -Path $p -Pattern "2\.0\.0|DLSS5|Neural|DLSS-NR|OptiScaler|feature 18|Vulkan|ENGAGED|distinct image|STALL|Error|FAIL|WARN" | Select-Object -Last 30 | ForEach-Object {
            Write-Host ("L{0}: {1}" -f $_.LineNumber, $_.Line)
        }
    } else {
        Write-Host "  (not found yet)" -ForegroundColor Yellow
    }
}
