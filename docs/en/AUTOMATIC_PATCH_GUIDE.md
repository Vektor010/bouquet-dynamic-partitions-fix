# ⚡ Automated ROM Patcher Guide (Tulip Error 1 Fix)

[🇷🇺 Русская версия](../ru/AUTOMATIC_PATCH_GUIDE.md) | [📚 Index](README.md) | [🏠 Home](../../README.md)

---

## 1. What is this?

This guide shows how to automatically fix **`Error 1: Block device cust size is too small`** inside a **Redmi Note 6 Pro (`tulip`)** custom ROM `.zip` on Windows (or Linux/macOS) in about 5 seconds—creating a clean copy named `*-tulip-fixed.zip`.

---

## 2. Why do you need it?

Many Android 15, 16, and 17 ROMs are compiled as unified **`bouquet`** archives for both **Redmi Note 5 Pro (`whyred`)** and **Redmi Note 6 Pro (`tulip`)**.
* `whyred` has an `832 MiB` (`872,415,232` bytes) physical `cust` partition.
* `tulip` has an `830.8 MiB` (`871,366,656` bytes) physical `cust` partition (`1,048,576` bytes / `1 MiB` smaller).

When OrangeFox or TWRP runs `update_dynamic_partitions`, Android's `liblp` library rejects `872,415,232` bytes on `tulip` and aborts with **Error 1**. The patcher updates `unsparse_super_empty.img` and `super_dummy.img` inside a copy of the `.zip` and recalculates Google `liblp` **SHA-256** checksums so the ROM flashes cleanly.

---

## 3. Requirements

| Option | OS | Dependencies Required? | Script |
| :--- | :--- | :--- | :--- |
| **Windows Built-in `.NET` Mode (Recommended)** | Windows 10 / 11 (64-bit) | **None** (uses PowerShell 5.1+ built into Windows; no Python or 7-Zip needed) | [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) |
| **Cross-Platform Python Mode** | Windows / Linux / macOS | Python `3.8+` (`7z` optional for speed) | [`scripts/patch_tulip_dynamic_rom.py`](../../scripts/patch_tulip_dynamic_rom.py) |

---

## 4. Before you start

* **Do NOT patch if your ROM already works:** Dedicated `tulip` ROMs—or newer `bouquet` builds whose `dynamic_partitions_op_list` fits `6,236,930,048` bytes cleanly without `872,415,232` `cust` assertions—do not hit Error 1. If the patcher warns `No Whyred cust size (872415232) found`, your ROM does not need this fix.
* **Keep the original `.zip`:** The script never overwrites your source `.zip` unless you pass `-Force` / `--force`.

---

## 5. Step-by-Step Instructions

### Method 1: Windows Drag-and-Drop (Easiest)
1. Open the `scripts\` folder of this repository in File Explorer.
2. Drag your downloaded ROM `.zip` file directly onto **`patch_tulip_dynamic_rom.ps1`**.
3. Wait 5–20 seconds while PowerShell patches `unsparse_super_empty.img` / `super_dummy.img`, updates SHA-256 headers, and verifies archive **CRC32**.

### Method 2: Windows PowerShell Command
Run this in PowerShell from the repository root:
```powershell
# Creates a patched copy named <ROM>-tulip-fixed.zip without touching your original ZIP
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip"
```
* **What it does:** Extracts only the tiny `liblp` metadata images (`unsparse_super_empty.img`, `super_dummy.img`), replaces `872415232` -> `871366656`, updates `LpMetadataHeader` SHA-256 hashes, writes `*-tulip-fixed.zip`, and checks every entry's integrity.
* **Dry-run safety preview (does not modify files):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip" -WhatIf
  ```

### Method 3: Linux / macOS (Python)
```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/my-bouquet-rom.zip"
```

---

## 6. Expected Result

```text
[INFO   ] [unsparse_super_empty.img] Replaced 1 instance(s) of Whyred cust size (872415232 -> 871366656)
[INFO   ] [unsparse_super_empty.img] Re-checksummed 1 LpMetadata header(s)
[INFO   ] [super_dummy.img] Replaced 4 instance(s) of Whyred cust size (872415232 -> 871366656)
[SUCCESS] Output CRC32/stream verification passed: C:\ROMs\my-bouquet-rom-tulip-fixed.zip
```

Flash `my-bouquet-rom-tulip-fixed.zip` in OrangeFox/TWRP, then convert **Data** & **Cache** to **F2FS** and run **Format Data** (`yes`) before rebooting!

---

## 7. Common Mistakes

* ❌ Flashing the **original** `.zip` instead of `*-tulip-fixed.zip`.
* ❌ Rebooting straight after flashing without switching `/data` to **F2FS** and formatting Data (causes a bootloop back to Recovery).
* ❌ Editing `.img` files manually without updating `LpMetadataHeader` SHA-256 checksums.

---

## 8. Troubleshooting

| Message / Error | Cause & Fix |
| :--- | :--- |
| `No Whyred cust size (872415232) found` | The ROM either already uses `tulip` (`871,366,656`) or uses a different dynamic layout—test flashing the original ZIP first. |
| `Execution of scripts is disabled on this system` | Always include `-ExecutionPolicy Bypass` as shown in Method 2 above. |
| `Error: File not found` | Put quotes `"..."` around paths containing spaces. |

---

## 9. Recovery / Rollback

Your original ROM `.zip` on disk is untouched, and no phone partitions are touched until you flash in Recovery. To undo, simply delete `*-tulip-fixed.zip`—or flash your previous ROM / MIUI via [Backup & Rollback](BACKUP_AND_RESTORE.md).
