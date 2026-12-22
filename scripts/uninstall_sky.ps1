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

if (-not (Test-Path $manifestPath)) {
    Write-Host "[ERROR] Stock manifest not found at $manifestPath" -ForegroundColor Red
    exit 1
}

$stockSet = @{}
Get-Content $manifestPath | ForEach-Object { if ($_) { $stockSet[$_.ToLower()] = $true } }

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Sky: Children of the Light - Uninstall DLSS 5 Feeder" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$removed = 0
Get-ChildItem -Path $skyDir -Force | ForEach-Object {
    if (-not $stockSet.ContainsKey($_.Name.ToLower())) {
        Write-Host "[Remove] $($_.Name)" -ForegroundColor Green
        Remove-Item -Path $_.FullName -Recurse -Force
        $removed++
    }
}
Write-Host "[Info] Removed $removed added file(s)/folder(s) from $skyDir." -ForegroundColor Cyan

$appsIni = "C:\ProgramData\ReShade\ReShadeApps.ini"
if (Test-Path $appsIni) {
    $content = Get-Content $appsIni -Raw
    if ($content -match [regex]::Escape($skyExe)) {
        $escaped = [regex]::Escape($skyExe)
        $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if (-not $isAdmin) {
            Write-Host "[Info] Requesting UAC to remove Sky.exe from ReShadeApps.ini..." -ForegroundColor Yellow
            $cmd = "`$p='$appsIni'; `$lines=Get-Content `$p | Where-Object { `$_ -notmatch '$escaped' }; Set-Content `$p `$lines -Encoding UTF8"
            Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -Command `"$cmd`"" -Wait
        } else {
            $lines = Get-Content $appsIni | Where-Object { $_ -notmatch $escaped }
            Set-Content $appsIni $lines -Encoding UTF8
        }
        Write-Host "[OK] Removed $skyExe from ReShadeApps.ini" -ForegroundColor Green
    }
}

Write-Host ""
Write-Host "[DONE] Sky restored cleanly!" -ForegroundColor Green
