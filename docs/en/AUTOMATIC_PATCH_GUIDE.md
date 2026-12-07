[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Automated Patcher**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](AUTOMATIC_PATCH_GUIDE.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/AUTOMATIC_PATCH_GUIDE.md)

# ⚡ Automated ROM Patcher Guide (`Error 1` Fix for `tulip`)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target File Types** | Unified `bouquet` / `whyred` Dynamic Partition ROM `.zip` archives |
| **Windows Dependencies** | **None** — built-in PowerShell `5.1+` & `.NET` ([`patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1)) |
| **Linux / macOS Dependencies** | `Python 3.8+` (`7z` optional) ([`patch_tulip_dynamic_rom.py`](../../scripts/patch_tulip_dynamic_rom.py)) |
| **Exact Byte Mutation** | `872,415,232` (`0x34000000`) ➔ `871,366,656` (`0x33F00000`) + `0PLA` **SHA-256** |
| **Original ZIP Safety** | Read-only input — always outputs `*-tulip-fixed.zip` unless `-Force` is passed |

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

We use the repository's automated patcher script to turn an incompatible `whyred`/`bouquet` Android `15–17` ROM `.zip` into a `tulip`-compatible `*-tulip-fixed.zip` on your computer in seconds — without modifying your phone partitions directly.

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

Redmi Note 5 Pro (`whyred`) and Redmi Note 6 Pro (`tulip`) share Snapdragon 636 (`SDM636`), so ROM developers ship one unified `.zip` file (`bouquet`). However, `whyred`'s `cust` partition is `832.0 MiB` (`872,415,232` bytes), whereas `tulip`'s `cust` is **`830.8 MiB` (`871,366,656` bytes)** — `1 MiB` smaller! Recovery checks `unsparse_super_empty.img` / `super_dummy.img` before flashing and crashes with **`Error 1: Block device cust size is too small`**.

The script updates only `whyred`'s `cust` limit inside those tiny `liblp` metadata headers and recalculates both `0PLA` **SHA-256** checksums cleanly.

---

<a id="need"></a>
## 📋 What You Will Need

* Windows `10/11` (zero extra software required) OR Linux/macOS with `Python 3.8+`.
* Your downloaded Android `15/16/17` Custom ROM `.zip` file.
* Enough free disk space for one duplicate `.zip` output (~`1.5–2.5 GB`).

> [!NOTE]
> If a ROM already supports `tulip` (`871,366,656` B or `6,236,930,048` B dynamic threshold), the script warns `No Whyred cust size (872415232) found` and does not corrupt anything.

> [!WARNING]
> **Redmi Note 5 Pro (`whyred`) owners:** Do **NOT** use this patcher for `whyred` hardware! `whyred` already owns `872,415,232` bytes (`832.0 MiB`) `cust` and does not suffer from `tulip` `Error 1` (untested on physical `whyred`). Flash unified `bouquet` ROMs directly instead.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. **Method A — Windows Drag-and-Drop (Simplest):** Open `scripts\` in File Explorer, drag your ROM `.zip` straight onto **`patch_tulip_dynamic_rom.ps1`**, and wait `5–20` seconds for `*-tulip-fixed.zip` to finish in the same folder.
2. **Method B — Windows PowerShell:** Run `patch_tulip_dynamic_rom.ps1 -RomZip "..."` from the repository folder (commands below).
3. **Method C — Linux / macOS:** Run `python3 scripts/patch_tulip_dynamic_rom.py "..."`.
4. Transfer **`*-tulip-fixed.zip`** to your MicroSD / USB-OTG or install via **`adb sideload`**, then follow **[Recovery & F2FS Guide](RECOVERY_INSTALLATION.md)**.

---

<a id="commands"></a>
## 💻 Commands Explained

*Windows PowerShell — patch ROM into a clean `*-tulip-fixed.zip` copy:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip"
```

*Windows PowerShell — dry-run check without writing any output file (`-WhatIf`):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip" -WhatIf
```

*Linux / macOS (`Python 3.8+`):*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/my-bouquet-rom.zip"
```

---

<a id="result"></a>
## 📸 Expected Result

You will see byte-count replacement, SHA-256 header recalculation, and stream verification confirmation:

```text
[INFO   ] [unsparse_super_empty.img] Replaced 1 instance(s) of Whyred cust size (872415232 -> 871366656)
[INFO   ] [unsparse_super_empty.img] Re-checksummed 1 LpMetadata header(s)
[INFO   ] [super_dummy.img] Replaced 4 instance(s) of Whyred cust size (872415232 -> 871366656)
[SUCCESS] Output CRC32/stream verification passed: C:\ROMs\my-bouquet-rom-tulip-fixed.zip
```

---

<a id="verify"></a>
## ✅ How to Verify

Confirm the PowerShell `.NET` patcher suite passes offline right on your machine:

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test_powershell_scripts.ps1
```

Expect `17 run, 0 failed` including mock ROM ZIP `Error 1` -> `tulip-fixed` verification.

---

<a id="rollback"></a>
## ↩️ Safe Rollback

Nothing is written to your phone until you flash in Recovery, and your original ROM `.zip` remains completely untouched. Simply delete `*-tulip-fixed.zip` to discard the patch.

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Flashing the original `.zip` by mistake:** Always verify the filename ends with **`-tulip-fixed.zip`**.
* **Rebooting immediately without `F2FS`:** Even after patching `Error 1`, Android `15–17` still requires `Data` + `Cache` -> **F2FS** and `Format Data (yes)`.
* **Forgetting quotes around file paths with spaces:** Wrap `"C:\My ROMs\build.zip"` in double quotes.
* **Getting `Execution of scripts is disabled`:** Always include `-ExecutionPolicy Bypass`.

---

⬅️ **Previous:** [Getting Started](GETTING_STARTED.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Recovery & F2FS Guide](RECOVERY_INSTALLATION.md)
