param(
    [string]$GameExe = "",
    [string]$DlssNrDll = "",
    [string]$DlssDll = "",
    [switch]$Skip4xFG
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

Write-Host "=================================================================" -ForegroundColor Cyan
Write-Host " Sky: Children of the Light (Vulkan) - DLSS 5 + 4x FG Installer" -ForegroundColor Cyan
Write-Host " Target: $skyExe" -ForegroundColor Cyan
Write-Host "=================================================================" -ForegroundColor Cyan

# 1. Snapshot stock directory once before first install
$manifestPath = Join-Path $repoRoot "sky_stock_manifest.txt"
if (-not (Test-Path $manifestPath)) {
    (Get-ChildItem -Path $skyDir -Force | Select-Object -ExpandProperty Name) | Set-Content -Path $manifestPath -Encoding UTF8
    Write-Host "[Backup] Saved stock directory manifest to sky_stock_manifest.txt" -ForegroundColor Green
}

# 2. Fetch and SHA-256 verify upstream DLSS5-Feeder v2.0.0
$feederTag = "v2.0.0"
$feederZip = Join-Path $cacheDir "DLSS5-Feeder-2.0.0.zip"
$feederPs1 = Join-Path $cacheDir "Install-DLSS5Feeder.ps1"
$expectedFeederSha = "fa41fe2c5d3da803688775b802dc373a922daab0e721c8154a17066fcdd62584"

if (-not (Test-Path $feederZip)) {
    Write-Host "[Download] Fetching DLSS5-Feeder-2.0.0.zip..." -ForegroundColor Cyan
    & curl.exe -L --retry 3 -sS -o $feederZip "https://github.com/jlrouzies-fr/DLSS5-Feeder/releases/download/$feederTag/DLSS5-Feeder-2.0.0.zip"
}
$actualFeederSha = (Get-FileHash $feederZip -Algorithm SHA256).Hash.ToLower()
if ($actualFeederSha -ne $expectedFeederSha) {
    Write-Host "[ERROR] SHA-256 mismatch for DLSS5-Feeder-2.0.0.zip! Expected $expectedFeederSha, got $actualFeederSha" -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Verified DLSS5-Feeder-2.0.0.zip SHA-256." -ForegroundColor Green

if (-not (Test-Path $feederPs1)) {
    Write-Host "[Download] Fetching Install-DLSS5Feeder.ps1..." -ForegroundColor Cyan
    & curl.exe -L --retry 3 -sS -o $feederPs1 "https://github.com/jlrouzies-fr/DLSS5-Feeder/releases/download/$feederTag/Install-DLSS5Feeder.ps1"
}

# 3. Locate or auto-fetch RTX 40 FP16 compat nvngx_dlssnr.dll (310.9.16.0) + nvngx_dlss.dll
$rtx40Cache = Join-Path $cacheDir "rtx40-runtime"
$expectedNrSha = "cdfa6c1ec784867182164c7836f324f087b5c9f374d0c9fe46f54999feabf3ed"

$nrCandidates = @(
    $DlssNrDll,
    (Join-Path $localDir "nvngx_dlssnr.dll"),
    (Join-Path $rtx40Cache "nvngx_dlssnr.dll"),
    "D:\Downloads\Sky-DLSS5\local\nvngx_dlssnr.dll",
    "D:\Downloads\WuWa-DLSS5-4xMFG\payload\nvngx_dlssnr.dll"
) | Where-Object { $_ -and (Test-Path $_) }

$dlssCandidates = @(
    $DlssDll,
    (Join-Path $localDir "nvngx_dlss.dll"),
    (Join-Path $rtx40Cache "nvngx_dlss.dll"),
    "D:\Downloads\Sky-DLSS5\local\nvngx_dlss.dll",
    "D:\Downloads\WuWa-DLSS5-4xMFG\payload\OptiScaler\streamline\nvngx_dlss.dll"
) | Where-Object { $_ -and (Test-Path $_) }

if ($nrCandidates.Count -eq 0 -or $dlssCandidates.Count -eq 0) {
    $dlssUnlockedTag = "NR-v0.10.17"
    $dlssUnlockedZip = Join-Path $cacheDir "dlss-unlocked-standalone-$dlssUnlockedTag.zip"
    $existingZip = @(
        $dlssUnlockedZip,
        (Join-Path "$env:USERPROFILE\Downloads" "dlss-unlocked-standalone-$dlssUnlockedTag.zip"),
        "D:\Downloads\dlss-unlocked-standalone-$dlssUnlockedTag.zip"
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1

    if ($existingZip) {
        $dlssUnlockedZip = $existingZip
        Write-Host "[Cache] Reusing $dlssUnlockedZip for RTX 40 DLSS 5 runtimes..." -ForegroundColor Green
    } else {
        Write-Host "[Download] Fetching RTX 40 FP16 nvngx_dlssnr.dll (310.9.16.0) from ShyVortex/dlss-unlocked ($dlssUnlockedTag)..." -ForegroundColor Cyan
        & curl.exe -L --retry 3 --connect-timeout 20 -o $dlssUnlockedZip "https://github.com/ShyVortex/dlss-unlocked/releases/download/$dlssUnlockedTag/dlss-unlocked-standalone-$dlssUnlockedTag.zip"
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $dlssUnlockedZip)) {
            Write-Host "[ERROR] Failed to download dlss-unlocked archive." -ForegroundColor Red
            exit 1
        }
    }

    New-Item -ItemType Directory -Force -Path $rtx40Cache | Out-Null
    Write-Host "[Extract] Extracting nvngx_dlssnr.dll and nvngx_dlss.dll..." -ForegroundColor Cyan
    & tar.exe -xf $dlssUnlockedZip -C $rtx40Cache nvngx_dlssnr.dll OptiScaler/streamline/nvngx_dlss.dll
    $extractedDlss = Join-Path $rtx40Cache "OptiScaler\streamline\nvngx_dlss.dll"
    if (Test-Path $extractedDlss) {
        Move-Item -Path $extractedDlss -Destination (Join-Path $rtx40Cache "nvngx_dlss.dll") -Force
        Remove-Item -Path (Join-Path $rtx40Cache "OptiScaler") -Recurse -Force -ErrorAction SilentlyContinue
    }
    $nrFile = Join-Path $rtx40Cache "nvngx_dlssnr.dll"
    $nrHash = (Get-FileHash $nrFile -Algorithm SHA256).Hash.ToLower()
    if ($nrHash -ne $expectedNrSha) {
        Write-Host "[WARN] nvngx_dlssnr.dll SHA-256 differs from 310.9.16.0 FP16 reference ($nrHash)." -ForegroundColor Yellow
    } else {
        Write-Host "[OK] Verified RTX 40 FP16 compat nvngx_dlssnr.dll (310.9.16.0)." -ForegroundColor Green
    }
    $nrCandidates = @($nrFile)
    $dlssCandidates = @((Join-Path $rtx40Cache "nvngx_dlss.dll"))
}

$nrDllPath = $nrCandidates[0]
$dlssDllPath = $dlssCandidates[0]
Write-Host "[Runtime] Using nvngx_dlssnr.dll: $nrDllPath" -ForegroundColor Green
Write-Host "[Runtime] Using nvngx_dlss.dll:   $dlssDllPath" -ForegroundColor Green

# 4. Run upstream DLSS5-Feeder installer (ReShade 6.8+ Vulkan Layer + OptiScaler DLSS-NR)
Write-Host ""
Write-Host "[Step 1/3] Installing DLSS 5 Feeder + ReShade Vulkan Layer + OptiScaler DLSS-NR..." -ForegroundColor Cyan
Write-Host "           (ReShade will request a UAC prompt once to register its Vulkan implicit layer.)" -ForegroundColor Yellow

& $feederPs1 `
    -GameExe $skyExe `
    -Api Vulkan `
    -Consumer OptiScaler `
    -HelperMode No `
    -FeederZip $feederZip `
    -DlssNrDll $nrDllPath `
    -DlssDll $dlssDllPath

# 5. Apply 8x performance tuning to Sky's OptiScaler.ini (prevents ~20 FPS bottleneck at 4K)
Write-Host ""
Write-Host "[Step 2/3] Tuning OptiScaler.ini for RTX 40 4K performance (Passes=1, WorkingScale=0.5, Preset=2)..." -ForegroundColor Cyan
$optiIni = Join-Path $skyDir "OptiScaler.ini"
if (Test-Path $optiIni) {
    $lines = Get-Content $optiIni
    $section = ""
    $tuned = foreach ($line in $lines) {
        if ($line -match '^\[(.+)\]\s*$') { $section = $Matches[1] }
        if ($section -eq "DlssNr" -and $line -match '^Passes=') { "Passes=1" }
        elseif ($section -eq "DlssNr" -and $line -match '^WorkingScale=') { "WorkingScale=0.5" }
        elseif ($section -eq "DlssNr" -and $line -match '^Preset=') { "Preset=2" }
        else { $line }
    }
    [System.IO.File]::WriteAllLines($optiIni, $tuned, (New-Object System.Text.UTF8Encoding $false))
    Write-Host "[OK] Applied DLSS 5 performance preset to $optiIni" -ForegroundColor Green
} else {
    Write-Host "[WARN] OptiScaler.ini not found at $optiIni; skipping performance tuning." -ForegroundColor Yellow
}

# 6. Install ghostframe-4x Vulkan Multi-Frame Generation (2x / 3x / 4x)
if (-not $Skip4xFG) {
    Write-Host ""
    Write-Host "[Step 3/3] Installing ghostframe-4x Vulkan 4x Multi-Frame Generation (v0.3.1-4x)..." -ForegroundColor Cyan
    $gfTag = "v0.3.1-4x"
    $gfZip = Join-Path $cacheDir "ghostframe-4x-windows-x64.zip"
    if (-not (Test-Path $gfZip)) {
        Write-Host "[Download] Fetching ghostframe-4x-windows-x64.zip from widmonstertony/ghostframe-4x-vulkan..." -ForegroundColor Cyan
        & curl.exe -L --retry 3 -sS -o $gfZip "https://github.com/widmonstertony/ghostframe-4x-vulkan/releases/download/$gfTag/ghostframe-4x-windows-x64.zip"
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $gfZip)) {
            Write-Host "[ERROR] Failed to download ghostframe-4x-windows-x64.zip" -ForegroundColor Red
            exit 1
        }
    }

    $gfUserDir = Join-Path $env:LOCALAPPDATA "ghostframe"
    $gfBinDir = Join-Path $gfUserDir "bin"
    New-Item -ItemType Directory -Force -Path $gfBinDir | Out-Null

    # Stop existing tray before overwriting binaries
    Get-Process -Name "ghostframe-tray" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 300

    & tar.exe -xf $gfZip -C $gfBinDir
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERROR] Failed to extract $gfZip" -ForegroundColor Red
        exit 1
    }

    # Register Vulkan layer in HKLM (required for elevated NetEase FeverGames Sky.exe)
    Write-Host "           (Requesting UAC prompt once to register ghostframe-4x in HKLM Vulkan ImplicitLayers...)" -ForegroundColor Yellow
    & (Join-Path $PSScriptRoot "register_ghostframe_hklm.ps1") -LayerDllSource (Join-Path $gfBinDir "ghostframe_layer.dll")

    # Configure Sky.exe=4x in games.cfg (preserving other games if already configured)
    $cfgPath = Join-Path $gfUserDir "games.cfg"
    $existingLines = @()
    if (Test-Path $cfgPath) {
        $existingLines = Get-Content $cfgPath | Where-Object { $_ -notmatch '^\s*Sky\.exe\s*=' }
    }
    if ($existingLines.Count -eq 0) {
        $existingLines = @("# ghostframe-4x per-game settings")
    }
    $newLines = @($existingLines) + @("Sky.exe=4x")
    [System.IO.File]::WriteAllLines($cfgPath, $newLines, (New-Object System.Text.UTF8Encoding $false))
    Write-Host "[OK] Configured $cfgPath -> Sky.exe=4x" -ForegroundColor Green

    # Start tray app in normal (non-elevated) user session so it never blocks and stays visible on taskbar
    $trayExe = Join-Path $gfBinDir "ghostframe-tray.exe"
    Start-Process -FilePath $trayExe -WorkingDirectory $gfBinDir
    & reg.exe add "HKCU\Software\Microsoft\Windows\CurrentVersion\Run" /v "ghostframe" /t REG_SZ /d "`"$trayExe`"" /f | Out-Null
    Write-Host "[OK] Started ghostframe-tray.exe (system tray: Off / 2x / 3x / 4x live switch)." -ForegroundColor Green
}

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Green
Write-Host " [DONE] Sky DLSS 5 (Pre-tuned) + 4x Vulkan FG installed!" -ForegroundColor Green
Write-Host "=================================================================" -ForegroundColor Green
Write-Host "  1. Launch Sky normally (NetEase FeverGames QR login or Steam)." -ForegroundColor Cyan
Write-Host "  2. Press [Alt+C] in-game for the live DLSS 5 Feeder menu ([Home] for ReShade)." -ForegroundColor Cyan
Write-Host "  3. Click the ghostframe icon in the system tray to view real -> 4x FPS and switch Off/2x/3x/4x live." -ForegroundColor Cyan
Write-Host "  4. Run 3_Check_Log.bat to verify both DLSS 5 and ghostframe-4x." -ForegroundColor Cyan
