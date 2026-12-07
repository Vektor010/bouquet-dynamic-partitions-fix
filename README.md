# Redmi Note 6 Pro (`tulip`) Dynamic Partitions Fix, Error 1 Patcher & Android 15–17 Flashing Toolkit

<div align="center">
  <img src="assets/branding/cyber_60fps_tulip_banner.svg" alt="Redmi Note 6 Pro Tulip Dynamic Partitions Fix and Android 15-17 ROM Guide" width="100%"/>
  <br/><br/>

  [![Release](https://img.shields.io/badge/Release-v2.3.0-10B981?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest)
  [![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)
  [![Device](https://img.shields.io/badge/Device-Redmi%20Note%206%20Pro%20(tulip)-blue.svg)](#-supported-device--android-compatibility)
  [![SoC](https://img.shields.io/badge/SoC-Snapdragon%20636%20(SDM636)-orange.svg)](#-supported-device--android-compatibility)
  [![Android](https://img.shields.io/badge/Android-15%20%7C%2016%20%7C%2017-green.svg)](#-supported-device--android-compatibility)
  [![License](https://img.shields.io/badge/License-MIT-brightgreen.svg)](LICENSE)
</div>

**🇺🇸 English** | [🇷🇺 Русская версия](README_RU.md) | [🇬🇧 Complete EN Guides](docs/en/README.md) | [🇷🇺 Полные RU гайды](docs/ru/README.md)

Open-source **Redmi Note 6 Pro Dynamic Partitions Fix**, **Tulip Error 1 Fix**, and complete beginner-to-developer guide for installing **Android 15, Android 16, and Android 17 Custom ROMs** on the **Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636)** using **OrangeFox** or **TWRP Recovery**.

---

## 📑 Table of Contents

- [Simple Explanation of the Problem](#-simple-explanation-of-the-problem)
- [Supported Device & Android Compatibility](#-supported-device--android-compatibility)
- [What This Project Fixes (and What It Does Not Do)](#-what-this-project-fixes-and-what-it-does-not-do)
- [Quick Start for Beginners](#-quick-start-for-beginners)
- [Choose the Right Guide](#-choose-the-right-guide)
- [Installation Guide (Step-by-Step)](#-installation-guide-automated-patcher--manual-binary-patch)
  - [Automated Patcher (No Python Needed on Windows)](#option-a-automated-patcher-recommended-zero-dependencies-on-windows)
  - [Manual Binary Patch (Hex Editor + SHA-256)](#option-b-manual-binary-patch-hex-editor--python-sha-256)
- [Essential Fastboot Commands](#-essential-fastboot-commands)
- [Recovery Installation & F2FS Bootloop Fix](#-recovery-installation--f2fs-bootloop-fix)
- [Troubleshooting & Common Errors](#-troubleshooting--faq)
- [Frequently Asked Questions (FAQ)](docs/en/FAQ.md)
- [Backup & Disaster Recovery](#-backup--disaster-recovery)
- [Porting, Kernels & Developer Benchmarks](#-porting-kernels--developer-benchmarks)
- [Project Structure](#-project-structure)
- [Credits & Contributions](#-credits--contributions)

---

## 💡 Simple Explanation of the Problem

If you are trying to flash a **Redmi Note 6 Pro (`tulip`) Custom ROM** (Android 15, 16, or 17) in **TWRP** or **OrangeFox Recovery**, you will usually hit one of two walls:

1. **Installation aborts with `update_dynamic_partitions` Error 1 (`Block device cust size is too small`):**  
   Developers often build one unified **`bouquet`** ROM ZIP for both **Redmi Note 5 Pro (`whyred`)** and **Redmi Note 6 Pro (`tulip`)**. Both phones use **Snapdragon 636 (`SDM636`)**, **but `whyred` has an `832 MiB` (`872,415,232` bytes) `cust` partition while `tulip` has `830.8 MiB` (`871,366,656` bytes)**—`1 MiB` smaller! Android's `liblp` checks this physical size before flashing, sees `tulip` is `1,048,576` bytes short, and aborts with **Error 1**.
2. **ROM flashes cleanly, then reboots back into Recovery (Redmi Note 6 Pro F2FS Bootloop):**  
   Modern **Linux 4.19** Android 15–17 ROMs use **`fscrypt v2`** storage encryption on `/data`. If your `/data` partition is still formatted as legacy `ext4` (common when coming from MIUI or older Android 10–13 ROMs), Android's `vold` service crashes on boot and sends the phone straight back into Recovery. Switching `/data` and `/cache` to **F2FS** and formatting `Data` solves it immediately.

```mermaid
flowchart LR
    A["Flash ROM ZIP in OrangeFox/TWRP"] --> B{"Error 1: cust size too small?"}
    B -- "Yes (872,415,232 > 871,366,656)" --> C["Patch ZIP on PC (Automated or Manual Hex + SHA-256)"]
    C --> D["Flash *-tulip-fixed.zip"]
    B -- "No (Status 0 / Success)" --> D
    D --> E["Convert Data & Cache to F2FS + Format Data ('yes')"]
    E --> F["Reboot System (First Boot 2-5 min)"]
```

---

## 📱 Supported Device & Android Compatibility

| Category | Verified Details | Notes |
| :--- | :--- | :--- |
| **Supported Device** | **Xiaomi Redmi Note 6 Pro** (`tulip`, `twolip`) | Qualcomm **Snapdragon 636 (`SDM636`)**, Adreno 509, `3/4/6 GB` RAM, `32/64 GB` eMMC 5.1, `A-only` non-A/B slots, `ARB 4` |
| **Hardware-Verified Android 17 ROMs** | **VoltageOS 6.0** (`v4`, `v7`, `v11`) • **Project Infinity-X** (`v4.2`, `v4.3` Dec 7 Vanilla) | Tested directly on physical `tulip` (`4 GB` / `64 GB`, Linux `4.19 CIP` `SanKernel 1.2.1` & `SouthWest-NG 0.23.0`) |
| **Pattern-Compatible Android 15–17 ROMs** | Other `bouquet` / `whyred` **Retrofit Dynamic Partitions** ROMs (`Android 15`, `Android 16`, `Android 17`) | Patcher applies cleanly whenever `unsparse_super_empty.img` / `super_dummy.img` carries `whyred`'s `872,415,232`-byte `cust` descriptor (`not all ROMs hardware-benchmarked here`) |
| **Incompatible Devices** | Redmi Note 7 (`lavender`), Redmi Note 7 Pro (`violet`), Redmi Note 5A (`ugglite`/`ugg`), MediaTek phones | Do **not** use these files or patches on native `super` or MediaTek devices |

---

## 🎯 What This Project Fixes (and What It Does Not Do)

### ✅ What this project fixes:
1. **`update_dynamic_partitions` Error 1 (`Xiaomi Cust Partition Fix`):** Offline patches `unsparse_super_empty.img` and `super_dummy.img` inside unified `bouquet` ROM ZIPs (`872,415,232` -> `871,366,656` bytes) and recalculates Google `liblp` **SHA-256** header/table checksums.
2. **Redmi Note 6 Pro F2FS Bootloop:** Clear step-by-step **F2FS** conversion + `Format Data` instructions (plus console commands when recovery lacks a GUI toggle).
3. **Windows Fastboot & Driver Issues:** Signed Xiaomi + Google WinUSB drivers with fixed Administrator elevation (`fltmc`) and **AMD Ryzen USB 3.0** connection fixes.
4. **4 GB RAM Lag & A17 Fixes:** Optional reversible post-boot tuning (`2.5 GB` ZRAM, no blur on Adreno 509, `schedutil`/`mq-deadline`) plus live-verified **IR blaster (`/dev/spidev7.1`)** and **`init.uclamp.rc`** reference patches for ROM builders.

### ❌ What this project does NOT do:
* Does **not** unlock the Xiaomi bootloader (your bootloader must already be unlocked).
* Does **not** modify physical GPT partition boundaries on eMMC (`parted`/`gdisk` edits are dangerous and unnecessary).
* Does **not** touch bootloader partitions (`xbl`, `tz`, `rpm`, `aboot`) or bypass FRP/carrier/Mi Account locks.

> [!CAUTION]
> **MANDATORY DATA LOSS & PARTITION SAFETY WARNING:**  
> 1. Switching to **Retrofit Dynamic Partitions** and **F2FS** requires **Format Data** (`yes`), which **erases all photos, apps, messages, and internal storage**. Back up everything to a PC or MicroSD card first!  
> 2. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem` (`EFS`)** in Recovery. Wiping `Cust` does **not** resize it for Error 1, and wiping `EFS`/`Persist` breaks IMEI, cellular signal, Wi-Fi, and sensors.

---

## ⚡ Quick Start for Beginners

First time flashing a **Redmi Note 6 Pro Tulip Custom ROM**? Follow this 6-step summary (full beginner explanations in [Getting Started](docs/en/GETTING_STARTED.md)):

1. **Back up personal files** to your PC and make a recovery backup of **`EFS`**, **`Persist`**, **`Modem`**, and **`Boot`** onto a MicroSD card or USB-OTG ([Backup Guide](docs/en/BACKUP_AND_RESTORE.md)).
2. **Install Windows USB drivers** (run [`drivers\install_drivers.cmd`](drivers/README.md) as Administrator) and flash a dynamic-capable recovery (`OrangeFox R11.1+` recommended — see [Recovery Guide](docs/en/RECOVERY_INSTALLATION.md)).
3. **Test or patch the ROM ZIP on PC:** If flashing the ROM gives `Error 1: Block device cust size is too small`, drag the ROM `.zip` onto [`scripts\patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) to create `*-tulip-fixed.zip` ([Automated Patcher Guide](docs/en/AUTOMATIC_PATCH_GUIDE.md)). *(Note: if the ROM was already compiled with Tulip-sized metadata, skip patching and flash directly.)*
4. **Flash the ROM** in OrangeFox (`Files` or `Menu ➔ ADB Sideload ➔ adb sideload ...`). Wait for `Status 0` / `Success`.
5. **Prevent the F2FS bootloop (DO NOT REBOOT YET):** Go to `Menu ➔ Manage Partitions` ➔ switch **Data** to **F2FS** and **Cache** to **F2FS** ➔ go to `Wipe ➔ Format Data` ➔ type `yes`.
6. **Reboot System** and wait `2–5` minutes for the first Android 15–17 boot.

---

## 🧭 Choose the Right Guide

| Your Situation | Open This Guide | Target Level |
| :--- | :--- | :--- |
| **"I'm new to ADB, Fastboot, and Custom ROMs"** | 🇬🇧 [Getting Started](docs/en/GETTING_STARTED.md) • 🇷🇺 [Быстрый старт](docs/ru/GETTING_STARTED.md) | Beginners |
| **"OrangeFox/TWRP gives Error 1: cust size is too small"** | 🇬🇧 [Automated Patcher](docs/en/AUTOMATIC_PATCH_GUIDE.md) • 🇷🇺 [Автопатчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md) | Everyone |
| **"I want to hex-edit the bytes myself without scripts"** | 🇬🇧 [Manual Binary Patch](docs/en/MANUAL_PATCH_GUIDE.md) • 🇷🇺 [Ручной патч](docs/ru/MANUAL_PATCH_GUIDE.md) | Advanced |
| **"My phone loops back to Recovery after flashing"** | 🇬🇧 [Errors & Solutions](docs/en/ERRORS_AND_SOLUTIONS.md) • 🇷🇺 [Каталог ошибок](docs/ru/ERRORS_AND_SOLUTIONS.md) | Everyone |
| **"How do I install OrangeFox / TWRP or fix Fastboot?"** | 🇬🇧 [Recovery Install](docs/en/RECOVERY_INSTALLATION.md) • 🇬🇧 [Fastboot Reference](docs/en/FASTBOOT_CHEAT_SHEET.md) | Everyone |
| **"Why does Error 1 happen? Tulip vs Whyred explained"** | 🇬🇧 [Partitions Explained](docs/en/PARTITIONS_EXPLAINED.md) • 🇬🇧 [Compatibility](docs/en/DEVICE_COMPATIBILITY.md) | Everyone |
| **"I am porting a `whyred` ROM or building from source"** | 🇬🇧 [Porting Guide](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md) • 🇬🇧 [Source Guide](docs/en/ROM_BUILDER_SOURCE_GUIDE.md) | Porters & Devs |

---

## 🛠️ Installation Guide, Automated Patcher & Manual Binary Patch

### Option A: Automated Patcher (Recommended, Zero Dependencies on Windows)

[`scripts/patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) works natively on Windows 10/11 via **PowerShell 5.1+ and built-in .NET**—no Python or 7-Zip installation required (and if Python 3.8+ / 7-Zip are installed, [`scripts/patch_tulip_dynamic_rom.py`](scripts/patch_tulip_dynamic_rom.py) works on Linux/macOS/Windows too).

```powershell
# Creates <rom-name>-tulip-fixed.zip without modifying your original ZIP
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\rom-bouquet.zip"
```

What it safely does inside `unsparse_super_empty.img` and `super_dummy.img`:
* Searches for Whyred's 8-byte little-endian `cust` size (`872,415,232` = `0x34000000`) and replaces it with Tulip's exact physical `cust` size (`871,366,656` = `0x33F00000`).
* Recalculates Google `liblp` `LpMetadataHeader` partition-table and header **SHA-256** checksums so recovery does not reject the image.
* Verifies archive integrity (`CRC32`).

### Option B: Manual Binary Patch (Hex Editor + Python SHA-256)

Full details in [Manual Binary Patch Guide](docs/en/MANUAL_PATCH_GUIDE.md):
1. Extract `unsparse_super_empty.img` and `super_dummy.img` from the ROM ZIP.
2. In **HxD** / **ImHex**, replace little-endian hex bytes `00 00 00 34 00 00 00 00` (`872,415,232`) with `00 00 F0 33 00 00 00 00` (`871,366,656`).
3. Run the dependency-free `hashlib` SHA-256 recalculation snippet in the guide so `LpMetadataHeader` (`0PLA`) hashes match, then put the files back into the ZIP (`Store` / `Fast`).

---

## ⚡ Essential Fastboot Commands

`tulip` is an **A-only** device (no `_a`/`_b` slots) with **Anti-Rollback Version 4 (`ARB 4`)**. Always use a **USB 2.0** port (especially on AMD Ryzen PCs):

```powershell
fastboot devices               # Verifies PC-to-phone Fastboot USB connection
fastboot getvar product        # Must print: tulip (or twolip)
fastboot oem device-info       # Must print: Device unlocked: true
fastboot getvar anti           # Must print: anti: 4 (NEVER flash older ARB 3 MIUI images!)
fastboot flash recovery recovery.img   # Writes OrangeFox/TWRP to the recovery partition
fastboot boot recovery.img     # Boots straight into custom recovery so stock MIUI won't overwrite it
```

Full reference with EDL, wipe safety, and AMD USB 3.0 fixes: [Fastboot Cheat Sheet (EN)](docs/en/FASTBOOT_CHEAT_SHEET.md) • [Справочник Fastboot (RU)](docs/ru/FASTBOOT_CHEAT_SHEET.md).

---

## 📲 Recovery Installation & F2FS Bootloop Fix

1. Flash `recovery.img` using the Fastboot commands above (or update to a recent **OrangeFox R11.1+** dynamic recovery).
2. In OrangeFox, flash your ROM ZIP via **MicroSD / USB-OTG** or **`Menu ➔ ADB Sideload`** (`adb sideload "path\to\ROM-tulip-fixed.zip"`). *(Note: OrangeFox R11.1 cannot auto-decrypt Android 17 `fscrypt v2` `/data`, so random folder names in `/sdcard` before formatting are normal—use `ADB Sideload` or MicroSD.)*
3. **Fix F2FS Bootloop before rebooting:**
   * `Menu ➔ Manage Partitions` ➔ **Data** ➔ `Change FS` ➔ **F2FS** ➔ Swipe.
   * `Menu ➔ Manage Partitions` ➔ **Cache** ➔ `Change FS` ➔ **F2FS** ➔ Swipe.
   * `Wipe ➔ Format Data` ➔ type `yes` ➔ `Reboot System`.

---

## 🚨 Troubleshooting & FAQ

| Symptom / Question | Cause | Verified Fix |
| :--- | :--- | :--- |
| `Block device cust size is too small (expected 872415232, got 871366656)` (`ERROR: 1`) | Unified `bouquet` ROM assumes Whyred's 832 MiB `cust` instead of Tulip's 830.8 MiB `cust` | Patch the ROM ZIP with [`scripts\patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) |
| Phone boots logo for 1–2 min then reboots to OrangeFox/TWRP | `/data` is still `ext4`; kernel 4.19 `vold` fails `fscrypt v2` mount | Convert **Data** & **Cache** to **F2FS** + **Format Data** (`yes`) |
| `Logical partition metadata has invalid checksum` | `unsparse_super_empty.img` hex-edited without updating `LpMetadataHeader` SHA-256 | Re-patch untouched original ZIP using the automated patcher |
| `fastboot devices` shows nothing / `< waiting for any device >` / `.bat` `Access is denied` | Missing driver, AMD Ryzen USB 3.0 dropout, or script launched without Admin rights | Run [`drivers\install_drivers.cmd`](drivers/README.md) **as Administrator** and use a **black USB 2.0 port** |
| OrangeFox R12 freezes on logo or `Fox Addons` fails with `File doesn't exist` | Some unofficial R12 `.img` builds hang on splash; `Fox Addons` requires full recovery ZIP | Flash working **OrangeFox R11.1+ dynamic**, and flash `Magisk*.zip` directly via **Install** |
| Does `tulip` have NFC? Can the patcher brick my phone? | **No hardware NFC** (`tulip` lacks NFC chip). Patcher runs offline inside the `.zip` only | See full answers in [FAQ (EN)](docs/en/FAQ.md) & [Errors Catalog (EN)](docs/en/ERRORS_AND_SOLUTIONS.md) |

---

## 💾 Backup & Disaster Recovery

* **Before any flash:** In Recovery (`Menu ➔ Backup`), back up **`EFS` (`modemst1`, `modemst2`, `fsg`)**, **`Persist`**, **`Modem`**, and **`Boot`** to MicroSD/PC. Never wipe `Cust`, `Persist`, or `Modem`.
* **Boot image backup/rollback on PC:** Use [`scripts/tulip_diag.ps1`](scripts/tulip_diag.ps1) (`CollectLogs` / `FlashBoot` / `Rollback`).
* **Reverting `optimize_android17.ps1`:** Run `powershell -ExecutionPolicy Bypass -File .\scripts\restore_android17.ps1`.
* **Returning to Stock MIUI (MiFlash):** Always select **`clean all`** (`flash_all.bat`). **NEVER choose `clean all and lock`!** Read [Backup & Recovery Guide](docs/en/BACKUP_AND_RESTORE.md).

---

## 🔧 Porting, Kernels & Developer Benchmarks

| Resource | What It Provides |
| :--- | :--- |
| **[Android 17 Verified Fix Pack (`v11` / InfX `v4.3`)](patches/tulip-a17-v11-fixes/README.md)** | Live-verified **IR blaster (`/dev/spidev7.1`)** `.rc` & XML templates, `init.uclamp.tulip.rc` (`surfaceflinger` out of `0-3`), `UFFD GC` / `MMAP_TRYLOCK` rule, `supports_background_blur=0`, `gps.conf` NTP fix, `dexpreopt` (`speed`). |
| **[`v7` / `v8` Porting & Source Guides](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md)** | [Manual Porting Guide](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md), [ROM Builder Source Guide](docs/en/ROM_BUILDER_SOURCE_GUIDE.md), [`tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md), [`tulip-v9-reference/`](patches/tulip-v9-reference/README.md), [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip). |
| **[Kernels & Verified Benchmarks](kernels/README.md)** | **`SanKernel 1.2.1`** (`2.2 GHz Perf-noroot` & `AROMA ZIP`), **`SouthWest-NG-0.23.0`** `6,040`-line `IKCONFIG` audit, and **[VoltageOS v11 vs Infinity X v4.3 Report](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)**. |
| **[Hardware Diagnostics & Regression Suite](scripts/tulip_regression_suite.ps1)** | [`tulip_diag.ps1`](scripts/tulip_diag.ps1), [`tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1), [`scripts/bench/Run-TulipBenchmark.ps1`](scripts/bench/Run-TulipBenchmark.ps1), and raw telemetry in [`diagnostics/`](diagnostics/). |

---

## 📁 Project Structure

```text
tulip-dynamic-partitions-fix/
├── docs/
│   ├── en/                      # Complete English beginner & developer guides
│   ├── ru/                      # Complete Russian documentation (synced with EN)
│   ├── diagrams/                # Partition & architecture Mermaid diagrams
│   └── reference/               # Hardware audits (voltageos-v4/ & a17-voltage-v11-vs-infinity-43/)
├── patches/
│   ├── tulip-v7-baseline/       # Ready powerhint_636, thermal-engine, schedutil+eMMC, props
│   ├── tulip-v9-reference/      # Portable Layer 1-4 reference checklist
│   └── tulip-a17-v11-fixes/     # Live-verified /dev/spidev7.1 IR HAL & init.uclamp.tulip.rc
├── kernels/                     # SanKernel 1.2.1 boot/AROMA + SouthWest-NG 0.23.0 IKCONFIG audit
├── patch_src/                   # Universal recovery patch source (v2.2.0)
├── tulip-post-rom-fix-patch.zip # Ready recovery fix ZIP
├── drivers/                     # Signed Xiaomi & Google USB drivers + install_drivers.cmd
├── scripts/                     # ROM patchers (.ps1/.py), A17 optimizer/restore, tulip_diag, bench suite
├── diagnostics/                 # Hardware dumps from physical Redmi Note 6 Pro (tulip)
├── tests/                       # Automated PowerShell & Python verification tests
└── README.md / README_RU.md     # English & Russian project landing pages
```

---

## 🤝 Credits & Contributions

* **Maintainer:** [@Vektor010](https://github.com/Vektor010) ([Telegram: NexCore PC](https://t.me/nexcorepc))
* **Kernel & ROM Community Credits:** `INFIYOP` / `@user_why_red` (`San-Kernel`), `SouthWest-NG` contributors, `LineageOS` SDM660 maintainers, `OrangeFox` & `TWRP` teams, `osm0sis` (`AnyKernel3`), `amarullz` (`AROMA`), and `tulip` community testers.
* **Contributing:** See [CONTRIBUTING.md](CONTRIBUTING.md) and [SECURITY.md](SECURITY.md). Pull requests with hardware-verified `tulip` fixes, reproducible logs, and synchronized EN/RU docs are welcome.
