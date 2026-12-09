<div align="center">

<img src="assets/branding/cyber_60fps_bouquet_banner_en.svg" alt="Bouquet Dynamic Partitions Fix — Redmi Note 6 Pro (tulip) and Redmi Note 5 Pro (whyred)" width="100%"/>

# Bouquet Dynamic Partitions Fix — Redmi Note 6 Pro (`tulip`) & Redmi Note 5 Pro (`whyred`)

**Unified `bouquet` (`SDM636`) Dynamic Partitions Fix, `Error 1` (`cust` size mismatch) patcher, and F2FS recovery bootloop toolkit for Android 15, 16 & 17 — hardware-tested on Xiaomi Redmi Note 6 Pro (`tulip`) with documented boundaries for Redmi Note 5 Pro (`whyred`).**

[![Release](https://img.shields.io/badge/Release-v2.5.0-10B981?style=flat-square&logo=github&logoColor=050814)](CHANGELOG.md)
[![Tulip](https://img.shields.io/badge/Tested-Redmi_Note_6_Pro_(tulip)-10B981?style=flat-square&logo=xiaomi&logoColor=050814)](#tulip-section)
[![Whyred](https://img.shields.io/badge/Untested_Scope-Redmi_Note_5_Pro_(whyred)-F59E0B?style=flat-square&logo=xiaomi&logoColor=050814)](#whyred-section)
[![Bouquet](https://img.shields.io/badge/Platform-Bouquet_SDM636_(A15--17)-8B5CF6?style=flat-square&logo=android&logoColor=050814)](#bouquet-section)

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)

<br/>

![Divider](assets/branding/cyber_60fps_divider.svg)

</div>

---

<a id="toc"></a>
## 📑 Table of Contents

- [1. What This Is & Why You Need It](#overview)
- [2. Xiaomi Redmi Note 6 Pro (`tulip`) — Tested Primary Target](#tulip-section)
- [3. Xiaomi Redmi Note 5 Pro (`whyred`) — Compatibility & Boundaries](#whyred-section)
- [4. Unified `bouquet` Architecture (`tulip` + `whyred` / `SDM636`)](#bouquet-section)
- [5. Quick Start (Beginner-Safe)](#quick-start)
- [6. Navigation & Task Selector](#guides)
- [7. Under the Hood (60fps Architecture & Patching)](#architecture)
- [8. Troubleshooting, Recovery & Rollback](#troubleshooting)
- [9. Kernels, Porting & Developer Benchmarks](#developers)
- [10. Project Structure & GitHub Topics](#topics)

---

<a id="overview"></a>
## 💡 What This Is & Why You Need It

Trying to flash a **Redmi Note 6 Pro (`tulip`) Custom ROM** (Android 15, 16, or 17) in **OrangeFox** or **TWRP Recovery** usually stops at two walls:

1. **`update_dynamic_partitions` `Error 1` (`Block device cust size is too small`):**  
   Unified **`bouquet`** ROMs for Snapdragon 636 expect **Redmi Note 5 Pro (`whyred`)** geometry (`832.0 MiB` = `872,415,232` bytes), whereas **`tulip`** has an **`830.8 MiB` (`871,366,656` bytes)** `cust` partition — `1 MiB` smaller! Android's `liblp` verifies exact block bounds via `ioctl(BLKGETSIZE64)` and aborts immediately with **Error 1**.
2. **Redmi Note 6 Pro F2FS Recovery Bootloop:**  
   Linux `4.19` Android 15–17 builds expect **`fscrypt v2`** storage encryption on **`F2FS`**. If `/data` stays on legacy `ext4`, `vold` fails mounting on boot and throws your phone back into Recovery.

### Device & Android Compatibility (Strict Evidence Tiers)

| Category | Evidence Tier | Exact Scope |
| :--- | :--- | :--- |
| **Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`)** | ✅ **Tested (Hardware-Verified)** | `SDM636`, Adreno `509`, `A-only`, `ARB 4`, `cust` = `871,366,656` B (`830.8 MiB`). Verified on physical `4/64 GB` hardware with **VoltageOS `6.0` (`v4/v7/v11`)** and **Project Infinity-X (`v4.2 / v4.3`)** |
| **Xiaomi Redmi Note 5 Pro (`whyred`)** | ⚪ **Untested on Hardware (Concept/Reference Only)** | `SDM636`, `A-only`, `ARB 4`, `cust` = `872,415,232` B (`832.0 MiB`). `whyred` does **not** suffer `tulip` `Error 1`; **do NOT run `tulip` shrinker scripts or `tulip`-only ZIP patches on `whyred`** |
| **Unified `bouquet` Dynamic ROMs (`Android 15–17`)** | 🟡 **Partially Tested (Pattern-Compatible)** | `Error 1` patcher updates any `whyred`/`bouquet` `unsparse_super_empty.img` carrying `872,415,232` B `cust`; full ROM runtime stability is **only hardware-verified on `tulip`** (`VoltageOS`, `Infinity-X`) |
| **Incompatible Models** | ❌ **Do NOT Use** | Redmi Note `7` (`lavender`), Redmi Note `7` Pro (`violet`), `ugglite`/`ugg`, MediaTek, or native-`super` phones |

---

<a id="tulip-section"></a>
## 📱 Xiaomi Redmi Note 6 Pro (`tulip`) — Tested Primary Target

This repository is engineered and hardware-verified for **Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`)**:
* **Why `tulip` hits `Error 1`:** Physical `cust` (`/dev/block/mmcblk0p63`) is **`871,366,656` bytes (`0x33F00000`, `830.8 MiB`)**, causing `update_dynamic_partitions` to fail on `whyred`/`bouquet` ZIPs built for `872,415,232` bytes.
* **Verified Tools for `tulip`:**
  * ✅ [`scripts/patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) / [`.py`](scripts/patch_tulip_dynamic_rom.py) (`Tested` offline: `17 run, 0 failed` in PowerShell suite + verified on hardware)
  * ✅ `Data` & `Cache` -> **F2FS** + `Format Data (yes)` workflow with **OrangeFox `R11.1`**
  * ✅ [`patches/tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md) (IR blaster `/dev/spidev7.1`, `init.uclamp.tulip.rc`) and [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip) (`v2.2.0`)
  * ✅ [`scripts/tulip_diag.ps1`](scripts/tulip_diag.ps1) (`$ExpectedProduct = "tulip"`), [`scripts/tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1), and [`scripts/optimize_android17.ps1`](scripts/optimize_android17.ps1)

---

<a id="whyred-section"></a>
## ⚠️ Xiaomi Redmi Note 5 Pro (`whyred`) — Compatibility & Boundaries

Many **Xiaomi Redmi Note 5 Pro (`whyred`)** owners find this repository while searching for `bouquet` Android `15–17` ROMs, **Retrofit Dynamic Partitions**, or the **F2FS recovery bootloop**. To prevent mistakes, **no physical `whyred` device was tested in this project** — here is the exact compatibility breakdown from code audit:

| Project Component | Status on `whyred` | Engineering Assessment (Code Audit) |
| :--- | :---: | :--- |
| **`patch_tulip_dynamic_rom.ps1` / `.py`** | ⛔ **Do NOT Use on `whyred`** | `whyred` already has `872,415,232` B (`832.0 MiB`) `cust` and does **not** get `tulip` `Error 1`. Running it unnecessarily shrinks `cust` metadata by `1 MiB` |
| **`tulip-post-rom-fix-patch.zip` (`v2.2.0`)** | ❌ **Do NOT Flash on `whyred`** | Its [`update-binary`](patch_src/META-INF/com/google/android/update-binary) explicitly deletes `whyred` product overlays (`*__voltage_whyred*`) meant only for `tulip` ports |
| **`clean_whyred_bloat.sh`** | ❌ **Do NOT Run on `whyred`** | Deletes `lib*_whyred_*.so` camera libraries (`tulip` porting cleanup script) |
| **`tulip_diag.ps1` & `kernels/` (`SanKernel` `tulip`)** | ❌ **Incompatible / `Untested`** | `tulip_diag.ps1` enforces `ExpectedProduct = "tulip"` in Fastboot; kernel images target `tulip` display/camera configs |
| **Windows USB Drivers (`drivers/install_drivers.cmd`)** | 🟡 **Partially Tested (Hardware-Equivalent)** | Signed Xiaomi + Google WinUSB `SDM636` drivers use the same Fastboot/ADB USB IDs (`Untested` on physical `whyred` in this repo) |
| **F2FS & `fscrypt v2` Bootloop Docs** | 🟡 **Conceptual Match (`Untested` on `whyred`)** | Both `whyred` and `tulip` share `SDM636` + Linux `4.19` `vold` behavior, **but `whyred` must flash a `whyred`-specific OrangeFox/TWRP `recovery.img`** |
| **`optimize_android17.ps1` / `restore_android17.ps1`** | ⚪ **Untested on `whyred`** | Uses generic `SDM636` `zram0`/`mmcblk0`/`schedutil` sysfs nodes, never executed on `whyred` hardware |

---

<a id="bouquet-section"></a>
## 🔗 Unified `bouquet` Architecture (`tulip` + `whyred` / `SDM636`)

Unified **`bouquet`** trees package Android `15–17` for both Snapdragon `636` siblings (`whyred` + `tulip`) inside one **Retrofit Dynamic Partitions** (`qti_dynamic_partitions` over `system` + `cust`) build:

* **Where both devices converge (`bouquet` shared layer):**
  * **SoC & Boot Scheme:** Qualcomm `SDM636`, Adreno `509`, `A-only` slots, Anti-Rollback `ARB 4`, `eMMC 5.1` (`mmcblk0`).
  * **Storage Encryption:** Kernel `4.19` + `F2FS` + `fscrypt v2` requirement on `/data` and `/cache` (preventing the `vold` recovery bootloop).
* **Where `tulip` and `whyred` diverge (the exact `1 MiB` bug):**
  * `bouquet` builds that default `unsparse_super_empty.img` / `super_dummy.img` to `whyred`'s `872,415,232`-byte `cust` flash cleanly on `whyred` (`0` Error 1) and **abort with `Error 1` on `tulip` (`871,366,656` bytes)** unless patched with this repository's patcher or fixed at build time (`tulip_cust` / `6,236,930,048`-byte dynamic threshold).
  * Shared `/vendor/etc/init/android.hardware.ir-service.lineage.xiaomi_sdm660.rc` trees that lock IR permissions to `ro.boot.bouquet_device=whyred` break IR on `tulip` — fixed cleanly for both in [`patches/tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md) (`Tested` on `tulip`, `Untested` on `whyred`).
  * **Android Version Scope:** Confirmed support covers **Android `15`, `16`, and `17`** within tested/pattern limits above; future versions (`Android 18+`) are unverified and not claimed as supported.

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
| Install ARM64 `A/B` GSI `.img` (OrangeFox / `fastbootd`) | [GSI Installation Guide](docs/en/GSI_INSTALLATION.md) | [Установка GSI](docs/ru/GSI_INSTALLATION.md) |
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
bouquet-dynamic-partitions-fix/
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

**Indexed GitHub Topics:** `bouquet`, `tulip`, `whyred`, `redmi-note-6-pro`, `redmi-note-5-pro`, `xiaomi`, `sdm636`, `dynamic-partitions`, `dynamic-partitions-fix`, `retrofit-dynamic-partitions`, `android-rom`, `orangefox`, `twrp`, `f2fs`, `error-1`, `update-dynamic-partitions`, `bootloop-fix`, `android-15`, `android-16`, `android-17`.

---

<div align="center">

![Divider](assets/branding/cyber_60fps_divider.svg)

### 🌐 NexCore PC Ecosystem & Socials · Vektor010

> Follow new releases, optimization tools, configs, and updates:

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-050814?style=for-the-badge&logo=telegram&logoColor=00F5FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-050814?style=for-the-badge&logo=youtube&logoColor=FF00E5)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-050814?style=for-the-badge&logo=steam&logoColor=BD00FF)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-050814?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br>

<sub>If this project helped you — drop a ⭐ Star on the repo and join our Telegram community!</sub>

</div>
