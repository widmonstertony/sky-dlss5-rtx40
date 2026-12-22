param(
    [string]$GameExe = "",
    [string]$DlssNrDll = "",
    [string]$DlssDll = ""
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "common.ps1")

$repoRoot = Split-Path $PSScriptRoot -Parent
$cacheDir = Join-Path $repoRoot ".cache"
$localDir = Join-Path $repoRoot "local"
New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null

$skyExe = Find-SkyExe -ExplicitExe $GameExe
$skyDir = Split-Path $skyExe -Parent

$running = Get-Process -Name "Sky" -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "[WARNING] Sky.exe is currently running. Please close Sky first and re-run." -ForegroundColor Yellow
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Sky: Children of the Light (Vulkan) - DLSS 5 Installer" -ForegroundColor Cyan
Write-Host " Target: $skyExe" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# Snapshot stock directory once before first install
$manifestPath = Join-Path $repoRoot "sky_stock_manifest.txt"
if (-not (Test-Path $manifestPath)) {
    (Get-ChildItem -Path $skyDir -Force | Select-Object -ExpandProperty Name) | Set-Content -Path $manifestPath -Encoding UTF8
    Write-Host "[Backup] Saved stock directory manifest to sky_stock_manifest.txt" -ForegroundColor Green
}

# Fetch and SHA-256 verify upstream DLSS5-Feeder v2.0.0
$feederTag = "v2.0.0"
$feederZip = Join-Path $cacheDir "DLSS5-Feeder-2.0.0.zip"
$feederPs1 = Join-Path $cacheDir "Install-DLSS5Feeder.ps1"
$expectedSha = "fa41fe2c5d3da803688775b802dc373a922daab0e721c8154a17066fcdd62584"

if (-not (Test-Path $feederZip)) {
    Write-Host "[Download] Fetching DLSS5-Feeder-2.0.0.zip..." -ForegroundColor Cyan
    & curl.exe -L --retry 3 -sS -o $feederZip "https://github.com/jlrouzies-fr/DLSS5-Feeder/releases/download/$feederTag/DLSS5-Feeder-2.0.0.zip"
}
$actualSha = (Get-FileHash $feederZip -Algorithm SHA256).Hash.ToLower()
if ($actualSha -ne $expectedSha) {
    Write-Host "[ERROR] SHA-256 mismatch for DLSS5-Feeder-2.0.0.zip! Expected $expectedSha, got $actualSha" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Verified DLSS5-Feeder-2.0.0.zip SHA-256." -ForegroundColor Green

if (-not (Test-Path $feederPs1)) {
    Write-Host "[Download] Fetching Install-DLSS5Feeder.ps1..." -ForegroundColor Cyan
    & curl.exe -L --retry 3 -sS -o $feederPs1 "https://github.com/jlrouzies-fr/DLSS5-Feeder/releases/download/$feederTag/Install-DLSS5Feeder.ps1"
}

# Locate RTX 40 compatible nvngx_dlssnr.dll if available locally
$nrCandidates = @(
    $DlssNrDll,
    (Join-Path $localDir "nvngx_dlssnr.dll"),
    "D:\Downloads\Sky-DLSS5\local\nvngx_dlssnr.dll",
    "D:\Downloads\WuWa-DLSS5-4xMFG\payload\nvngx_dlssnr.dll"
) | Where-Object { $_ -and (Test-Path $_) }

$dlssCandidates = @(
    $DlssDll,
    (Join-Path $localDir "nvngx_dlss.dll"),
    "D:\Downloads\Sky-DLSS5\local\nvngx_dlss.dll",
    "D:\Downloads\WuWa-DLSS5-4xMFG\payload\OptiScaler\streamline\nvngx_dlss.dll"
) | Where-Object { $_ -and (Test-Path $_) }

$invokeArgs = @{
    GameExe    = $skyExe
    Api        = "Vulkan"
    Consumer   = "OptiScaler"
    HelperMode = "No"
    FeederZip  = $feederZip
}
if ($nrCandidates.Count -gt 0) {
    $invokeArgs.DlssNrDll = $nrCandidates[0]
    Write-Host "[Runtime] Using RTX 40 compatible nvngx_dlssnr.dll: $($nrCandidates[0])" -ForegroundColor Green
} else {
    Write-Host "[Note] No local RTX 40 nvngx_dlssnr.dll found in local\. Upstream installer will download stock runtime (RTX 50 only)." -ForegroundColor Yellow
    Write-Host "       For RTX 40, place an RTX 40 FP16 compat nvngx_dlssnr.dll in local\nvngx_dlssnr.dll and re-run." -ForegroundColor Yellow
}
if ($dlssCandidates.Count -gt 0) {
    $invokeArgs.DlssDll = $dlssCandidates[0]
}

Write-Host ""
Write-Host "[Note] ReShade will request ONE UAC prompt to register its Vulkan implicit layer for Sky.exe." -ForegroundColor Yellow
& $feederPs1 @invokeArgs

Write-Host ""
Write-Host "[DONE] Press [Alt+C] in Sky for the live DLSS 5 Feeder menu, [Home] for ReShade." -ForegroundColor Green
Write-Host "       For 2x Frame Gen on RTX 40 Vulkan: enable NVIDIA Smooth Motion for Sky.exe in NVIDIA App." -ForegroundColor Cyan
