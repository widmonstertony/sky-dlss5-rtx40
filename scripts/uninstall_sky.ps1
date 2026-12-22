param([string]$GameExe = "")

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$repoRoot = Split-Path $PSScriptRoot -Parent
$skyExe = Find-SkyExe -ExplicitExe $GameExe
$skyDir = Split-Path $skyExe -Parent
$manifestPath = Join-Path $repoRoot "sky_stock_manifest.txt"

$running = Get-Process -Name "Sky" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[WARNING] Please close Sky.exe completely before uninstalling." -ForegroundColor Yellow
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Sky: Children of the Light - Uninstall DLSS 5 + 4x FG" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Remove added files from Sky directory using stock manifest
if (Test-Path $manifestPath) {
    $stockSet = @{}
    Get-Content $manifestPath | ForEach-Object { if ($_) { $stockSet[$_.ToLower()] = $true } }
    $removed = 0
    Get-ChildItem -Path $skyDir -Force | ForEach-Object {
        if (-not $stockSet.ContainsKey($_.Name.ToLower())) {
            Write-Host "[Remove] $($_.Name)" -ForegroundColor Green
            Remove-Item -Path $_.FullName -Recurse -Force
            $removed++
        }
    }
    Write-Host "[Info] Removed $removed added file(s)/folder(s) from $skyDir." -ForegroundColor Cyan
} else {
    Write-Host "[WARN] sky_stock_manifest.txt not found; skipping game folder cleanup." -ForegroundColor Yellow
}

# 2. Stop ghostframe-tray and clean user-level ghostframe files/autostart
Get-Process -Name "ghostframe-tray" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
& reg.exe delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "ghostframe" /f 2>$null | Out-Null
$gfUserDir = Join-Path $env:LOCALAPPDATA "ghostframe"
$hkcuJson = Join-Path $gfUserDir "ghostframe_layer.json"
& reg.exe delete "HKCU\Software\Khronos\Vulkan\ImplicitLayers" /v $hkcuJson /f 2>$null | Out-Null
if (Test-Path $gfUserDir) {
    Remove-Item -Path $gfUserDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[Removed] $gfUserDir" -ForegroundColor Green
}

# 3. Clean HKLM entries (ReShadeApps.ini Sky entry + ghostframe-4x HKLM layer) via one UAC prompt
$escapedSky = [regex]::Escape($skyExe)
$cleanupScript = @"
`$appsIni = 'C:\ProgramData\ReShade\ReShadeApps.ini'
if (Test-Path `$appsIni) {
    `$lines = Get-Content `$appsIni | Where-Object { `$_ -notmatch '$escapedSky' }
    [System.IO.File]::WriteAllLines(`$appsIni, `$lines, (New-Object System.Text.UTF8Encoding `$false))
}
& reg.exe delete 'HKLM\SOFTWARE\Khronos\Vulkan\ImplicitLayers' /v 'C:\ProgramData\ghostframe\ghostframe_layer.json' /f 2>`$null | Out-Null
if (Test-Path 'C:\ProgramData\ghostframe') {
    Remove-Item -Path 'C:\ProgramData\ghostframe' -Recurse -Force -ErrorAction SilentlyContinue
}
"@

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "[Info] Requesting UAC once to clean HKLM Vulkan layer & ReShadeApps.ini..." -ForegroundColor Yellow
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cleanupScript))
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -EncodedCommand $encoded" -Wait
} else {
    Invoke-Expression $cleanupScript
}

Write-Host ""
Write-Host "[DONE] Both DLSS 5 and ghostframe-4x have been uninstalled cleanly!" -ForegroundColor Green
