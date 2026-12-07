[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Partitions Explained**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](PARTITIONS_EXPLAINED.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/PARTITIONS_EXPLAINED.md)

# 🧩 GPT Partitions, `cust` Size & Retrofit Dynamic Partitions Explained

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Architecture** | `tulip` vs `whyred` (`Snapdragon 636`, `eMMC 5.1`, `mmcblk0`) |
| **`tulip` `cust` (`/dev/block/mmcblk0p63`)** | **`871,366,656` bytes** (`0x33F00000`, `830.8 MiB`) |
| **`whyred` `cust` Size** | **`872,415,232` bytes** (`0x34000000`, `832.0 MiB`, `1 MiB` larger) |
| **Virtual Super Group** | `qti_dynamic_partitions` (`system` + `cust` mapped via `dm-linear`) |
| **Developer Telemetry** | [VoltageOS v11 vs Infinity X v4.3 Audit](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) |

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

We break down how internal flash storage is structured on **Xiaomi Redmi Note 6 Pro (`tulip`)**, why **Retrofit Dynamic Partitions** fail with `Error 1` when fed **Redmi Note 5 Pro (`whyred`)** metadata, and how to inspect your phone's real partition sizes safely in read-only mode.

![Retrofit Dynamic Partitions and Tulip Cust Architecture](../../assets/branding/cyber_60fps_partitions_en.svg)

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

Even if you have never touched Linux partitions before, here is the core dictionary:

* **GPT (GUID Partition Table):** Fixed hardware boundaries dividing your `eMMC 5.1` flash chip into permanent physical blocks (`boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`).
* **Retrofit Dynamic Partitions (`qti_dynamic_partitions`):** Android `10+` stores OS slices inside one virtual `super` container. Because `2018` phones like `tulip` and `whyred` lack a physical `super` block, the kernel's `dm-linear` driver links `system` + unused `cust` virtually into one pool (`~6.2 GB`).
* **`unsparse_super_empty.img` / `super_dummy.img`:** Tiny binary blueprints (`liblp` / `0PLA`) inside ROM `.zip` files telling recovery exact byte limits for `system` and `cust`.
* **`F2FS` (`fscrypt v2`):** Flash-Friendly File System required on `/data` and `/cache` by modern Android `15–17` `tulip` ROMs.

Because `whyred`'s `cust` block is **`1,048,576` bytes (`1 MiB`) larger** than `tulip`'s (`872,415,232` B vs `871,366,656` B), recovery aborts with `Block device cust size (871366656) is too small` before touching system files.

---

<a id="need"></a>
## 📋 What You Will Need

* Phone booted into **OrangeFox** (or Android with USB Debugging enabled) if you wish to inspect partition blocks read-only.
* `adb` installed on your computer (`winget install Google.PlatformTools`).

> [!CAUTION]
> **NEVER WIPE OR RESIZE `cust` (`/dev/block/mmcblk0p63`)!**
> Wiping/formatting `cust` only deletes files inside a partition — it **never** enlarges GPT bounds on `eMMC`, and touching `cust` directly can corrupt active `qti_dynamic_partitions`. Never use `parted` or `gdisk` on `tulip`.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. To inspect your device's exact `cust` block size safely (read-only), connect via USB in Recovery or rooted ADB and run the `blockdev` command below.
2. When flashing any unified `whyred`/`bouquet` ROM, patch only the archive metadata (`unsparse_super_empty.img` / `super_dummy.img`) on your PC with [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md) instead of risking GPT edits on hardware.

---

<a id="commands"></a>
## 💻 Commands Explained

*Read real physical byte size of `cust` (`mmcblk0p63`) directly from kernel (read-only):*

```powershell
adb shell blockdev --getsize64 /dev/block/by-name/cust
```

*Display current Retrofit Dynamic Partitions (`qti_dynamic_partitions`) layout via `lpdump` (when active in ROM/Recovery):*

```powershell
adb shell lpdump
```

---

<a id="result"></a>
## 📸 Expected Result

* `blockdev --getsize64 /dev/block/by-name/cust` prints **`871366656`** on every `tulip` device.
* `lpdump` shows `qti_dynamic_partitions` (e.g., `6,236,930,048` bytes total dynamic group limit recorded on Project Infinity-X `v4.3`) spanning `system` + `cust`.

---

<a id="verify"></a>
## ✅ How to Verify

Match any ROM archive's `cust` size against `871366656` non-destructively using `-WhatIf`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip" -WhatIf
```

---

<a id="rollback"></a>
## ↩️ Safe Rollback

* **Reset messy dynamic state:** Flashing any verified `*-tulip-fixed.zip` + `Format Data` (`yes`) in OrangeFox `R11.1` rebuilds `qti_dynamic_partitions` cleanly.
* **Return to original non-retrofit stock GPT layout:** Flash factory `.tgz` with MiFlash using **`clean all`** ([Backup & Restore](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Thinking *"Wipe Cust fixes Error 1"*:** Formatting changes filesystem headers inside `cust`, NOT its `871,366,656`-byte GPT size.
* **Thinking *"Ext4 on Data works fine like Android 9"*:** Modern Android `15–17` `fstab` targets `F2FS` + `fscrypt v2`; leaving `ext4` causes a recovery loop.
* **Using TWRP's partition resize UI or `parted`:** Shifting `eMMC` block offsets risks hard-bricking bootloader/modem tables. Patch the ZIP instead.

---

⬅️ **Previous:** [Backup & Restore](BACKUP_AND_RESTORE.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Device Compatibility](DEVICE_COMPATIBILITY.md)
