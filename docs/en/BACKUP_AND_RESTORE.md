[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Backup & Restore**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](BACKUP_AND_RESTORE.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/BACKUP_AND_RESTORE.md)

# 💾 Backup, Partition Safety & MIUI Rollback (`tulip`)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Device** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `A-only`, `ARB 4`) |
| **Critical Partitions** | **`EFS`**, **`Persist`**, **`Modem`**, **`Boot`** |
| **Destination Storage** | **MicroSD Card** or **USB-OTG** *(never rely on internal `/sdcard` alone)* |
| **Windows Log Tool** | [`scripts/tulip_diag.ps1`](../../scripts/tulip_diag.ps1) |
| **Stock MIUI Tool** | **MiFlash Tool** — strictly **`clean all`** (`flash_all.bat` ONLY) |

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

We back up your device's **unique radio and sensor calibration partitions** (`EFS`, `Persist`, `Modem`, `Boot`) to external storage before flashing, capture optional Windows diagnostics, and document the safe paths to restore a broken flash or return to factory MIUI.

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

System files (`system`, `vendor`) can be downloaded anytime. Unique factory partitions cannot be replaced from someone else's phone:

| Partition | Stored Hardware Data | If Lost / Wiped |
| :--- | :--- | :--- |
| **`EFS` (`Modemst1`/`2`/`FSG`)** | Radio calibrations, serial numbers, and **IMEI** | No cellular network, SIM missing, `IMEI: 0` |
| **`Persist`** | Proximity, light, compass & fingerprint factory calibration | Broken proximity sensor or dead fingerprint scanner |
| **`Modem` (`NON-HLOS.bin`)** | Snapdragon `636` cellular & Wi-Fi firmware | No `4G` LTE or Wi-Fi |
| **`Boot`** | Linux kernel + ramdisk | Device hangs on Redmi logo or reboots endlessly |

---

<a id="need"></a>
## 📋 What You Will Need

* **OrangeFox `R11.1`** (or **TWRP**) already installed ([Recovery Guide](RECOVERY_INSTALLATION.md)).
* An external **MicroSD card** or **USB-OTG drive** with `4 GB+` free space *(mandatory because `Format Data` erases internal `/sdcard`)*.
* For factory MIUI rollback: Windows PC, Fastboot drivers (`drivers/install_drivers.cmd`), **MiFlash Tool**, and the official Global Stable Fastboot `.tgz` for `tulip`.

> [!CAUTION]
> **CRITICAL `tulip` SAFETY WARNING:**
> 1. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem`!**
> 2. **NEVER choose `clean all and lock` in MiFlash!** Relocking the bootloader with custom/retrofit partitions permanently hard-bricks the phone. Always use **`clean all`** (`flash_all.bat`).

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. Hold **Volume Up + Power** to enter **OrangeFox**.
2. Open **Backup** and check ONLY: **`EFS`**, **`Persist`**, **`Modem` (Firmware)**, and **`Boot`**.
3. Tap **Select Storage** -> choose **`MicroSD Card`** or **`USB-OTG`**.
4. **Swipe to Backup** (`~1–2` minutes), then copy the `Fox/BACKUPS/` folder onto your PC or cloud drive.
5. *(Optional)* Capture pre-flash device logs via `tulip_diag.ps1` on Windows (command below).

---

<a id="commands"></a>
## 💻 Commands Explained

*Collect Windows ADB/Fastboot diagnostics, partition layout, and kernel/system logs into a timestamped folder:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action CollectLogs
```

*Rollback `boot.img` safely via Fastboot using `tulip_diag.ps1` (if a kernel flash fails to boot):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action Rollback
```

---

<a id="result"></a>
## 📸 Expected Result

* Recovery finishes with `Success` and writes `efs1.emmc.win`, `persist.ext4.win`, `modem...`, and `boot.emmc.win` onto your MicroSD/USB-OTG card.
* Your IMEI, Wi-Fi MAC, and sensor calibrations are safely archived off the phone.

---

<a id="verify"></a>
## ✅ How to Verify

After copying your backup folder to Windows, confirm the folder contains non-empty `.win` / `.img` files and open **`Menu -> Restore`** in OrangeFox once to confirm Recovery sees the backup timestamp.

---

<a id="rollback"></a>
## ↩️ Safe Rollback

### Option A — Recovery Restore (Fastest)
1. Boot into OrangeFox -> tap **Restore** -> select your MicroSD/USB-OTG backup -> restore `EFS` / `Persist` / `Boot`.
2. Flash a verified working `*-tulip-fixed.zip`, switch `Data` + `Cache` -> **F2FS**, and run `Format Data` (`yes`).

### Option B — Full Return to Factory MIUI (`MiFlash`)
1. Download the official **Global Stable Fastboot `.tgz`** MIUI firmware for **Redmi Note 6 Pro (`tulip`)** (check `ARB 4` — never downgrade to `ARB 3`).
2. Extract cleanly to `C:\tulip_stock\` (no spaces or special characters).
3. Enter **Fastboot** (**Volume Down + Power**) on a black **USB 2.0** port.
4. Open **MiFlash Tool** -> **Select** `C:\tulip_stock\`.
5. Bottom-right selector: choose strictly **`clean all`** (`flash_all.bat`) -> click **Flash** -> wait for `success`.

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Keeping the backup on Internal Storage before `Format Data`:** Everything in `/sdcard` is wiped when you confirm `yes`.
* **MicroSD/OTG not shown in OrangeFox:** Open **Mount** in OrangeFox and mount MicroSD / OTG, or use a FAT32/exFAT formatted card.
* **Extracting `.tgz` into a folder path with spaces/non-ASCII text:** Causes MiFlash script errors; always use short ASCII paths like `C:\tulip_stock\`.

---

⬅️ **Previous:** [Recovery & F2FS Guide](RECOVERY_INSTALLATION.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Partitions Explained](PARTITIONS_EXPLAINED.md)
