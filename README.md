# Sky: Children of the Light (光遇 PC) — DLSS 5 (Vulkan) for RTX 40 Series

One-click installer, log inspector, and manifest-based clean uninstaller for running **DLSS 5 Neural Rendering (DLSS-NR)** on **NVIDIA RTX 40 Series** GPUs in **Sky: Children of the Light (光遇 PC / Steam & NetEase FeverGames)**.

Built around upstream [`jlrouzies-fr/DLSS5-Feeder`](https://github.com/jlrouzies-fr/DLSS5-Feeder) (`v2.0.0`, SHA-256 verified) + ReShade 6.8+ Vulkan Layer + OptiScaler DLSS-NR. **No proprietary NVIDIA DLLs or large binaries are hosted in this repository.**

> [!CAUTION]
> **Online Game & Anti-Cheat Risk Warning (联网与风控提示)**
> Sky: Children of the Light is an online live-service game (Steam / NetEase PC). Registering a Vulkan ReShade layer and injecting third-party rendering add-ons (`DLSS5-Feeder` + `OptiScaler DLSS-NR`) carries a **non-zero risk of crashes or account enforcement**.
> - This project does **not** disable, tamper with, or bypass any game integrity/anti-cheat check.
> - Use strictly at your own risk.

---

## Why `DLSS5-Feeder` Is Required for Sky

- **Graphics API**: Native **Vulkan** (no DirectX 11 / DirectX 12 mode).
- **Upscaling / Frame Gen**: Zero native DLSS / FSR / XeSS / Streamline / DLSS-G.
- Standard OptiScaler alone cannot hook a game that never calls DLSS/FSR/XeSS. **`DLSS5-Feeder v2.0.0`** runs inside ReShade's Vulkan layer, estimates motion vectors with its built-in shader, synthesizes a DLAA contract, and drives **OptiScaler DLSS-NR** live with an **`Alt+C`** in-game menu.
- **Frame Generation (插帧) on RTX 40**:
  - Native DLSS 4 4× MFG is **not** available on Vulkan titles without native Streamline/DLSS-G.
  - For **2× Frame Generation**, enable **NVIDIA Smooth Motion** for `Sky.exe` inside the **NVIDIA App** (natively supported on RTX 40 with Driver 571.86+ on Vulkan).
  - For **3×/4× Frame Generation**, pair DLSS 5 with an external capture-based frame generator such as **Lossless Scaling (LSFG)**.

---

## Requirements

- **GPU**: NVIDIA GeForce **RTX 40 Series** (Ada Lovelace)
- **Driver**: NVIDIA Game Ready Driver **616.64+** (tested on **621.47**)
- **RTX 40 `nvngx_dlssnr.dll`**: Upstream NVIDIA-signed `nvngx_dlssnr.dll` only initializes Neural Rendering on RTX 50 GPUs. On **RTX 40**, place an RTX 40 FP16-compatible `nvngx_dlssnr.dll` (e.g., `310.9.16.0` compat FP16) into `local\nvngx_dlssnr.dll` (or let the installer reuse one cached from [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked) `NR-v0.10.17`).

## Quick Start

1. **Close Sky completely.**
2. Double-click **`1_Install_Sky_DLSS5.bat`** (or run `powershell -ExecutionPolicy Bypass -File scripts\install_sky.ps1`).
   - Auto-detects `Sky.exe` (NetEase FeverGames `FeverApps\sky` or Steam `steamapps\common\Sky Children of the Light`) or prompts for its path.
   - Snapshots the stock files of the Sky folder into `sky_stock_manifest.txt` for lossless uninstall.
   - Downloads & SHA-256 verifies `DLSS5-Feeder-2.0.0.zip` and `Install-DLSS5Feeder.ps1` from upstream GitHub into `.cache/`.
   - Prompts **once** for UAC so ReShade can register its Vulkan implicit layer and add `Sky.exe` to `C:\ProgramData\ReShade\ReShadeApps.ini`.
   - Runs `Verify-DLSS5Feeder.ps1` to verify every component.
3. Launch Sky normally (e.g., via NetEase FeverGames QR login or Steam).
4. Press **`Alt+C`** in-game to open the **DLSS 5 Feeder** live menu (`Home` opens ReShade).

## Utilities Included

- `1_Install_Sky_DLSS5.bat` — Snapshot stock files, fetch & verify `DLSS5-Feeder v2.0.0`, install for Vulkan + OptiScaler DLSS-NR.
- `2_Uninstall_Sky_DLSS5.bat` — Cleanly remove every added file/folder using the stock manifest and remove `Sky.exe` from `ReShadeApps.ini`.
- `3_Check_Log.bat` — Inspect `dlss5-feed.log`, `OptiScaler.log`, and `ReShade.log`.

## Credits & Upstream Projects

- [`jlrouzies-fr/DLSS5-Feeder`](https://github.com/jlrouzies-fr/DLSS5-Feeder) (`v2.0.0`)
- [`jlrouzies-fr/OptiScaler-DLSSNR-PreSR-Multipass`](https://github.com/jlrouzies-fr/OptiScaler-DLSSNR-PreSR-Multipass) / [`ShyVortex/dlss-unlocked`](https://github.com/ShyVortex/dlss-unlocked)
- [`crosire/reshade`](https://github.com/crosire/reshade)
