[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Manual Binary Patch**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](MANUAL_PATCH_GUIDE.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/MANUAL_PATCH_GUIDE.md)

# 🛠️ Manual Binary Patch Guide (HxD + `0PLA` SHA-256)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Audience** | Maintainers and users who want to inspect every edited byte by hand |
| **Target Files** | `unsparse_super_empty.img` and `super_dummy.img` inside ROM `.zip` |
| **Tools Required** | **7-Zip** (or WinRAR), **HxD** / **ImHex** Hex Editor, **Python `3.8+`** |
| **Little-Endian Hex** | `00 00 00 34 00 00 00 00` (`whyred`) ➔ `00 00 F0 33 00 00 00 00` (`tulip`) |
| **Automated Alternative** | [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md) (no Python/HxD needed on Windows) |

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

We extract the tiny `liblp` metadata headers (`unsparse_super_empty.img` and `super_dummy.img`) from a `whyred` / `bouquet` ROM `.zip`, edit the 8-byte `cust` partition size directly inside **HxD**, recompute Google's **`0PLA` SHA-256** checksums, and update the archive in **7-Zip**.

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

These small `4–128 KB` `.img` files contain zero Android code — they are binary size blueprints (`LpMetadata`). In **Little-Endian** order (least-significant byte first):

| Target Device | Decimal Size (`cust`) | Hex Value | 8-Byte Little-Endian Sequence |
| :--- | :--- | :--- | :--- |
| **`whyred` (Original)** | `872,415,232` bytes | `0x34000000` | `00 00 00 34 00 00 00 00` |
| **`tulip` (Fixed)** | `871,366,656` bytes | `0x33F00000` | `00 00 F0 33 00 00 00 00` |

Google's `liblp` protects every `0PLA` metadata header with two **SHA-256** hashes (header + partition tables), so simply editing hex bytes without updating the hashes causes `Logical partition metadata has invalid checksum`.

---

<a id="need"></a>
## 📋 What You Will Need

* **7-Zip** (`7-zip.org`) to update `.img` entries inside the `.zip` without breaking permissions.
* **HxD** (`mh-nexus.de/en/hxd/`) or **ImHex** free hex editor.
* **Python `3.8+`** for the local `hashlib` SHA-256 checksum update script.
* A **backup copy** of your untouched ROM `.zip` (`ROM-copy.zip`).

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. Make a working duplicate of your `.zip` (`ROM-copy.zip`) and open it in **7-Zip** (do **not** unpack the whole archive).
2. Drag `unsparse_super_empty.img` (and `super_dummy.img`, if present) from the `.zip` root into `C:\tulip_manual\`.
3. Open `unsparse_super_empty.img` in **HxD** -> press **Ctrl + F** -> switch to **Hex-values** -> search for `00 00 00 34 00 00 00 00`.
4. Replace **every** matching `cust` block size entry (check all metadata slots with **F3**) with `00 00 F0 33 00 00 00 00`. Save and repeat for `super_dummy.img` (typically `4` occurrences).
5. Run `fix_checksums.py` (see script below) in `C:\tulip_manual\`.
6. Drag the updated `.img` files back into the open **7-Zip** window, overwrite existing entries, close 7-Zip, and click **7-Zip -> Test archive**.

> [!WARNING]
> **DO NOT FLASH BEFORE STEP 5!** Saving HxD edits without recalculating the `0PLA` SHA-256 hashes triggers `Logical partition metadata has invalid checksum` in Recovery.

---

<a id="commands"></a>
## 💻 Commands Explained

Save this transparent, offline-only script as `C:\tulip_manual\fix_checksums.py` to update both Google `LpMetadata` (`0PLA` / `0x414C5030`) SHA-256 hashes:

```python
import hashlib, os, struct

def recalculate_lpmeta_checksums(filepath):
    if not os.path.exists(filepath):
        return
    with open(filepath, "r+b") as f:
        raw = bytearray(f.read())

    updated = 0
    for pos in range(0, len(raw) - 80):
        if raw[pos:pos+4] == b"\x30\x50\x4c\x41":
            hdr_size = struct.unpack_from("<I", raw, pos + 8)[0]
            tbl_size = struct.unpack_from("<I", raw, pos + 44)[0]
            if pos + hdr_size + tbl_size > len(raw):
                continue
            tbl_hash = hashlib.sha256(raw[pos + hdr_size : pos + hdr_size + tbl_size]).digest()
            raw[pos + 48 : pos + 80] = tbl_hash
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

Run it from `C:\tulip_manual\`:

```bash
python fix_checksums.py
```

---

<a id="result"></a>
## 📸 Expected Result

* `fix_checksums.py` outputs `[OK] Updated ... LpMetadata header(s)` for each `.img`.
* **7-Zip -> Test archive** reports zero errors.
* OrangeFox/TWRP passes `update_dynamic_partitions` with zero `Error 1` and zero checksum errors.

---

<a id="verify"></a>
## ✅ How to Verify

You can cross-check your manually edited archive by running our automated script in dry-run `-WhatIf` mode (if you replaced every slot, it should confirm `No Whyred cust size (872415232) found`):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\tulip_manual\ROM-copy.zip" -WhatIf
```

---

<a id="rollback"></a>
## ↩️ Safe Rollback

Your original untouched `.zip` stays safe because you edited `ROM-copy.zip`. If you ever get a recovery checksum error, delete `ROM-copy.zip` and patch the clean original with [Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md).

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Changing only the first hex match:** Backup metadata slots still hold `0x34000000` (`4` occurrences in `super_dummy.img`). Press **F3** in HxD until none remain.
* **Searching ASCII instead of Hex-values in HxD:** Always switch to the **Hex-values** tab.
* **Unpacking and re-zipping the entire ROM folder:** Corrupts symlinks and breaks `update-binary`. Always drag/drop edited `.img` files straight into the existing `.zip` using **7-Zip**.

---

⬅️ **Previous:** [Automated Patcher](AUTOMATIC_PATCH_GUIDE.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Recovery & F2FS Guide](RECOVERY_INSTALLATION.md)
