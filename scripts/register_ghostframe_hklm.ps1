param(
    [Parameter(Mandatory=$true)][string]$LayerDllSource
)

$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -LayerDllSource `"$LayerDllSource`"" -Wait
    exit 0
}

$sysDir = "C:\ProgramData\ghostframe"
New-Item -ItemType Directory -Force -Path $sysDir | Out-Null
Copy-Item -Path $LayerDllSource -Destination (Join-Path $sysDir "ghostframe_layer.dll") -Force

$jsonPath = Join-Path $sysDir "ghostframe_layer.json"
$manifest = @'
{
  "file_format_version": "1.2.0",
  "layer": {
    "name": "VK_LAYER_GHOSTFRAME_framegen",
    "type": "GLOBAL",
    "library_path": ".\\ghostframe_layer.dll",
    "api_version": "1.3.0",
    "implementation_version": "1",
    "description": "ghostframe-4x: open-source 2x/3x/4x Vulkan frame generation",
    "functions": {
      "vkNegotiateLoaderLayerInterfaceVersion": "vkNegotiateLoaderLayerInterfaceVersion"
    },
    "disable_environment": { "DISABLE_GHOSTFRAME": "1" }
  }
}
'@
[System.IO.File]::WriteAllText($jsonPath, $manifest, (New-Object System.Text.UTF8Encoding $false))

# Register in HKLM so elevated/Administrator Vulkan games (e.g. NetEase FeverGames Sky) load the layer
& reg.exe add "HKLM\SOFTWARE\Khronos\Vulkan\ImplicitLayers" /v $jsonPath /t REG_DWORD /d 0 /f | Out-Null

# Remove duplicate HKCU entry if present so non-elevated apps do not double-load
$hkcuJson = Join-Path $env:LOCALAPPDATA "ghostframe\ghostframe_layer.json"
& reg.exe delete "HKCU\Software\Khronos\Vulkan\ImplicitLayers" /v $hkcuJson /f 2>$null | Out-Null
