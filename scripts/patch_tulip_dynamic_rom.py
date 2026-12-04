#!/usr/bin/env python3
"""
Tool: patch_tulip_dynamic_rom.py
Description: Automatically patches retrofitted dynamic partition ROMs for Xiaomi Redmi Note 6 Pro (Tulip).
Fixes the classic 'assert failed: update_dynamic_partitions' (Error 1) caused by Whyred/Tulip cust size mismatch.
"""

import os
import sys
import shutil
import struct
import hashlib
import subprocess
import zipfile

WHYRED_CUST_SIZE = 872415232  # 0x34000000 (832 MiB)
TULIP_CUST_SIZE = 871366656   # 0x33F00000 (830.8 MiB)
LP_HEADER_MAGIC = 0x414C5030  # "0PLA" little-endian


def find_seven_zip():
    candidates = [
        shutil.which("7z"),
        r"C:\Program Files\7-Zip\7z.exe",
        r"C:\Program Files (x86)\7-Zip\7z.exe",
    ]
    for path in candidates:
        if path and os.path.exists(path):
            return path
    return None


def patch_lpmeta_buffer(raw: bytearray, name: str) -> bytearray:
    """Replace Whyred cust block device size with Tulip cust size and recalculate LpMetadata SHA-256."""
    patched_count = 0
    for i in range(len(raw) - 7):
        val = struct.unpack_from("<Q", raw, i)[0]
        if val == WHYRED_CUST_SIZE:
            context = raw[max(0, i - 32):min(len(raw), i + 44)]
            if b"cust" in context:
                struct.pack_into("<Q", raw, i, TULIP_CUST_SIZE)
                patched_count += 1

    # Fallback if metadata layout places 'cust' name outside the 76-byte local slice
    if patched_count == 0:
        for i in range(len(raw) - 7):
            if struct.unpack_from("<Q", raw, i)[0] == WHYRED_CUST_SIZE:
                struct.pack_into("<Q", raw, i, TULIP_CUST_SIZE)
                patched_count += 1

    if patched_count > 0:
        print(f"[{name}] Replaced {patched_count} instance(s) of Whyred cust size ({WHYRED_CUST_SIZE} -> {TULIP_CUST_SIZE})")
    else:
        print(f"[{name}] [!] Warning: No instances of Whyred cust size ({WHYRED_CUST_SIZE}) found. File may already be patched or use non-standard sizes.")

    headers = []
    for i in range(len(raw) - 4):
        if struct.unpack_from("<I", raw, i)[0] == LP_HEADER_MAGIC:
            headers.append(i)

    print(f"[{name}] Found {len(headers)} LpMetadata header(s) to re-checksum")
    for hdr_offset in headers:
        if hdr_offset + 80 > len(raw):
            continue
        _magic, _major, _minor, hdr_size = struct.unpack_from("<IHH I", raw, hdr_offset)
        if hdr_size < 80 or hdr_offset + hdr_size > len(raw):
            continue
        tables_size = struct.unpack_from("<I", raw, hdr_offset + 44)[0]
        tables_offset = hdr_offset + hdr_size
        if tables_offset + tables_size > len(raw):
            continue

        new_tables_checksum = hashlib.sha256(raw[tables_offset:tables_offset + tables_size]).digest()
        raw[hdr_offset + 48:hdr_offset + 80] = new_tables_checksum

        raw[hdr_offset + 12:hdr_offset + 44] = b"\x00" * 32
        new_hdr_checksum = hashlib.sha256(raw[hdr_offset:hdr_offset + hdr_size]).digest()
        raw[hdr_offset + 12:hdr_offset + 44] = new_hdr_checksum

    return raw


def _rewrite_zip_without_duplicates(src_zip: str, out_zip: str, work_dir: str, updated_entries: list):
    """Rebuild ZIP cleanly without duplicate entries when 7-Zip is unavailable."""
    updated_set = set(updated_entries)
    tmp_out = out_zip + ".tmp"
    with zipfile.ZipFile(src_zip, "r") as zin, zipfile.ZipFile(tmp_out, "w", allowZip64=True) as zout:
        for info in zin.infolist():
            if info.filename in updated_set:
                continue
            data = zin.read(info.filename)
            zout.writestr(info, data)
        for rel_name in updated_entries:
            local_file = os.path.join(work_dir, rel_name)
            zout.write(local_file, rel_name, compress_type=zipfile.ZIP_STORED)
    os.replace(tmp_out, out_zip)


