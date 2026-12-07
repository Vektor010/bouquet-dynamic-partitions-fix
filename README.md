<div align="center">

<img src="assets/branding/cyber_60fps_tulip_banner.svg" alt="Redmi Note 6 Pro (tulip) Dynamic Partitions Fix — Dark Cyber-Obsidian Banner" width="100%"/>

# Redmi Note 6 Pro (`tulip`) Dynamic Partitions Fix

**Automated `Error 1` (`cust` size mismatch) patcher, F2FS recovery bootloop fix, and Android 15–17 flashing toolkit for Xiaomi Redmi Note 6 Pro (`SDM636`).**

[![Release](https://img.shields.io/badge/Release-v2.4.0-10B981?style=flat-square&logo=github&logoColor=050814)](CHANGELOG.md)
[![Device](https://img.shields.io/badge/Device-Redmi_Note_6_Pro_(tulip)-00F0FF?style=flat-square&logo=xiaomi&logoColor=050814)](#overview)
[![Android](https://img.shields.io/badge/Android-15_%7C_16_%7C_17-8B5CF6?style=flat-square&logo=android&logoColor=050814)](#overview)
[![License](https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square)](LICENSE)

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)

<br/>

![Divider](assets/branding/cyber_60fps_divider.svg)

</div>

---

<a id="toc"></a>
## 📑 Table of Contents

- [1. What This Is & Why You Need It](#overview)
- [2. Quick Start (Beginner-Safe)](#quick-start)
- [3. Navigation & Task Selector](#guides)
- [4. Under the Hood (60fps Architecture & Patching)](#architecture)
- [5. Troubleshooting, Recovery & Rollback](#troubleshooting)
- [6. Kernels, Porting & Developer Benchmarks](#developers)
- [7. Project Structure & GitHub Topics](#topics)

---

<a id="overview"></a>
## 💡 What This Is & Why You Need It

Trying to flash a **Redmi Note 6 Pro (`tulip`) Custom ROM** (Android 15, 16, or 17) in **OrangeFox** or **TWRP Recovery** usually stops at two walls:

1. **`update_dynamic_partitions` `Error 1` (`Block device cust size is too small`):**  
   Unified **`bouquet`** ROMs for Snapdragon 636 expect **Redmi Note 5 Pro (`whyred`)** geometry (`832.0 MiB` = `872,415,232` bytes), whereas **`tulip`** has an **`830.8 MiB` (`871,366,656` bytes)** `cust` partition — `1 MiB` smaller! Android's `liblp` verifies exact block bounds via `ioctl(BLKGETSIZE64)` and aborts immediately with **Error 1**.
2. **Redmi Note 6 Pro F2FS Recovery Bootloop:**  
   Linux `4.19` Android 15–17 builds expect **`fscrypt v2`** storage encryption on **`F2FS`**. If `/data` stays on legacy `ext4`, `vold` fails mounting on boot and throws your phone back into Recovery.

### Device & Android Compatibility

| Category | Verified Status | Exact Technical Scope |
| :--- | :--- | :--- |
| **Target Device** | **Supported** | Xiaomi **Redmi Note 6 Pro** (`tulip`, `twolip`), **Snapdragon 636 (`SDM636`)**, Adreno 509, `3/4/6 GB` RAM, `32/64 GB` eMMC 5.1, `A-only`, `ARB 4` |
| **Hardware-Verified Android 17 ROMs** | **Confirmed on Device** | **VoltageOS 6.0** (`v4`, `v7`, `v11`) • **Project Infinity-X** (`v4.2`, `v4.3` Dec 7 Vanilla) tested on physical `tulip` (`SanKernel 1.2.1` & `SouthWest-NG 0.23.0`) |
| **Pattern-Compatible ROMs (`15 / 16 / 17`)** | **Supported by Patcher** | Unified `bouquet` / `whyred` **Retrofit Dynamic Partitions** archives carrying `872,415,232`-byte `cust` inside `unsparse_super_empty.img` / `super_dummy.img` |
| **Unsupported Hardware** | **Do NOT Use** | `lavender`, `violet`, `ugglite`/`ugg`, MediaTek phones, or native-`super` devices |

### What This Toolkit Fixes — and What It Never Touches

| ✅ Fixes Automatically / Safely | ❌ Out of Scope (Never Touched) |
| :--- | :--- |
| **Offline `Error 1` ROM Patch:** Adjusts `cust` (`872,415,232` -> `871,366,656` B) & recomputes `0PLA` **SHA-256** checksums in a new `*-tulip-fixed.zip` copy | Does **not** unlock the Xiaomi bootloader (must already be unlocked) |
| **F2FS Bootloop Guide:** Step-by-step OrangeFox/TWRP `Data` + `Cache` -> `F2FS` conversion & `Format Data` | Does **not** rewrite physical eMMC GPT partition boundaries |
| **Windows Fastboot Drivers:** Signed Xiaomi + Google USB drivers (`drivers/install_drivers.cmd`) + **AMD Ryzen USB 3.0** fixes | Does **not** modify bootloader (`xbl`, `tz`, `rpm`, `aboot`) or bypass FRP/Mi Account |
| **4 GB RAM & A17 Ref Fixes:** Optional reversible post-boot tuning (`2.5 GB` ZRAM, blur off, `schedutil`/`mq-deadline`) + **IR blaster (`/dev/spidev7.1`)** fixes | Never alters your original input `.zip` file |

> [!CAUTION]
> **MANDATORY SAFETY RULES BEFORE FLASHING:**
> 1. Switching to **F2FS** and running **`Format Data` (`yes`)** **erases all internal storage** (photos, chats, apps). Copy everything to your PC or MicroSD first!
> 2. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem` (`EFS`)!** Formatting `Cust` never changes its GPT byte size and can corrupt active `qti_dynamic_partitions`; wiping `EFS`/`Persist` breaks IMEI, LTE/Wi-Fi, and fingerprint sensors.

---

<a id="quick-start"></a>
## ⚡ Quick Start (Beginner-Safe)

1. **Back up first:** Copy personal files to your PC, then back up **`EFS`**, **`Persist`**, **`Modem`**, and **`Boot`** in OrangeFox onto **MicroSD / USB-OTG** ([Backup Guide](docs/en/BACKUP_AND_RESTORE.md)).
2. **Install drivers & Recovery:** Run [`drivers/install_drivers.cmd`](drivers/README.md) as Administrator and flash **OrangeFox R11.1 (`fox_R11.1`)** ([Recovery Guide](docs/en/RECOVERY_INSTALLATION.md)).
3. **Patch the ROM ZIP on Windows (Zero Python/7-Zip needed):**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*(Linux/macOS with Python `3.8+`:)*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/YourROM.zip"
```

4. **Flash in OrangeFox:** Copy `YourROM-tulip-fixed.zip` to MicroSD/OTG, or open `Menu -> ADB Sideload` and run from PC:

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

5. **Prevent the F2FS Bootloop (DO NOT REBOOT YET):** `Menu -> Manage Partitions -> Data -> Change FS -> F2FS -> Swipe`, repeat for `Cache -> F2FS`, then `Wipe -> Format Data -> yes`.
6. **Reboot System:** Wait `3–7` minutes for first Android `15–17` initialization.

---

<a id="guides"></a>
## 🧭 Navigation & Task Selector

| What You Need Right Now | English Guide | Russian Guide |
| :--- | :--- | :--- |
| Full beginner walkthrough (ADB, Fastboot, GPT, F2FS) | [Getting Started](docs/en/GETTING_STARTED.md) | [Руководство для новичка](docs/ru/GETTING_STARTED.md) |
| Fix `Error 1: Block device cust size is too small` automatically | [Automated Patcher](docs/en/AUTOMATIC_PATCH_GUIDE.md) | [Автоматический патчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md) |
| Hex-edit bytes yourself in HxD + SHA-256 script | [Manual Binary Patch](docs/en/MANUAL_PATCH_GUIDE.md) | [Ручной бинарный патч](docs/ru/MANUAL_PATCH_GUIDE.md) |
| Install OrangeFox `R11.1` / TWRP & convert to F2FS | [Recovery & F2FS Guide](docs/en/RECOVERY_INSTALLATION.md) | [Установка Recovery и F2FS](docs/ru/RECOVERY_INSTALLATION.md) |
| Safe Fastboot commands, `ARB 4` check & Ryzen USB fix | [Fastboot Cheat Sheet](docs/en/FASTBOOT_CHEAT_SHEET.md) | [Справочник Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md) |
| Fix Errors 1–6 (checksum, F2FS bootloop, R12 hang, `.bat` rights) | [Errors & Solutions](docs/en/ERRORS_AND_SOLUTIONS.md) | [Ошибки и решения](docs/ru/ERRORS_AND_SOLUTIONS.md) |
| Why `tulip` (`871,366,656` B) differs from `whyred` (`872,415,232` B) | [Partitions Explained](docs/en/PARTITIONS_EXPLAINED.md) | [Устройство разделов GPT](docs/ru/PARTITIONS_EXPLAINED.md) |
| Checked vs pattern-compatible ROM matrix | [Device Compatibility](docs/en/DEVICE_COMPATIBILITY.md) | [Таблица совместимости](docs/ru/DEVICE_COMPATIBILITY.md) |
| Back up `EFS`/`Persist` & safe MiFlash `clean all` rollback | [Backup & Restore](docs/en/BACKUP_AND_RESTORE.md) | [Бэкап и восстановление](docs/ru/BACKUP_AND_RESTORE.md) |
| Common questions (R11 FBE, OTA updates, Magisk/KernelSU) | [FAQ](docs/en/FAQ.md) | [Частые вопросы (FAQ)](docs/ru/FAQ.md) |

---

<a id="architecture"></a>
## ⚙️ Under the Hood (60fps Architecture & Patching)

<div align="center">
  <img src="assets/branding/cyber_60fps_flow_en.svg" alt="Tulip Error 1 and F2FS Bootloop Diagnostic Flow" width="100%"/>
</div>

### How `Retrofit Dynamic Partitions` Works on `tulip`

Redmi Note 6 Pro (`2018`) has **no hardware `super` partition**. Retrofit builds virtually join physical `system` and unused `cust` (`/dev/block/mmcblk0p63`) via the kernel's `dm-linear` mapper into `qti_dynamic_partitions`.

<div align="center">
  <img src="assets/branding/cyber_60fps_partitions_en.svg" alt="Retrofit Dynamic Partitions and Tulip Cust Layout" width="100%"/>
</div>

### Essential Fastboot Commands (`A-only`, `ARB 4`)

Use a **black USB 2.0 port** (especially on AMD Ryzen PCs) while in bootloader mode (`Volume Down + Power`):

```powershell
fastboot devices
fastboot getvar product
fastboot oem device-info
fastboot getvar anti
```

Flash and immediately boot custom recovery so factory MIUI cannot overwrite it:

```powershell
fastboot flash recovery recovery.img
fastboot boot recovery.img
```

> [!TIP]
> Always check `fastboot getvar anti` (`anti: 4`) before downgrading MIUI images — **never** flash older `ARB 3` firmware. Full Fastboot reference in [Fastboot Cheat Sheet](docs/en/FASTBOOT_CHEAT_SHEET.md).

---

<a id="troubleshooting"></a>
## 🚨 Troubleshooting, Recovery & Rollback

<div align="center">
  <img src="assets/branding/cyber_60fps_recovery_en.svg" alt="Recovery Diagnostic Matrix for Tulip" width="100%"/>
</div>

| Symptom | Root Cause | Fix |
| :--- | :--- | :--- |
| `Block device cust size is too small (expected 872415232, got 871366656)` | Unified `bouquet` metadata exceeds `tulip`'s `cust` block by `1 MiB` | Patch ZIP with `patch_tulip_dynamic_rom.ps1` |
| `Logical partition metadata has invalid checksum` | Manual hex edit saved without recalculating `0PLA` **SHA-256** | Re-run automated patcher on untouched original ZIP |
| Loops back to OrangeFox after first boot | `/data` left as `ext4`; `vold` crashes mounting `fscrypt v2` | Switch `Data` & `Cache` -> **F2FS** + `Format Data` (`yes`) |
| **OrangeFox R12** freezes on logo or **R11** shows random folders in `/sdcard` | R12 splash bug on some units; R11 cannot decrypt A17 `FBE` `/data` | Use **OrangeFox R11.1** + **MicroSD** or **`adb sideload`** |
| `install_drivers.cmd` fails with `Access is denied` | Script run without Administrator privilege | Right-click `drivers\install_drivers.cmd` -> **Run as Administrator** |

### Safe Rollback Options

* **Collect logs / restore `boot.img` from Windows:** run `.\scripts\tulip_diag.ps1 -Action CollectLogs` or `-Action Rollback`.
* **Revert post-boot A17 optimizations:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\restore_android17.ps1
```

* **Full factory return to stock MIUI:** Follow MiFlash **`clean all`** (`flash_all.bat` ONLY — **never `clean all and lock`**!) in [Backup & Restore Guide](docs/en/BACKUP_AND_RESTORE.md).

---

<a id="developers"></a>
## 🔧 Kernels, Porting & Developer Benchmarks

| Resource | What It Contains |
| :--- | :--- |
| **[Android 17 Verified Fix Pack (`v11` / InfX `v4.3`)](patches/tulip-a17-v11-fixes/README.md)** | Live-verified **IR blaster (`/dev/spidev7.1`)** `.rc` & XML templates, [`init.uclamp.tulip.rc`](patches/tulip-a17-v11-fixes/init.uclamp.tulip.rc), `surfaceflinger` core rules, `UFFD GC` / `MMAP_TRYLOCK`, `dexpreopt` (`speed`). |
| **[VoltageOS v11 vs Infinity X v4.3 Audit](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** | UI frame-jank (`1.0x` vs `0.5x`), 7-app RAM retention (`0` `lmkd` kills), 60s thermal trace (`58.8 °C`), camera suite, `IKCONFIG` comparison. |
| **[Kernels (`SanKernel 1.2.1` vs `SouthWest-NG-0.23.0`)](kernels/README.md)** | `2.2 GHz Perf-noroot` daily image, `AROMA` installer, `6,040`-line `.config` audit, and [Kernel Dev Improvements](kernels/KERNEL_IMPROVEMENTS_FOR_DEV.md). |
| **[ROM Porting & Tree Fixes (`v7` / `v8` / `v9`)](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md)** | [Porting Guide](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md), [Source Guide](docs/en/ROM_BUILDER_SOURCE_GUIDE.md), [`tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md), [`tulip-v9-reference/`](patches/tulip-v9-reference/README.md), [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip). |

---

<a id="topics"></a>
## 📁 Project Structure & GitHub Topics

```text
tulip-dynamic-partitions-fix/
├── assets/branding/          # Dark Cyber-Obsidian 60fps SVG banners, dividers & flowcharts
├── diagnostics/              # Runtime captures & partition layouts
├── docs/
│   ├── diagrams/             # Architecture visuals (60fps SVG + explanations)
│   ├── en/                   # 14 English guides (Beginners, Fastboot, Errors, Porting)
│   ├── ru/                   # 15 Russian guides (synced 1-to-1)
│   └── reference/            # Head-to-head developer audits & telemetry reports
├── drivers/                  # Signed Xiaomi + Google USB drivers & Admin installer
├── kernels/                  # SanKernel 1.2.1 images & SouthWest-NG-0.23.0 IKCONFIG docs
├── patches/                  # Reference trees (tulip-v7-baseline, tulip-v9-reference, tulip-a17-v11-fixes)
├── scripts/                  # Pure .NET / Python ROM patchers, tulip_diag.ps1 & A17 tuning
└── tests/                    # Automated PowerShell 5.1 & Python verification suites
```

**Indexed GitHub Topics:** `tulip`, `redmi-note-6-pro`, `xiaomi`, `android`, `custom-rom`, `dynamic-partitions`, `retrofit-dynamic-partitions`, `f2fs`, `twrp`, `orangefox`, `error-1`, `update-dynamic-partitions`, `bootloop-fix`, `snapdragon-636`, `fastboot`, `adb`, `recovery`, `android-15`, `android-16`, `android-17`.

---

<div align="center">

![Divider](assets/branding/cyber_60fps_divider.svg)

### 🌐 NexCore PC Ecosystem & Socials · Vektor010

> Follow new releases, optimization tools, configs, and updates:

[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC_%7C_%40nexcorepc-050814?style=for-the-badge&logo=telegram&logoColor=00F5FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-050814?style=for-the-badge&logo=youtube&logoColor=FF00E5)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-050814?style=for-the-badge&logo=steam&logoColor=BD00FF)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-050814?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br>

<sub>If this project helped you — drop a ⭐ Star on the repo and join our Telegram community!</sub>

</div>
