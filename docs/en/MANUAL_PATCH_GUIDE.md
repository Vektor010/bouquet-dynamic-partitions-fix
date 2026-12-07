# Manual Binary Patch Guide (HxD + SHA-256 Checksum Fix)

[Русская версия](../ru/MANUAL_PATCH_GUIDE.md) | [Docs Index](README.md) | [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip`)
**Recommended for:** Advanced users, ROM maintainers, or anyone who prefers inspecting every modified byte directly instead of running scripts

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

This guide shows how to **manually edit the dynamic partition metadata** inside an Android 15, 16, or 17 ROM `.zip` file using a hex editor (**HxD** / **ImHex**) and recompute Google's **`0PLA` (`LpMetadata`) SHA-256 checksums**, without relying on the repository's one-click patcher script.

Inside a Retrofit Dynamic Partition ROM archive, two small binary files tell the installer how big your phone's storage blocks are:
- **`unsparse_super_empty.img`** (used during recovery flashing)
- **`super_dummy.img`** (present in some builds; stores backup metadata slots)

They do **not** contain Android system code — they are binary header tables (~4–128 KB).

---

## 2. Why do you need it?

If a `whyred` or `sdm636` ROM package lists `cust` as `872,415,232` bytes (`832.0 MiB`), flashing it on **Redmi Note 6 Pro (`tulip`)** stops immediately with:

```text
Block device cust size (871366656) is too small
Updater process ended with ERROR: 1
```

Manually replacing those 8 Little-Endian bytes with `tulip`'s exact GPT `cust` size (`871,366,656` bytes) — and updating the SHA-256 header/table checksums — fixes `Error 1` completely while letting you verify every single byte yourself.

*(If you want the same binary result automatically in seconds with zero Python required on Windows, see **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)**.)*

---

## 3. Requirements

| Tool | Purpose | Notes |
| :--- | :--- | :--- |
| **7-Zip** or **WinRAR** | Extract & replace `unsparse_super_empty.img` / `super_dummy.img` inside the ROM `.zip` | Store/normal update without corrupting `.zip` structure |
| **HxD** or **ImHex** | Free hex editor to locate and replace the 8-byte Little-Endian `cust` size | HxD official site: `mh-nexus.de/en/hxd/` |
| **Python 3.8+** | Recompute Google `LpMetadata` SHA-256 hashes cleanly | Only needed for this manual method (built-in `.ps1` patcher needs no Python) |

---

## 4. Before you start

> [!IMPORTANT]
> **MAKE A COPY OF YOUR ROM `.ZIP` FIRST!**
> Do not test manual hex edits directly on your only copy of the archive. Work on a duplicate (`ROM-copy.zip`).

> [!WARNING]
> **DO NOT FLASH AFTER HEX EDITING ALONE!**
> Google's `liblp` verifies two SHA-256 hashes inside every `LpMetadata` (`0PLA`) header. Skipping **Step 3 (SHA-256 recalculation)** causes:
> `Logical partition metadata has invalid checksum` in OrangeFox / TWRP.

---

## 5. Step-by-step instructions

### Step 1: Extract Metadata Files From the ROM ZIP
1. Open your copied ROM `.zip` in **7-Zip** (double-click, do **not** unpack the whole ROM).
2. Extract these files from the root of the archive into a working folder (e.g. `C:\tulip_manual\`):
   - `unsparse_super_empty.img` *(required)*
   - `super_dummy.img` *(if present in the archive root)*

### Step 2: Replace the 8-Byte Little-Endian `cust` Size in HxD
ARM64 / x86 hardware stores 64-bit unsigned integers in **Little-Endian** byte order (least-significant byte first):

| Target Device | Decimal Size (`cust`) | Hex Value | 8-Byte Little-Endian Sequence |
| :--- | :--- | :--- | :--- |
| **`whyred` (Original)** | `872,415,232` bytes | `0x34000000` | `00 00 00 34 00 00 00 00` |
| **`tulip` (Fixed)** | `871,366,656` bytes | `0x33F00000` | `00 00 F0 33 00 00 00 00` |

1. Open `unsparse_super_empty.img` in **HxD**.
2. Press **Ctrl + F** -> switch to the **Hex-values** tab.
3. Search for:
   ```text
   00 00 00 34 00 00 00 00
   ```
4. Replace every matching `cust` device-size occurrence (press **F3** to check all metadata slots!) with:
   ```text
   00 00 F0 33 00 00 00 00
   ```
5. Save and close `unsparse_super_empty.img`.
6. Repeat steps 1–5 for **`super_dummy.img`** if your ROM has it (it typically contains **4 occurrences** across slots).

### Step 3: Recalculate `0PLA` (`LpMetadata`) SHA-256 Checksums
Create `fix_checksums.py` inside `C:\tulip_manual\` with this transparent script (no network calls, operates only on the two local `.img` files):

```python
import hashlib, os, struct

def recalculate_lpmeta_checksums(filepath):
    if not os.path.exists(filepath):
        return
    with open(filepath, "r+b") as f:
        raw = bytearray(f.read())

    updated = 0
    # Scan for Google LpMetadata header magic '0PLA' (0x414C5030)
    for pos in range(0, len(raw) - 80):
        if raw[pos:pos+4] == b"\x30\x50\x4c\x41":
            hdr_size = struct.unpack_from("<I", raw, pos + 8)[0]
            tbl_size = struct.unpack_from("<I", raw, pos + 44)[0]
            if pos + hdr_size + tbl_size > len(raw):
                continue

            # 1. Compute SHA-256 of the metadata tables block
            tbl_hash = hashlib.sha256(raw[pos + hdr_size : pos + hdr_size + tbl_size]).digest()
            raw[pos + 48 : pos + 80] = tbl_hash

            # 2. Zero header checksum field, then compute SHA-256 of header
            raw[pos + 12 : pos + 44] = b"\x00" * 32
            hdr_hash = hashlib.sha256(raw[pos : pos + hdr_size]).digest()
            raw[pos + 12 : pos + 44] = hdr_hash
            updated += 1

    with open(filepath, "wb") as f:
        f.write(raw)
    print(f"[OK] Updated {updated} LpMetadata header(s) in {filepath}")

recalculate_lpmeta_checksums("unsparse_super_empty.img")
recalculate_lpmeta_checksums("super_dummy.img")
```

Run it in your terminal from `C:\tulip_manual\`:
```bash
python fix_checksums.py
```

### Step 4: Pack Fixed Files Back Into the ROM ZIP
1. Open your copied ROM `.zip` in **7-Zip**.
2. Drag and drop your updated `unsparse_super_empty.img` (and `super_dummy.img` if edited) into the 7-Zip window and confirm replacement.
3. Close 7-Zip.
4. Right-click the ZIP -> **7-Zip -> Test archive** to verify integrity (`No errors`).

---

## 6. Expected result

- `fix_checksums.py` prints `[OK] Updated ... LpMetadata header(s)` for each `.img` file.
- `7-Zip -> Test archive` completes with **zero errors**.
- Flashing the modified ZIP in OrangeFox R11.1 proceeds past `update_dynamic_partitions` with **zero `Error 1`** and **zero checksum errors**.
- Next: follow **[Recovery Installation & F2FS Guide](RECOVERY_INSTALLATION.md)** (`Data` + `Cache` -> **F2FS** + `Format Data`).

---

## 7. Common mistakes

| Mistake | Result | Fix |
| :--- | :--- | :--- |
| Replacing only the first occurrence in HxD | Backup metadata slots stay `0x34000000` (`whyred`), failing in recovery | Press **F3** in HxD until no occurrences remain (4 slots in `super_dummy.img`) |
| Skipping Python SHA-256 recalculation | `Logical partition metadata has invalid checksum` | Always run `fix_checksums.py` after saving hex edits |
| Extracting the whole ROM `.zip` and re-zipping with wrong permissions | Corrupts symlinks / `update-binary` fails | Only drag/drop the 1–2 edited `.img` files back into the original `.zip` with **7-Zip** |
| Searching ASCII instead of Hex-values in HxD | Finds zero matches | Switch HxD search dialog to the **Hex-values** tab |

---

## 8. Troubleshooting

- **HxD finds zero matches for `00 00 00 34 00 00 00 00`:** That ROM may already be built for `tulip` (`00 00 F0 33 00 00 00 00`), or use a non-retrofit / non-dynamic layout. Verify by searching `00 00 F0 33 00 00 00 00` in HxD or running `patch_tulip_dynamic_rom.ps1 -WhatIf`.
- **Want byte-exact verification without manual HxD editing?** Run `.\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "YourROM.zip"` and compare its output hash/layout ([Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)).

---

## 9. Recovery / rollback

- Because you worked on a duplicate `.zip`, your untouched original ROM file stays intact.
- If a flashed build fails to boot after patching, enter OrangeFox (**Volume Up + Power**), flash a confirmed working `*-tulip-fixed.zip`, convert `Data`/`Cache` to **F2FS**, and run `Format Data` (`yes`).
- Full factory MIUI rollback steps are in **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)**.
