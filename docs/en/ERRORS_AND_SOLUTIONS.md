[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Errors & Solutions**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](ERRORS_AND_SOLUTIONS.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/ERRORS_AND_SOLUTIONS.md)

# 🚨 Errors & Solutions Catalog (`tulip` Error 1, F2FS Bootloop, Recovery & Fastboot)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Errors Covered** | **Error 1** (`cust` size), **Error 2** (`F2FS` bootloop), **Error 3** (`SHA-256` checksum), **Error 4** (`Signature`), **Error 5** (`Fastboot` / `.bat`), **Error 6** (`R12` splash / `R11` `/sdcard` / `Fox Addons`) |
| **Target Device** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Primary Fix Tools** | [`patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1), **OrangeFox `R11.1`**, [`drivers/install_drivers.cmd`](../../drivers/README.md) |

---

<a id="toc"></a>
## 📑 Table of Contents

- [What We Are Doing](#what)
- [Why You Need This (Plain English)](#why)
- [What You Will Need](#need)
- [Step-by-Step Setup (Errors 1–6)](#steps)
- [Commands Explained](#commands)
- [Expected Result](#result)
- [How to Verify](#verify)
- [Safe Rollback](#rollback)
- [Common Mistakes](#errors)

---

<a id="what"></a>
## 🎯 What We Are Doing

We match every real-world flashing, recovery, and USB failure observed on **Xiaomi Redmi Note 6 Pro (`tulip`)** to its exact root cause and verified fix — without dangerous GPT modifications or destructive wipes.

![Recovery Diagnostic Matrix for Tulip](../../assets/branding/cyber_60fps_recovery_en.svg)

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

Even one missed detail — like an old `ext4` partition crashing `fscrypt v2`, `whyred`'s `1 MiB` larger `cust` metadata (`872,415,232` vs `871,366,656` B), an AMD Ryzen USB `3.0` dropout, or an unofficial OrangeFox `R12` splash freeze — can stop installation. Matching the exact error message avoids harmful guesswork.

---

<a id="need"></a>
## 📋 What You Will Need

* The exact error line shown in **OrangeFox / TWRP** or **PowerShell**.
* A **black USB `2.0`** cable connection (critical on AMD Ryzen PCs) and this repository.

> [!CAUTION]
> * **NEVER** run `parted` or `gdisk` to resize GPT partitions on `tulip`.
> * **NEVER** wipe **`Cust` (`/dev/block/mmcblk0p63`)**, **`Persist`**, or **`Modem` (`EFS`)** to fix an error.
> * **NEVER** choose `clean all and lock` in MiFlash.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup (Errors 1–6)

### Error 1: `Block device cust size is too small` (`update_dynamic_partitions` ERROR: 1)
```text
[liblp] Block device cust size is too small (expected 872415232, got 871366656)
Updater process ended with ERROR: 1
```
* **Fix:** Patch the ZIP with [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) ([Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)) or edit bytes + `SHA-256` manually ([Manual Binary Patch](MANUAL_PATCH_GUIDE.md)).

### Error 2: Recovery Bootloop (Boots Logo 1–2 Min, Then Loops Back to Recovery)
* **Cause:** Android `vold` on kernel `4.19` requires **`F2FS` + `fscrypt v2`** on `/data`; legacy `ext4` fails mounting.
* **Fix:** In OrangeFox: **`Menu -> Manage Partitions`** -> **`Data`** -> `Change FS` -> **`F2FS`** -> Swipe. Repeat for **`Cache`** -> **`F2FS`**, then **`Wipe -> Format Data`** -> type `yes` -> **`Reboot System`**.

### Error 3: `Logical partition metadata has invalid checksum`
* **Cause:** `unsparse_super_empty.img` / `super_dummy.img` was hex-edited without recalculating `0PLA` (`LpMetadataHeader`) **SHA-256** checksums.
* **Fix:** Re-patch the untouched original `.zip` using `patch_tulip_dynamic_rom.ps1` or run Step 3 in [Manual Binary Patch](MANUAL_PATCH_GUIDE.md).

### Error 4: `Signature verification failed / error: 21`
* **Cause:** Custom ROMs use `test-keys` instead of official Google release keys.
* **Fix:** Tap **Install anyway** (`Yes`) or disable *Zip signature verification* inside OrangeFox settings.

### Error 5: `fastboot devices` Empty, `< waiting for any device >`, or Driver `.bat` `Access is denied`
* **Cause:** Driver script run without Admin rights, missing WinUSB driver, or AMD Ryzen USB `3.0` instability.
* **Fix:** Plug into a **black USB `2.0` port**, right-click [`drivers/install_drivers.cmd`](../../drivers/README.md) -> **Run as Administrator**, and hold **Volume Down + Power** for `10–15` seconds to force Fastboot.

### Error 6: OrangeFox `R12` Stuck on Logo / Encrypted `/sdcard` / `Fox Addons` `File doesn't exist!`
* **Cause:** Some unofficial `R12` images freeze on splash on `tulip`; `R11.1` cannot auto-decrypt Android `17` `fscrypt v2` `/data`; and `Fox Addons` fails unless installed from a full recovery ZIP (plus ships old Magisk `24.3`).
* **Fix:** Flash **`OrangeFox R11.1` (`fox_R11.1`)**, deliver ZIPs via **MicroSD / USB-OTG / `adb sideload`**, and install modern `Magisk*.zip` directly via **Install** (never via `Fox Addons`).

---

<a id="commands"></a>
## 💻 Commands Explained

*Fix Error 1 / Error 3 cleanly from original ROM ZIP on Windows:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*Send patched ZIP over USB when internal `/sdcard` is encrypted in OrangeFox `R11.1` (`Menu -> ADB Sideload` open):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

*Verify Windows detects the phone in Fastboot mode after installing drivers as Administrator:*

```powershell
fastboot devices
```

---

<a id="result"></a>
## 📸 Expected Result

Installation passes `update_dynamic_partitions` with `Status 0` / `Success`, `fastboot devices` returns your device ID cleanly, and Android `15–17` boots past the logo in `3–7` minutes.

---

<a id="verify"></a>
## ✅ How to Verify

Run automated log capture (`tulip_diag.ps1`) if an app/boot warning persists after flashing:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action CollectLogs
```

---

<a id="rollback"></a>
## ↩️ Safe Rollback

Hold **Volume Up + Power** to enter OrangeFox `R11.1`, restore your MicroSD backup, or install a confirmed working build (`VoltageOS 6.0` / `Infinity-X v4.3`) with `F2FS` + `Format Data`. For factory MIUI return, use MiFlash **`clean all`** ([Backup & Restore](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Common Mistakes

* Repeatedly wiping **`Cust`** hoping `Error 1` disappears (wiping does not alter GPT block count).
* Double-clicking driver `.bat` scripts normally instead of using **Run as Administrator**.
* Flashing ancient `Magisk v20.4` ZIPs on Android `15–17`.

---

⬅️ **Previous:** [Device Compatibility](DEVICE_COMPATIBILITY.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)
