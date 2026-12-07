[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **FAQ**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](FAQ.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/FAQ.md)

# ❓ Frequently Asked Questions (FAQ) — Redmi Note 6 Pro (`tulip`)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Hardware** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`) |
| **Covered Topics** | Patch safety, OTA updates, Windows Python-free mode, `R11.1` `/sdcard` FBE, `R12` logo freeze, Magisk/KernelSU, data wipe |
| **Verified Builds** | **VoltageOS `6.0`** (`v4/v7/v11`), **Project Infinity-X** (`v4.2 / v4.3`), **`SanKernel 1.2.1`**, **`SouthWest-NG 0.23.0`** |

---

<a id="toc"></a>
## 📑 Table of Contents

- [What We Are Doing](#what)
- [Why You Need This (Plain English)](#why)
- [What You Will Need](#need)
- [Step-by-Step Setup (Top Q&As)](#steps)
- [Commands Explained](#commands)
- [Expected Result](#result)
- [How to Verify](#verify)
- [Safe Rollback](#rollback)
- [Common Mistakes](#errors)

---

<a id="what"></a>
## 🎯 What We Are Doing

We answer the most frequent questions asked by **Redmi Note 6 Pro (`tulip`)** owners from India, XDA, GitHub, and Telegram ROM channels before flashing Android `15`, `16`, or `17`.

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

Understanding why `whyred` (`872,415,232` B `cust`) triggers `Error 1` on `tulip` (`871,366,656` B `cust`), why OrangeFox `R11.1` shows encrypted folder names on Android `17`, and why **F2FS** prevents bootloops protects newcomers from wiping `Cust` or `Persist`.

---

<a id="need"></a>
## 📋 What You Will Need

* Unlocked Xiaomi Redmi Note 6 Pro (`tulip`).
* Windows `10/11` (built-in PowerShell/`.NET`) or Linux/macOS (`Python 3.8+`).
* **OrangeFox `R11.1` (`fox_R11.1`)** + MicroSD/USB-OTG or USB `2.0` cable for `adb sideload`.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup (Top Q&As)

### Q1: Is patching the ROM ZIP safe? Does it touch my IMEI or bootloader?
Yes, completely safe. It creates a duplicate `*-tulip-fixed.zip` adjusting only `cust` inside `unsparse_super_empty.img` / `super_dummy.img` (`872,415,232` -> `871,366,656` B) plus `0PLA` `SHA-256`. It never touches GPT, bootloader, `EFS`, `Persist`, or `Modem`.

### Q2: Do I need Python installed on Windows?
**No!** [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) runs natively via Windows PowerShell and `.NET`. Python `3.8+` (`patch_tulip_dynamic_rom.py`) is only for Linux/macOS or manual hex checks.

### Q3: OrangeFox `R11.1` shows weird random folder names inside `/sdcard` on Android `17`!
That is expected. `R11.1` cannot auto-decrypt Android `17` `FBE` `/data`. Store `*-tulip-fixed.zip` on a **MicroSD card**, **USB-OTG**, or flash from PC via **`adb sideload`**.

### Q4: Should I use OrangeFox `R12` or `R11.1` on `tulip`?
Some `tulip` devices hang on the splash screen with unofficial **OrangeFox `R12`**. If `R12` freezes, flash **`OrangeFox R11.1` (`fox_R11.1`)**.

### Q5: Which ROMs and kernels are actually tested on real `tulip` hardware here?
Hardware-verified in our logs: **VoltageOS `6.0` (`v4/v7/v11`)**, **Project Infinity-X `v4.2`**, **Project Infinity-X `v4.3` (Dec 7 Vanilla)**, **`SanKernel 1.2.1` (`4.19`, `2.2 GHz`)**, and **`SouthWest-NG-0.23.0`** (`IKCONFIG` audit). See [Device Compatibility](DEVICE_COMPATIBILITY.md) and [Kernel Guide](../../kernels/README.md).

### Q6: Can I install Magisk, KernelSU, or APatch?
Yes, after first boot:
* **Magisk:** Rename `Magisk-*.apk` -> `.zip` and install via MicroSD or `adb sideload`, OR patch `boot.img` and flash via Fastboot.
* **KernelSU / APatch / BakaSU:** Supported with compatible kernels/`boot.img` images *(keep your stock `boot.img` backed up!)*.

### Q7: Will switching to F2FS erase photos and WhatsApp chats?
Yes. Converting `/data` to **F2FS** + **`Format Data` (`yes`)** wipes internal storage completely. Always move personal files to a PC first!

### Q8: Do I need to re-patch future monthly ROM updates?
Only if the maintainer hasn't built `tulip`'s `871,366,656`-byte `cust` (or `6,236,930,048`-byte dynamic layout) into that ZIP. Checking with `-WhatIf` is safe and instant.

---

<a id="commands"></a>
## 💻 Commands Explained

*Test any ROM update `.zip` safely without modifying it:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\update.zip" -WhatIf
```

*Flash a Magisk ZIP via `adb sideload` when `/sdcard` is encrypted in OrangeFox `R11.1`:*

```powershell
adb sideload "C:\Tools\Magisk-v28.zip"
```

---

<a id="result"></a>
## 📸 Expected Result

You avoid guesswork on encrypted `/data`, pick verified `R11.1` + `F2FS` settings, and keep `EFS`, `Persist`, and `Cust` completely intact.

---

<a id="verify"></a>
## ✅ How to Verify

After booting Android, run root/Magisk app verification or check active storage mount (`f2fs`) and device prop (`tulip`) via ADB:

```powershell
adb shell getprop ro.product.device
```

---

<a id="rollback"></a>
## ↩️ Safe Rollback

Boot into **OrangeFox `R11.1`** (**Volume Up + Power**) -> **Restore** `Boot` / `EFS` from MicroSD, or return to official MIUI using MiFlash **`clean all`** ([Backup & Restore](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Common Mistakes

* Wiping **`Cust`** inside Recovery -> breaks nothing good, fixes zero `Error 1` issues.
* Using `Fox Addons` in `R11.1` -> triggers `File doesn't exist`; flash `Magisk*.zip` via **Install** / `adb sideload` instead.

---

⬅️ **Previous:** [Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md) | [🏠 Home](../../README.md) | [Guides Index](README.md)