def patch_rom(zip_path: str, out_path: str = None, force: bool = False):
    if not os.path.exists(zip_path):
        print(f"[-] Error: File not found: {zip_path}")
        sys.exit(1)

    if not out_path:
        base, ext = os.path.splitext(zip_path)
        out_path = f"{base}-tulip-fixed{ext}"

    if os.path.abspath(zip_path) == os.path.abspath(out_path) and not force:
        print("[-] Error: Output path cannot match input path without --force flag. Preserving original archive.")
        sys.exit(1)

    print(f"[*] Input ROM:  {zip_path}")
    print(f"[*] Output ROM: {out_path}")

    work_dir = os.path.join(os.path.dirname(os.path.abspath(out_path)), "_tulip_patch_tmp")
    if os.path.exists(work_dir):
        shutil.rmtree(work_dir)
    os.makedirs(work_dir, exist_ok=True)

    newly_created_out = False
    try:
        target_basenames = {"unsparse_super_empty.img", "super_dummy.img"}
        extracted_files = []

        print("[*] Extracting dynamic partition metadata from zip...")
        with zipfile.ZipFile(zip_path, "r") as zf:
            for member in zf.namelist():
                if os.path.basename(member) in target_basenames and not member.endswith("/"):
                    zf.extract(member, work_dir)
                    extracted_files.append(member)
                    print(f"    -> Extracted: {member}")

        if not extracted_files:
            print("[-] Error: Neither unsparse_super_empty.img nor super_dummy.img found! Not a retrofitted dynamic ROM.")
            sys.exit(1)

        for rel_name in extracted_files:
            fpath = os.path.join(work_dir, rel_name)
            with open(fpath, "rb") as f:
                raw = bytearray(f.read())
            patched_raw = patch_lpmeta_buffer(raw, rel_name)
            with open(fpath, "wb") as f:
                f.write(patched_raw)

        seven_zip = find_seven_zip()
        if seven_zip:
            if os.path.abspath(zip_path) != os.path.abspath(out_path):
                print(f"[*] Creating copy of ROM archive: {out_path}...")
                shutil.copy2(zip_path, out_path)
                newly_created_out = True
            print(f"[*] Updating archive via 7-Zip ({seven_zip})...")
            subprocess.run(
                [seven_zip, "a", "-mx=0", os.path.abspath(out_path)] + extracted_files,
                cwd=work_dir,
                check=True,
                stdout=subprocess.DEVNULL,
            )
        else:
            print("[*] 7-Zip not found. Rebuilding clean ZIP archive via Python zipfile...")
            newly_created_out = os.path.abspath(zip_path) != os.path.abspath(out_path)
            _rewrite_zip_without_duplicates(zip_path, out_path, work_dir, extracted_files)

        print("[*] Verifying output ZIP archive integrity and CRC32 checksums...")
        with zipfile.ZipFile(out_path, "r") as zf_verify:
            corrupted_file = zf_verify.testzip()
            if corrupted_file is not None:
                raise RuntimeError(f"Patched ZIP archive corrupted! First bad file: {corrupted_file}")
            print("    -> Archive CRC32/structure verified successfully. No corruption detected.")

        print(f"\n[+] SUCCESS! Patched ROM generated:")
        print(f"    File: {out_path}")
        print(f"    Size: {os.path.getsize(out_path):,} bytes")
        print("\n[i] Now sideload or flash this zip in OrangeFox / TWRP without Error 1!")

    except Exception:
        if newly_created_out and os.path.exists(out_path):
            try:
                os.remove(out_path)
            except OSError:
                pass
        raise
    finally:
        shutil.rmtree(work_dir, ignore_errors=True)


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description="Patch retrofitted dynamic partition ROMs for Xiaomi Redmi Note 6 Pro (Tulip).")
    parser.add_argument("zip_path", help="Path to input ROM zip archive")
    parser.add_argument("out_path", nargs="?", default=None, help="Path to output fixed zip archive (optional)")
    parser.add_argument("--force", action="store_true", help="Allow in-place overwrite of original file")
    args = parser.parse_args()

    patch_rom(args.zip_path, args.out_path, force=args.force)
