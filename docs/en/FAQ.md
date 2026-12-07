# Frequently Asked Questions (FAQ) — Redmi Note 6 Pro (`tulip`)

[Русская версия](../ru/FAQ.md) | [Docs Index](README.md) | [Main README](../../README.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, Snapdragon 636)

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

This FAQ answers the most common real-world questions asked by Redmi Note 6 Pro (`tulip`) users across India, XDA, GitHub, and Telegram ROM channels when upgrading to Android 15, 16, or 17.

### Quick Q&A

**Q1: Is patching the ROM ZIP safe? Does it touch my IMEI, bootloader, or hardware?**
No. The patcher only creates a new ZIP copy (`*-tulip-fixed.zip`) where two metadata headers (`unsparse_super_empty.img` / `super_dummy.img`) match your phone's real `cust` size (`871,366,656` bytes instead of `872,415,232` bytes). It never touches your phone's GPT, bootloader, `EFS`/`IMEI`, `Persist`, or `Modem`.

**Q2: Do I have to re-patch after flashing a new monthly ROM update or clean flash?**
Only if the ROM developer has not baked the `tulip` `cust` fix (`871,366,656` B) directly into their `whyred`/`sdm636` release. Running `.\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "update.zip"` is harmless: if it is already patched, the script tells you automatically.

**Q3: Do I need Python installed on Windows to patch the ROM?**
**No!** `scripts/patch_tulip_dynamic_rom.ps1` uses built-in Windows PowerShell and `.NET` (`System.IO.Compression` + `SHA256`) — zero Python and zero 7-Zip needed. Python `3.8+` (`scripts/patch_tulip_dynamic_rom.py`) is only needed on Linux/macOS or for the manual hex+Python method.

**Q4: My ZIP file is on Android 17 and OrangeFox R11.1 shows weird random folder names in `/sdcard`!**
That is expected! OrangeFox `R11.1` cannot auto-decrypt Android 17 File-Based Encryption (`FBE`) `/data`. Put your `*-tulip-fixed.zip` on a **MicroSD card**, **USB-OTG drive**, or flash from your PC with **`adb sideload`**.

**Q5: What about OrangeFox R12 vs R11.1 on `tulip`?**
On some Redmi Note 6 Pro units, OrangeFox R12 freezes on the OrangeFox splash screen. If R12 hangs, use **`OrangeFox R11.1` (`fox_R11.1`)** instead.

**Q6: Which ROMs and kernels are actually tested on real `tulip` hardware in this project?**
Hardware-verified in our repository logs: **VoltageOS 6.0 (v4/v7/v11 — Android 16/17)**, **Project Infinity-X v4.2**, and **Project Infinity-X v4.3 (Dec 7 Vanilla)**, plus **SanKernel 1.2.1** (`4.19`, `2.2 GHz`) and **SouthWest-NG-0.23.0** (`IKCONFIG` verified). See full matrix in **[Device Compatibility](DEVICE_COMPATIBILITY.md)** and **[Kernel Guide](../../kernels/README.md)**.

**Q7: Can I flash Magisk, KernelSU, or APatch alongside these ROMs?**
Yes, after your ROM boots normally:
- **Magisk:** Rename `Magisk-*.apk` to `.zip` and flash in OrangeFox (if `/data` isn't decrypted in R11.1, send via `adb sideload`), OR patch `boot.img` on Android and flash via `fastboot flash boot patched_boot.img`.
- **KernelSU / APatch / BakaSU:** Supported by compatible kernels/boot images; flash the boot image via Fastboot or OrangeFox. *(Always keep your original `boot.img` backed up!)*

**Q8: Will I lose WhatsApp chats, photos, or installed apps?**
When switching to **F2FS** and running **`Format Data` (`yes`)** for the first time, **yes — internal storage is completely erased**. Always copy photos and backups to a PC or MicroSD beforehand.

---

## 2. Why do you need it?

Understanding the difference between `whyred` (`872,415,232` B `cust`) and `tulip` (`871,366,656` B `cust`) — plus the difference between `Error 1` and the `F2FS` recovery bootloop — saves beginners from wiping `Cust`, `Persist`, or flashing stock images blindly.

---

## 3. Requirements

To use the guides and scripts referenced in this FAQ:
- Unlocked Redmi Note 6 Pro (`tulip`)
- Windows 10/11 (PowerShell built-in) or Linux/macOS (Python `3.8+`)
- OrangeFox `R11.1` Recovery (`fox_R11.1`) and ADB/Fastboot tools ([Getting Started](GETTING_STARTED.md))

---

## 4. Before you start

> [!CAUTION]
> Always create a backup of `EFS`, `Persist`, `Modem`, and `Boot` onto a MicroSD card or USB-OTG **before** formatting or flashing any ROM ([Backup & Restore Guide](BACKUP_AND_RESTORE.md)). Never wipe `Cust`.

---

## 5. Step-by-step instructions

If you just arrived from Google or Telegram with a specific problem, pick your starting guide:

| What You Need Right Now | Guide to Follow |
| :--- | :--- |
| Full beginner walkthrough from scratch | **[Getting Started Guide](GETTING_STARTED.md)** |
| Fix `Error 1: Block device cust size is too small` automatically | **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** |
| Install OrangeFox + flash ROM + set `Data`/`Cache` to `F2FS` | **[Recovery Installation & F2FS Guide](RECOVERY_INSTALLATION.md)** |
| Fix a specific error code (`Error 1`, `Access is denied`, R12 freeze, bootloop) | **[Errors & Solutions](ERRORS_AND_SOLUTIONS.md)** |

---

## 6. Expected result

Once you match the ROM ZIP with `patch_tulip_dynamic_rom.ps1`, flash via MicroSD/OTG or `adb sideload`, switch `Data` + `Cache` to **F2FS**, and confirm `Format Data` (`yes`), Android 15–17 boots cleanly in **3–7 minutes**.

---

## 7. Common mistakes

- Checking **`Cust`** inside Wipe / Advanced Wipe.
- Clicking **Reboot System** immediately after flashing without setting `Data`/`Cache` to **F2FS** and running `Format Data`.
- Selecting **`clean all and lock`** in MiFlash when rolling back to MIUI.

---

## 8. Troubleshooting

For driver permission issues, USB 3.0 Fastboot disconnects on AMD Ryzen PCs, checksum errors, or R11 `Fox Addons` errors, see **[Errors & Solutions](ERRORS_AND_SOLUTIONS.md)** and **[Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)**.

---

## 9. Recovery / rollback

- **ROM bootloop:** Hold **Volume Up + Power** -> OrangeFox -> flash another verified `*-tulip-fixed.zip` + **F2FS** + `Format Data` (`yes`).
- **Return to factory MIUI:** Follow MiFlash **`clean all`** (`flash_all.bat` ONLY) in **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)**.
