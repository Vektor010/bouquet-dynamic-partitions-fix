[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Getting Started**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](GETTING_STARTED.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/GETTING_STARTED.md)

# 🚀 Getting Started Guide — Xiaomi Redmi Note 6 Pro (`tulip`)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Hardware** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Confirmed Android** | Android `15`, `16`, `17` (hardware-verified: VoltageOS `6.0`, Infinity-X `v4.2` / `v4.3`) |
| **Recovery** | OrangeFox `R11.1` (`fox_R11.1`) recommended (note: R12 may freeze on splash) |
| **PC Requirements** | Windows `10/11` (pure `.NET` — zero Python) or Linux/macOS (`Python 3.8+`) |
| **Official Repo** | [Vektor010/bouquet-dynamic-partitions-fix](../../README.md) |

---

<a id="toc"></a>
## 📑 Table of Contents

- [What We Are Doing](#what)
- [Why You Need This (Plain English)](#why)
- [What You Will Need](#need)
- [Step-by-Step Setup](#steps)
- [Commands Explained](#commands)
- [Expected Result](#result)
- [How to Verify](#verify)
- [Safe Rollback](#rollback)
- [Common Mistakes](#errors)

---

<a id="what"></a>
## 🎯 What We Are Doing

We are taking a stock or previously flashed **Xiaomi Redmi Note 6 Pro (`tulip`)** through the complete, safe pipeline to install an **Android 15, 16, or 17 Custom ROM** using **Retrofit Dynamic Partitions** without hitting `Error 1` or an endless `F2FS` Recovery bootloop.

![Tulip Error 1 and F2FS Bootloop Pipeline](../../assets/branding/cyber_60fps_flow_en.svg)

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

If terms like **ADB**, **Fastboot**, **Recovery**, **GPT**, **Retrofit Dynamic Partitions**, and **F2FS** are new to you, here is what each term means:

* **ADB (Android Debug Bridge):** A USB command tool on your PC that sends files (`adb sideload`) or reads logs while Android or Recovery is running.
* **Fastboot:** A low-level bootloader mode (`Volume Down + Power`) used to flash `recovery.img` from your PC before Android boots.
* **Custom Recovery (`OrangeFox` / `TWRP`):** A service mini-OS (`Volume Up + Power`) that creates backups, changes filesystems, and installs Custom ROM `.zip` archives.
* **GPT Partition Table:** Your flash chip's permanent room map (`boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`).
* **Retrofit Dynamic Partitions:** Modern Android uses a `super` partition that 2018 phones lack. Developers virtually link physical `system` + `cust` into **`qti_dynamic_partitions`** so newer ROMs fit.
* **F2FS:** A flash-optimized filesystem required on `/data` and `/cache` by Linux `4.19` Android `15–17` builds (`fscrypt v2` encryption).

**Why unified ROMs fail on `tulip`:** Many Snapdragon 636 ROMs carry `whyred`'s `cust` size (`872,415,232` bytes = `832.0 MiB`), while `tulip`'s hardware `cust` is **`871,366,656` bytes (`830.8 MiB`)** — `1 MiB` smaller! Recovery aborts with **`Error 1: Block device cust size is too small`**, and unformatted `ext4` `/data` triggers an **`F2FS` recovery bootloop**.

---

<a id="need"></a>
## 📋 What You Will Need

* Redmi Note 6 Pro (`tulip`) with an **unlocked bootloader** (`unlocked` shown at boot) and **60%+ battery**.
* Windows `10/11` PC (or Linux/macOS) + reliable Micro-USB cable (use a black **USB 2.0** port on AMD Ryzen PCs).
* Signed Windows drivers ([`drivers/install_drivers.cmd`](../../drivers/README.md)) and Google Platform Tools (`adb` + `fastboot`).
* **OrangeFox `R11.1` (`fox_R11.1`)** for `tulip` ([Recovery Guide](RECOVERY_INSTALLATION.md)).
* A **MicroSD card** or **USB-OTG** drive (OrangeFox `R11.1` cannot auto-decrypt Android `17` `FBE` `/data`).

> [!CAUTION]
> **MANDATORY DATA LOSS & SAFETY WARNING:**
> 1. Switching `/data` to **F2FS** and running **`Format Data` (`yes`)** **erases everything** in internal storage (photos, chats, apps). Move files to a PC first.
> 2. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem` (`EFS`)**!
> 3. Always back up `EFS`, `Persist`, `Modem`, and `Boot` onto MicroSD/USB-OTG before flashing ([Backup Guide](BACKUP_AND_RESTORE.md)).

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. **Back up personal data & critical partitions:** Boot into OrangeFox (`Volume Up + Power`) -> **Backup** -> check **`EFS`**, **`Persist`**, **`Modem`**, **`Boot`** -> target **MicroSD / USB-OTG** -> Swipe.
2. **Prepare Windows PC drivers:** Right-click `drivers\install_drivers.cmd` -> **Run as Administrator**.
3. **Install OrangeFox `R11.1`:** Follow [Recovery Installation Guide](RECOVERY_INSTALLATION.md) if you are still on stock Recovery or an old TWRP build (note: use `R11.1` if `R12` freezes on splash).
4. **Patch the ROM ZIP on PC:** Generate a safe `*-tulip-fixed.zip` copy using [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md).
5. **Flash the patched ROM:** In OrangeFox, install `*-tulip-fixed.zip` from **MicroSD/USB-OTG** or via **`Menu -> ADB Sideload`**.
6. **Convert to F2FS (DO NOT REBOOT YET):** `Menu -> Manage Partitions` -> **`Data`** -> `Change FS` -> **`F2FS`** -> Swipe. Repeat for **`Cache`** -> **`F2FS`**.
7. **Format Data & Reboot:** Go to `Wipe -> Format Data` -> type `yes` -> Confirm -> tap **`Reboot System`**.

---

<a id="commands"></a>
## 💻 Commands Explained

*Check Windows USB / Platform Tools installation (installs Google `adb` & `fastboot` on Windows 10/11):*

```powershell
winget install Google.PlatformTools
```

*Patch your ROM ZIP on Windows PowerShell (uses built-in `.NET`, zero Python or 7-Zip needed, leaves original ZIP untouched):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*Patch your ROM ZIP on Linux/macOS (`Python 3.8+`):*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/YourROM.zip"
```

*Stream patched ROM directly to OrangeFox (`Menu -> ADB Sideload` active on phone):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

---

<a id="result"></a>
## 📸 Expected Result

* Recovery installs the ROM with **`Success` / exit status `0`** and **zero `Error 1`** messages.
* After F2FS conversion and `Format Data (yes)`, Android `15–17` finishes first boot in **3–7 minutes** directly to the setup wizard with working LTE, Wi-Fi, fingerprint, and camera.

---

<a id="verify"></a>
## ✅ How to Verify

After booting Android (with USB Debugging enabled) or inside Recovery ADB shell, inspect your real partition state safely:

```powershell
adb shell getprop ro.product.device
```

```powershell
adb shell getprop ro.build.version.release
```

```powershell
adb shell mount | findstr /I "userdata f2fs"
```

Expected: device reports `tulip`, runtime Android version (`15`/`16`/`17`), and `/data` (`userdata`) mounted cleanly as `f2fs`.

---

<a id="rollback"></a>
## ↩️ Safe Rollback

* **Stuck on bootloop or wrong ROM:** Hold **Volume Up + Power** to re-enter OrangeFox, flash a confirmed build (`VoltageOS 6.0` or `Project Infinity-X v4.3`), set `Data` + `Cache` -> **F2FS**, and run `Format Data (yes)`.
* **Collect boot diagnostics / restore `boot.img` from PC:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action CollectLogs
```

* **Return to stock MIUI:** Flash official `.tgz` Fastboot MIUI via MiFlash using strictly **`clean all`** (`flash_all.bat` ONLY — never `clean all and lock`). See [Backup & Restore Guide](BACKUP_AND_RESTORE.md).

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Tapping `Reboot System` before switching `Data`/`Cache` to F2FS:** Causes immediate loop back into OrangeFox. Always set **F2FS** + **`Format Data` (`yes`)** first.
* **Wiping `Cust` in Recovery:** Clearing `Cust` does **not** resize its `871,366,656`-byte GPT boundary and risks corrupting `qti_dynamic_partitions`.
* **Storing ROM ZIPs on internal `/sdcard` with OrangeFox `R11.1` on Android 17:** Encrypted folder names are expected — keep files on **MicroSD/OTG** or use **`adb sideload`**.
* **Flashing on AMD Ryzen USB 3.0 ports:** Switch to a black **USB 2.0** port if Fastboot disconnects or freezes.

---

[🏠 Home](../../README.md) | ➡️ **Next:** [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)
