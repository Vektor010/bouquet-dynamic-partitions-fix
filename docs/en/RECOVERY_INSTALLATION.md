[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Recovery & F2FS Installation**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](RECOVERY_INSTALLATION.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/RECOVERY_INSTALLATION.md)

# 📲 Recovery Installation & F2FS Flashing Guide (OrangeFox / TWRP)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Device** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Recommended Recovery** | **OrangeFox `R11.1` (`fox_R11.1`)** *(use `R11.1` if `R12` freezes on splash)* |
| **Required Filesystem** | **`F2FS`** on `/data` and `/cache` + **`Format Data` (`yes`)** |
| **Transfer Methods** | MicroSD Card, USB-OTG, or **`adb sideload`** *(note: `R11.1` cannot decrypt A17 `/data`)* |
| **Fastboot Reference** | [Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md) |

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

We install a custom recovery (**OrangeFox `R11.1`** or **TWRP**) over USB via **Fastboot**, flash our patched `*-tulip-fixed.zip` Custom ROM, and convert `/data` and `/cache` to **F2FS** so Android `15–17` boots cleanly instead of looping back into Recovery.

![Recovery Diagnostic Matrix](../../assets/branding/cyber_60fps_recovery_en.svg)

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

* **Fastboot** (`Volume Down + Power`) is the bootloader maintenance mode used to write `recovery.img` before Android starts.
* **Custom Recovery (`OrangeFox` / `TWRP`)** replaces Xiaomi's locked stock recovery so you can back up partitions, switch filesystems (`ext4` <-> `F2FS`), and install Custom ROM `.zip` archives.
* **F2FS (`fscrypt v2`)** is the flash filesystem required on `/data` and `/cache` by Linux `4.19` Android `15–17` trees; keeping `ext4` causes `vold` to crash and reboot back into Recovery.

---

<a id="need"></a>
## 📋 What You Will Need

* Unlocked Redmi Note 6 Pro (`tulip`) with `60%+` battery.
* Windows Fastboot/ADB drivers ([`drivers/install_drivers.cmd`](../../drivers/README.md) run as Administrator) and Google Platform Tools.
* **OrangeFox `R11.1` (`fox_R11.1`)** for `tulip` (`recovery.img` extracted from the ZIP), or `tulip` TWRP.
* Patched ROM file (`*-tulip-fixed.zip` from [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)).
* MicroSD card, USB-OTG drive, or USB `2.0` cable for `adb sideload`.

> [!CAUTION]
> **CRITICAL SAFETY RULES BEFORE PROCEEDING:**
> 1. Back up photos to your PC and back up **`EFS`**, **`Persist`**, **`Modem`**, and **`Boot`** onto MicroSD/USB-OTG first ([Backup Guide](BACKUP_AND_RESTORE.md)).
> 2. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem`!**
> 3. **AMD Ryzen PCs:** Use a black **USB 2.0** port or USB 2.0 hub for Fastboot commands.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

### Part A — Flash Custom Recovery via Fastboot
1. Power off your phone, then hold **Volume Down + Power** for `5–7` seconds until the **FASTBOOT** screen appears. Connect via USB `2.0`.
2. Verify connection, product codename (`tulip`), and unlock state (`Device unlocked: true`) using the Fastboot commands below.
3. Flash `recovery.img`, then **immediately run `fastboot boot recovery.img`** — do **not** let stock MIUI boot normally, or MIUI will overwrite your custom recovery back to stock Mi Recovery.
4. *(OrangeFox `.zip` users)* Inside OrangeFox, flash the full `OrangeFox-*.zip` once via **Files** or `adb sideload` to install survival scripts permanently.

### Part B — Flash ROM & Convert `Data`/`Cache` to F2FS
5. Deliver `YourROM-tulip-fixed.zip` from MicroSD/OTG, OR open **`Menu -> ADB Sideload -> Swipe`** and send via `adb sideload` from PC.
6. Wait for **`Success` / `Process ended with signal: 0`**.
7. **STOP — DO NOT TAP `Reboot System` YET!**
8. In **OrangeFox**: tap **`Menu -> Manage Partitions`** -> **`Data`** -> **`Change FS`** -> **`F2FS`** -> Swipe. Repeat for **`Cache`** -> **`F2FS`**.
   *(In **TWRP**: `Wipe -> Advanced Wipe` -> check ONLY `Data` -> `Repair or Change File System` -> `Change File System` -> `F2FS` -> Swipe. Repeat for `Cache`.)*
9. Go to **`Wipe -> Format Data`** -> type **`yes`** -> Confirm -> tap **`Reboot System`**.

---

<a id="commands"></a>
## 💻 Commands Explained

*Verify Fastboot USB connection (prints device serial + `fastboot`):*

```powershell
fastboot devices
```

*Confirm hardware codename (`tulip` or `twolip`):*

```powershell
fastboot getvar product
```

*Confirm bootloader unlock state (`Device unlocked: true`):*

```powershell
fastboot oem device-info
```

*Write custom recovery image (`recovery.img` inside current directory):*

```powershell
fastboot flash recovery recovery.img
```

*Boot immediately into freshly flashed recovery so MIUI cannot overwrite it:*

```powershell
fastboot boot recovery.img
```

*Stream patched ROM ZIP over USB (`Menu -> ADB Sideload` active in OrangeFox):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

---

<a id="result"></a>
## 📸 Expected Result

* `fastboot flash recovery recovery.img` prints `OKAY` and enters **OrangeFox `R11.1`**.
* ROM installation completes with **`Success` / signal `0`** and **zero `Error 1`**.
* First Android boot completes in **`3–7` minutes** after setting `Data`/`Cache` to **F2FS** and formatting `Data`.

---

<a id="verify"></a>
## ✅ How to Verify

Inside booted Android (USB Debugging enabled) or OrangeFox ADB shell, verify `/data` is using `f2fs`:

```powershell
adb shell df -T /data
```

---

<a id="rollback"></a>
## ↩️ Safe Rollback

* **ROM fails to boot:** Hold **Volume Up + Power** to enter OrangeFox, flash a verified build (`VoltageOS 6.0` or `Project Infinity-X v4.3`), set `Data`/`Cache` -> **F2FS**, and run `Format Data` (`yes`).
* **Restore stock MIUI:** Flash official `.tgz` with MiFlash using strictly **`clean all`** (`flash_all.bat` ONLY) per [Backup & Restore](BACKUP_AND_RESTORE.md).

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Missing `F2FS` option / `mkfs.f2fs not found`:** Recovery build is too old; flash **OrangeFox `R11.1`** for `tulip`.
* **OrangeFox `R12` freezes on splash logo:** Flash **OrangeFox `R11.1` (`fox_R11.1`)** instead.
* **`Fox Addons` fails with `File doesn't exist`:** R11 cannot see encrypted `/sdcard` or missing `/FFiles`; install `Magisk*.zip` directly via **Install** / `adb sideload`.

---

⬅️ **Previous:** [Automated Patcher](AUTOMATIC_PATCH_GUIDE.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Backup & Restore Guide](BACKUP_AND_RESTORE.md)
