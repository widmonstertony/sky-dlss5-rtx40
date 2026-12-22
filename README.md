# Sky: Children of the Light (光遇 PC) — DLSS 5 + 4× Multi-Frame Generation (Vulkan / RTX 40)

One-click all-in-one installer, 4K performance tuning, log inspector, and clean uninstaller for running **BOTH DLSS 5 Neural Rendering AND 4× Multi-Frame Generation (2×/3×/4×)** simultaneously on **NVIDIA RTX 40 Series** GPUs in **Sky: Children of the Light (光遇 PC — NetEase FeverGames & Steam)**.

Clone this repository on any brand-new Windows PC and run **`1_Install_Sky_DLSS5.bat`** — it automatically downloads, SHA-256 verifies, configures, and registers every required component with zero manual file hunting. **No proprietary NVIDIA DLLs or large binaries are stored in Git.**

> [!CAUTION]
> **Online Game & Risk Warning (联网与风控提示)**
> Sky: Children of the Light is an online live-service game. Registering Vulkan implicit layers (`ReShade` + `ghostframe-4x`) and injecting third-party rendering add-ons carries a **non-zero risk of crashes or account enforcement**.
> - This project does **not** disable, tamper with, or bypass any game integrity/anti-cheat check.
> - Use strictly at your own risk.

---

## Architecture (How DLSS 5 + 4× MFG Work Together on Vulkan)

Sky runs natively on **Vulkan** with zero built-in DLSS, FSR, XeSS, or Streamline/DLSS-G. This repo chains two Vulkan layers in exact order:

```text
Sky.exe (Vulkan)
  │
  ▼  [1] HKLM Layer: ReShade 6.8+ + DLSS5-Feeder v2.0.0 + OptiScaler DLSS-NR
  │      • Estimates motion vectors with built-in shader & bridges Vulkan -> private D3D12
  │      • Runs RTX 40 FP16 compat DLSS 5 Neural Rendering (310.9.16.0, Passes=1, WorkingScale=0.5, Preset=2)
  │      • Copies DLSS 5 result back to Sky's Vulkan swapchain
  │
  ▼  [2] HKLM Layer: ghostframe-4x (widmonstertony/ghostframe-4x-vulkan v0.3.1-4x)
  │      • Requests +3 extra Vulkan swapchain images
  │      • Runs GPU motion estimation once, then synthesizes 3 interpolated sub-frames
  │        at t = 0.25, 0.50, 0.75 via WGSL compute shaders + presents 4 frames per real frame
  │      • Registered in HKLM so elevated launchers (NetEase FeverGames) load it reliably
  │
  ▼  NVIDIA Vulkan Driver -> Display
```

## What `1_Install_Sky_DLSS5.bat` Does Automatically on a Brand-New PC

1. **Auto-detects `Sky.exe`** (NetEase `FeverApps\sky\Sky.exe`, Steam `Sky Children of the Light\Sky.exe`, or prompts).
2. **Snapshots stock files** into `sky_stock_manifest.txt` for lossless one-click uninstall.
3. **Downloads & SHA-256 verifies**:
   - [`jlrouzies-fr/DLSS5-Feeder`](https://github.com/jlrouzies-fr/DLSS5-Feeder) `v2.0.0` (`DLSS5-Feeder-2.0.0.zip` + `Install-DLSS5Feeder.ps1`)
   - RTX 40 FP16-compatible `nvngx_dlssnr.dll` (`310.9.16.0`) + `nvngx_dlss.dll` from [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) `NR-v0.10.17` (or reuses local files if placed in `local\`)
   - [`widmonstertony/ghostframe-4x-vulkan`](https://github.com/widmonstertony/ghostframe-4x-vulkan) `v0.3.1-4x` (`ghostframe-4x-windows-x64.zip`)
4. **Installs & Tunes DLSS 5**:
   - Registers ReShade 6.8+ Vulkan implicit layer (`HKLM`) + adds `Sky.exe` to `ReShadeApps.ini`.
   - Applies 8× 4K performance tuning to `OptiScaler.ini`: `Passes=1`, `WorkingScale=0.5`, `Preset=2` (`Crazy Cuckoo Small FP8`), avoiding the ~20 FPS bottleneck of full-res 2-pass defaults at 3840×2400.
5. **Installs & Enables 4× Vulkan Frame Generation**:
   - Deploys `ghostframe_layer.dll` + `ghostframe_layer.json` to `C:\ProgramData\ghostframe\` and registers it in **`HKLM\SOFTWARE\Khronos\Vulkan\ImplicitLayers`** (essential because NetEase FeverGames launches `Sky.exe` elevated as Administrator, where the Vulkan loader ignores `HKCU`).
   - Writes `Sky.exe=4x` to `%LOCALAPPDATA%\ghostframe\games.cfg`.
   - Starts `ghostframe-tray.exe` in the system tray for live `real → 4× FPS` monitoring and instant **Off / 2× / 3× / 4×** switching without restarting Sky.

---

## Requirements

- **GPU**: NVIDIA GeForce **RTX 40 Series** (Ada Lovelace, e.g., RTX 4070 / 4080 / 4090 / 4090 Laptop 16GB)
- **Driver**: NVIDIA Game Ready Driver **616.64+** (tested on **621.47**)
- **OS**: Windows 10 / 11 (64-bit)

## Quick Start (Brand-New PC)

1. **Close Sky completely.**
2. Double-click **`1_Install_Sky_DLSS5.bat`** (accept the UAC prompts for registering the two `HKLM` Vulkan layers).
   - *(Optional: run `powershell -ExecutionPolicy Bypass -File scripts\install_sky.ps1 -Skip4xFG` to install DLSS 5 only.)*
3. Launch Sky normally (e.g., via NetEase FeverGames QR login or Steam).
4. **In-game controls**:
   - **`Alt+C`**: Open **DLSS 5 Feeder** live menu (toggle DLSS 5, preset, style, working scale).
   - **`Home`**: Open **ReShade** overlay.
   - **System tray (`ghostframe-tray`)**: Click the ghost icon in the bottom-right taskbar to see live `Sky.exe XX → XXX FPS (4×)` and switch **Off / 2× / 3× / 4×** on the fly.
5. Run **`3_Check_Log.bat`** anytime to verify `HKLM` Vulkan layers, `games.cfg`, live `ghostframe` session FPS, `[DlssNr]` settings, and `dlss5-feed.log`.

## One-Click Uninstall & Restore

Double-click **`2_Uninstall_Sky_DLSS5.bat`** to cleanly remove:
- Every file/folder added to the Sky game directory (via `sky_stock_manifest.txt`),
- `Sky.exe` from `C:\ProgramData\ReShade\ReShadeApps.ini`,
- `ghostframe-4x` (`HKLM` & `HKCU` Vulkan layers, `C:\ProgramData\ghostframe`, `%LOCALAPPDATA%\ghostframe`, and tray autostart).

## Credits & Upstream Projects

- [`jlrouzies-fr/DLSS5-Feeder`](https://github.com/jlrouzies-fr/DLSS5-Feeder) (`v2.0.0`)
- [`widmonstertony/ghostframe-4x-vulkan`](https://github.com/widmonstertony/ghostframe-4x-vulkan) (fork of MIT-licensed [`Lyamon4/ghostframe`](https://github.com/Lyamon4/ghostframe))
- [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) & [`jlrouzies-fr/OptiScaler-DLSSNR-PreSR-Multipass`](https://github.com/jlrouzies-fr/OptiScaler-DLSSNR-PreSR-Multipass)
- [`crosire/reshade`](https://github.com/crosire/reshade)
