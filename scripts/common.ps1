function Find-SkyExe {
    param([string]$ExplicitExe)
    if ($ExplicitExe -and (Test-Path $ExplicitExe)) {
        if ((Get-Item $ExplicitExe).PSIsContainer) {
            $p = Join-Path $ExplicitExe "Sky.exe"
            if (Test-Path $p) { return $p }
        } else {
            return $ExplicitExe
        }
    }
    $subPaths = @(
        "FeverApps\sky\Sky.exe",
        "Program Files (x86)\Steam\steamapps\common\Sky Children of the Light\Sky.exe",
        "Program Files\Steam\steamapps\common\Sky Children of the Light\Sky.exe",
        "SteamLibrary\steamapps\common\Sky Children of the Light\Sky.exe",
        "Games\sky\Sky.exe"
    )
    foreach ($drive in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in $subPaths) {
            $candidate = Join-Path $drive.Root $sub
            if (Test-Path $candidate) { return $candidate }
        }
    }
    while ($true) {
        $inputPath = Read-Host "Enter full path to Sky.exe (or folder containing Sky.exe)"
        $inputPath = $inputPath.Trim('"')
        if (Test-Path $inputPath) {
            if ((Get-Item $inputPath).PSIsContainer) {
                $p = Join-Path $inputPath "Sky.exe"
                if (Test-Path $p) { return $p }
            } elseif ($inputPath -match 'Sky\.exe$') {
                return $inputPath
            }
        }
        Write-Host "[ERROR] Sky.exe not found at: $inputPath" -ForegroundColor Red
    }
}
