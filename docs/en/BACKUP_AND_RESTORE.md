# Backup, Safety & Rollback Guide — Redmi Note 6 Pro (`tulip`)

[Русская версия](../ru/BACKUP_AND_RESTORE.md) | [Docs Index](README.md) | [Recovery Installation](RECOVERY_INSTALLATION.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, `A-only`, `ARB 4`)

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

This guide shows beginners how to:
1. Back up the **irreplaceable hardware calibration & radio partitions** on your Redmi Note 6 Pro before flashing Custom ROMs.
2. Restore a working system if an update fails.
3. Safely return to official factory MIUI using **MiFlash Tool** without hard-bricking your phone.

---

## 2. Why do you need it?

System files (`system`, `vendor`, `boot`) can always be downloaded again. Unique radio and sensor partitions **cannot**:

| Partition | What Lives Inside | Consequence If Lost / Corrupted |
| :--- | :--- | :--- |
| **`EFS` (`Modemst1` / `Modemst2` / `FSG`)** | Device-specific radio calibration, serial numbers, and **IMEI** | No cellular signal, SIM not detected, `IMEI: 0` |
| **`Persist`** (`/dev/block/mmcblk0p...`) | Factory sensor calibrations (proximity, light, compass, fingerprint) | Screen stays on during calls, broken fingerprint reader |
| **`Modem` (`NON-HLOS.bin`)** | Qualcomm Snapdragon 636 cellular/Wi-Fi modem firmware | No 4G LTE or Wi-Fi connection |
| **`Boot`** | Linux kernel + initial ramdisk | Phone gets stuck on Redmi/Mi logo (`fastboot` / bootloop) |

---

## 3. Requirements

- **OrangeFox R11.1** (recommended) or **TWRP** Recovery already installed ([Recovery Guide](RECOVERY_INSTALLATION.md)).
- An external **MicroSD card** or **USB-OTG flash drive** with at least `4 GB` free space *(essential because `Format Data` and FBE encryption erase/hide internal `/sdcard` on Android 17)*.
- For factory MIUI rollback: a Windows PC, Fastboot drivers (`drivers/install_drivers.cmd`), **MiFlash Tool**, and the official `.tgz` Fastboot ROM for `tulip`.

---

## 4. Before you start

> [!CAUTION]
> **CRITICAL SAFETY RULES FOR `tulip`:**
> 1. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem`** in OrangeFox/TWRP!
> 2. **NEVER store your only backup inside Internal Storage (`/sdcard`)** — `Format Data` destroys everything on `/sdcard`, and OrangeFox R11.1 cannot auto-decrypt Android 17 FBE `/data`.
> 3. **NEVER select `clean all and lock` in MiFlash!** Locking the bootloader while custom/retrofit GPT partitions or non-MIUI images exist will **hard-brick** the device (only EDL/authorized testpoint can fix that).

---

## 5. Step-by-step instructions

### Part A — Creating a Critical Partition Backup in OrangeFox / TWRP

1. Boot into Recovery: hold **Volume Up + Power**.
2. Open the **Backup** tab.
3. Select **ONLY these essential partitions** (keep it small and portable):
   - [x] **`EFS`**
   - [x] **`Persist`**
   - [x] **`Modem` (Firmware)**
   - [x] **`Boot`**
4. Tap **Select Storage** -> choose **`MicroSD Card`** or **`USB-OTG`**. *(Do NOT leave it on Internal Storage.)*
5. **Swipe to Backup** and wait ~1–2 minutes until complete.
6. Copy the generated `Fox/BACKUPS/...` or `TWRP/BACKUPS/...` folder onto your PC and cloud storage.

### Part B — Capturing Windows Pre-Flash Diagnostics (`tulip_diag.ps1`)
Before or after testing a new Android 17 ROM, you can collect full device diagnostics (logs, partition layout, kernel errors) with the repository utility:

```powershell
# Saves ADB diagnostics, getprop, logcat/dmesg errors into a timestamped folder
.\scripts\tulip_diag.ps1 -Action CollectLogs
```

---

## 6. Expected result

- Backup finishes with `Success` and saves `efs1.emmc.win`, `persist.ext4.win`, `modem...`, and `boot.emmc.win` onto your MicroSD/USB-OTG and PC.
- Even if a future ROM flash goes wrong, your IMEI and sensors are 100% recoverable.

---

## 7. Common mistakes

| Mistake | Result | Correct Practice |
| :--- | :--- | :--- |
| Leaving backup storage on `Internal Storage` before `Format Data` | Backup is deleted when you type `yes` | Always choose `MicroSD Card` or `USB-OTG` |
| Wiping `Persist` or `Modem` before flashing a new ROM | Lost fingerprint/proximity sensors or dead cellular modem | Never touch `Persist`, `Modem`, `EFS`, or `Cust` |
| Picking `clean all and lock` at the bottom of MiFlash | Permanently bricks unlocked/custom-partitioned Xiaomi phones | Always choose **`clean all`** (`flash_all.bat`) |
| Unpacking `.tgz` ROM into a path with spaces or Cyrillic/non-ASCII folders | MiFlash fails midway with script path error | Extract directly to `C:\miui_tulip\` |

---

## 8. Troubleshooting

- **"Can't see MicroSD/USB-OTG" in OrangeFox:** Tap **Mount** -> make sure MicroSD / OTG is mounted, or insert a FAT32/exFAT card before entering Recovery.
- **No IMEI / dead sensors after someone else wiped `Persist`:** Open **Restore** in OrangeFox, select your MicroSD backup, check **`EFS`** and **`Persist`**, and swipe to restore.

---

## 9. Recovery / rollback

### Option 1: Restore From Recovery Backup (Fastest)
1. Boot into OrangeFox (**Volume Up + Power**).
2. Open **Restore** -> select your MicroSD/USB-OTG backup.
3. Swipe to restore **`EFS` / `Persist` / `Boot`** (or flash your previous `*-tulip-fixed.zip` + set `Data`/`Cache` to **F2FS** + `Format Data`).
4. On Windows, you can also run `.\scripts\tulip_diag.ps1 -Action Rollback` or `-Action FlashBoot` if restoring a known-good `boot.img` via Fastboot.

### Option 2: Full Factory Reset to Official MIUI via MiFlash
Use this when returning completely to stock MIUI or clearing messy retrofit state:
1. Download the official **Global Stable Fastboot `.tgz`** MIUI firmware for **Redmi Note 6 Pro (`tulip`)**.
2. Extract the `.tgz` cleanly (twice if needed: `.tgz` -> `.tar` -> folder) into `C:\tulip_stock\` (no spaces or special characters).
3. Boot the phone into **Fastboot** (**Volume Down + Power**) and connect via **USB 2.0**.
4. Open **MiFlash Tool** -> click **Select** -> choose `C:\tulip_stock\`.
5. **Bottom-right selector:** Set it strictly to **`clean all`** (`flash_all.bat`) — **NEVER `clean all and lock`**!
6. Click **Flash** and wait for `success`. The phone returns to factory MIUI partition layout.
