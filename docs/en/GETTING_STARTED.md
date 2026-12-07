# Beginner's Complete Getting Started Guide — Xiaomi Redmi Note 6 Pro (`tulip`)

[Русская версия](../ru/GETTING_STARTED.md) | [Docs Index](README.md) | [Main README](../../README.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, Snapdragon 636, 3/4/6 GB RAM, `A-only` non-A/B, `ARB 4`)
**Supported ROMs:** Android 15, Android 16, and Android 17 Custom ROMs using Retrofit Dynamic Partitions (commonly ported from Redmi Note 5 Pro `whyred`)

---

## Table of Contents

1. [What is this?](#1-what-is-this)
2. [Why do you need it?](#2-why-do-you-need-it)
3. [Requirements](#3-requirements)
4. [Before you start](#4-before-you-start)
5. [Step-by-step instructions](#5-step-by-step-instructions)
6. [Expected result](#6-expected-result)
7. [Common mistakes](#7-common-mistakes)
8. [Troubleshooting](#8-troubleshooting)
9. [Recovery / rollback](#9-recovery--rollback)

---

## 1. What is this?

This is a **complete beginner roadmap** for installing an Android 15, 16, or 17 Custom ROM on **Xiaomi Redmi Note 6 Pro (`tulip`)** without hitting `Error 1` or getting stuck in an endless boot loop.

If terms like **ADB**, **Fastboot**, **Recovery**, **GPT**, **Retrofit Dynamic Partitions**, or **F2FS** sound unfamiliar, here is what each one means in plain English:

| Term | Plain-English Meaning |
| :--- | :--- |
| **Custom ROM** | A community-built Android system (such as VoltageOS or Project Infinity-X) that replaces factory MIUI with newer Android versions (`15`, `16`, or `17`). |
| **ADB (Android Debug Bridge)** | A USB tool on your PC that sends files (`adb sideload`) and diagnostics to your phone while Android or Recovery is running. |
| **Fastboot** | A low-level emergency & flashing mode (`Volume Down + Power`) used to flash Recovery (`OrangeFox` / `TWRP`) from a PC before Android even starts. |
| **Recovery (`OrangeFox` / `TWRP`)** | A mini operating system on the phone (`Volume Up + Power`) that lets you wipe data, back up radio/IMEI partitions, and install `.zip` Custom ROMs. |
| **GPT Partition Table** | The permanent map inside your phone's flash chip (`eMMC`) that divides storage into fixed blocks (`boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`). |
| **Retrofit Dynamic Partitions** | A clever trick that merges two old factory blocks (`system` + unused `cust`) into one virtual `super` container (`qti_dynamic_partitions`) so Android 15–17 ROMs fit on a 2018 phone. |
| **F2FS (Flash-Friendly File System)** | A file format built for flash storage. Many Android 15–17 `tulip` ROMs require `Data` and `Cache` to use **F2FS** instead of older `ext4` to boot cleanly. |

---

## 2. Why do you need it?

Most newer Android 15, 16, and 17 Custom ROMs for SDM636 are built with **`whyred` (Redmi Note 5 Pro)** partition numbers. Even though both phones share Snapdragon 636, Redmi Note 6 Pro (`tulip`) has a `cust` partition that is **1 MiB smaller**:

| Device | `cust` Size in GPT | Hex Value (Little-Endian) | Result When Flashing Unpatched `whyred` ROM |
| :--- | :--- | :--- | :--- |
| Redmi Note 5 Pro (`whyred`) | `872,415,232` bytes (`832.0 MiB`) | `00 00 00 34 00 00 00 00` | Installs normally |
| Redmi Note 6 Pro (`tulip`) | `871,366,656` bytes (`830.8 MiB`) | `00 00 F0 33 00 00 00 00` | **Fails with `Error 1: Block device cust size is too small`** |

And even after patching the ROM ZIP, flashing it onto an `ext4` data partition causes a **recovery bootloop** after first boot if the ROM expects `F2FS` with modern encryption (`fscrypt v2`).

Following this end-to-end guide solves both issues safely.

---

## 3. Requirements

| Item | Details |
| :--- | :--- |
| **Phone & Battery** | Xiaomi Redmi Note 6 Pro (`tulip`), charged to **at least 60%** |
| **Bootloader State** | **Unlocked** (`unlocked` lock icon visible at power-on) |
| **PC & Cable** | Windows PC (built-in `.NET` patcher needs **no Python/7-Zip**; Linux/macOS supported via Python `3.8+`) + reliable Micro-USB cable (use a black **USB 2.0** port on AMD Ryzen PCs) |
| **PC Tools** | Android Platform Tools (`adb` + `fastboot`) and Qualcomm/Xiaomi Fastboot drivers (`drivers/install_drivers.cmd`) |
| **Custom Recovery** | **OrangeFox R11.1 (`fox_R11.1`) for `tulip`** recommended ([Recovery Guide](RECOVERY_INSTALLATION.md)) |
| **Transfer Media** | MicroSD card, USB-OTG drive, or USB cable for `adb sideload` |
| **ROM ZIP** | Verified Android 15/16/17 ROM for `tulip` or SDM636 unified/retrofit build ([Compatibility List](DEVICE_COMPATIBILITY.md)) |

---

## 4. Before you start

> [!CAUTION]
> **CRITICAL DATA LOSS & HARDWARE SAFETY RULES:**
> 1. **Full Internal Storage Wipe Required:** Converting `/data` to **F2FS** + `Format Data` erases **all photos, videos, apps, downloads, and WhatsApp chats** on the phone. Copy everything you care about to a PC first.
> 2. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem`!** In Retrofit Dynamic Partitions, `Cust` holds part of your active virtual `super` storage (`qti_dynamic_partitions`), while `Persist` and `Modem` hold sensor calibrations and radio/IMEI data.
> 3. **NEVER relock the bootloader** while using Custom Recovery or Retrofit Dynamic Partitions (`clean all and lock` in MiFlash will brick the phone).
> 4. **Make a Recovery Backup first** (`EFS`, `Persist`, `Modem`, `Boot`) onto a MicroSD card or USB-OTG ([Backup Guide](BACKUP_AND_RESTORE.md)).

---

## 5. Step-by-step instructions

Follow this flow from start to finish:

```mermaid
flowchart TD
    A["1. Backup Photos + EFS/Persist/Modem"] --> B["2. Install PC Drivers & Fastboot"]
    B --> C["3. Flash OrangeFox R11.1 Recovery"]
    C --> D["4. Patch ROM ZIP on PC (patch_tulip_dynamic_rom.ps1)"]
    D --> E["5. Flash Patched ROM via SD/OTG or adb sideload"]
    E --> F["6. Format Data & Cache to F2FS (DO NOT REBOOT YET)"]
    F --> G["7. Format Data (type 'yes') -> Reboot System"]
```

### Step 1: Prepare your PC (Drivers + Platform Tools)
1. Download or clone this repository onto your PC (e.g. `C:\tulip-fix`).
2. Right-click `drivers\install_drivers.cmd` -> **Run as Administrator** (see [`drivers/README.md`](../../drivers/README.md)) so Windows recognizes your phone in Fastboot and ADB modes.
3. Install `adb` and `fastboot` on Windows (`winget install Google.PlatformTools`) or extract Google Platform Tools.

### Step 2: Check / Install Custom Recovery (`OrangeFox R11.1`)
- If you do **not** have OrangeFox R11.1 yet, follow the exact Fastboot commands in **[Recovery & F2FS Installation Guide](RECOVERY_INSTALLATION.md)**.
- Note for **OrangeFox R11.1 on Android 17**: R11.1 cannot auto-decrypt Android 17 FBE `/data`. Always place your ROM ZIP and backups on a **MicroSD card** or **USB-OTG**, or push via **`adb sideload`**.
- Note on **OrangeFox R12**: some `tulip` devices freeze on the OrangeFox R12 splash screen. Use **`OrangeFox R11.1`** if R12 hangs.

### Step 3: Back Up Critical Partitions
Before touching any ROM:
1. Boot into OrangeFox (`Volume Up + Power`).
2. Back up **`EFS`**, **`Persist`**, **`Modem`**, and **`Boot`** onto **MicroSD** or **USB-OTG**, then copy that backup folder to your PC ([Backup & Restore Guide](BACKUP_AND_RESTORE.md)).

### Step 4: Patch the ROM Archive on Your PC
Do not skip this step even if the filename says `whyred` or `sdm636` — only already-fixed `tulip` builds pass without patching, and the patcher safely checks first:

```powershell
# Run in PowerShell inside the repository folder (no Python or 7-Zip needed)
.\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\Path\To\YourROM.zip"
```

*What this command does:* It reads `unsparse_super_empty.img` (and `super_dummy.img` if present) inside the ZIP, changes only the `cust` device size from `872415232` to `871366656` bytes, recalculates Google `liblp` SHA-256 headers, and writes a brand-new `*-tulip-fixed.zip` beside your original file. Your original ZIP is never altered.
See full options in **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** or inspect bytes yourself in **[Manual Binary Patch Guide](MANUAL_PATCH_GUIDE.md)**.

### Step 5: Flash the Patched ROM & Convert `Data`/`Cache` to F2FS
1. Flash `YourROM-tulip-fixed.zip` in OrangeFox from **MicroSD/USB-OTG** or via **`adb sideload`**.
2. **STOP — DO NOT TAP REBOOT YET!**
3. In OrangeFox: **Menu -> Manage Partitions -> `Data` -> Change FS -> `F2FS` -> Swipe**.
4. Repeat for **`Cache` -> Change FS -> `F2FS` -> Swipe**.
5. Go to **Wipe -> Format Data -> type `yes` -> Confirm**.
6. Tap **Reboot System** (detailed screenshots/steps in **[Recovery Installation Guide](RECOVERY_INSTALLATION.md)**).

---

## 6. Expected result

- The ROM flashes with **`Success` / exit status `0`** and **no `Error 1`**.
- After converting `Data` & `Cache` to `F2FS` and running `Format Data (yes)`, first boot completes in **3 to 7 minutes** to the Android setup wizard.
- IMEI, Wi-Fi, LTE, fingerprint sensor, and camera work normally because `EFS`, `Persist`, and `Modem` were preserved.

---

## 7. Common mistakes

| Mistake | Why It Fails | Correct Action |
| :--- | :--- | :--- |
| Tapping **Reboot System** right after flashing without F2FS / `Format Data` | Encrypted/ext4 `/data` mismatch sends the phone straight back to Recovery | Always set `Data` + `Cache` to **F2FS** and run `Format Data` (`yes`) first |
| Wiping **`Cust`** in Recovery hoping to fix size | Formatting clears files, NOT GPT partition boundaries | Patch `unsparse_super_empty.img` inside the ZIP on your PC |
| Saving the ROM ZIP to internal `/sdcard` on Android 17 + OrangeFox R11.1 | R11.1 cannot decrypt A17 `/data`, so folders look random/empty | Use MicroSD, USB-OTG, or `adb sideload` |
| Flashing via a USB 3.0 port on an AMD Ryzen motherboard | Causes `FAILED (Status read failed)` / `Too many links` freezes in Fastboot | Use a black **USB 2.0** port or a passive USB 2.0 hub |

---

## 8. Troubleshooting

| Symptom | Where to Go |
| :--- | :--- |
| `Error 1: Block device cust size is too small` | Re-run **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** or check `cust` offsets in **[Manual Binary Patch Guide](MANUAL_PATCH_GUIDE.md)** |
| `Logical partition metadata has invalid checksum` | You edited hex bytes without updating SHA-256 — use `patch_tulip_dynamic_rom.ps1` or Step 3 Python snippet |
| Phone reboots back to OrangeFox instead of Android | Convert `Data` and `Cache` to **F2FS** + run **`Format Data` (`yes`)** ([Errors & Solutions](ERRORS_AND_SOLUTIONS.md)) |
| OrangeFox R12 stuck on logo or R11 `File doesn't exist` (`Fox Addons`) | Use **`OrangeFox R11.1`** + `adb sideload` ([Errors & Solutions](ERRORS_AND_SOLUTIONS.md)) |
| Fastboot shows nothing or disconnects on Windows | Check `drivers\install_drivers.cmd` + **[Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)** |

---

## 9. Recovery / rollback

- **Soft bootloop after flashing a ROM or module:** Boot into OrangeFox (`Volume Up + Power`), flash a confirmed working ROM (`*-tulip-fixed.zip`), set `Data`/`Cache` to **F2FS**, and run `Format Data` (`yes`).
- **Automated Windows diagnostics & boot-log capture:** If you get a bootloop or USB crash and want developer logs or rollback help, see `scripts/tulip_diag.ps1` (`CollectLogs`, `WatchBoot`, `Rollback`).
- **Full emergency return to factory MIUI:** Follow MiFlash **`clean all`** (`flash_all.bat` ONLY — never `clean all and lock`) in **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)**.
