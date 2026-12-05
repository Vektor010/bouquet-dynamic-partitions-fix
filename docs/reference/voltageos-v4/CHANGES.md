# Changes Identified: VoltageOS v3 vs VoltageOS v4 (`tulip`)

**Device:** Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636)  
**Comparison Scope:** Exact binary SHA-256 comparison of ZIP container entries (`VoltageOS-6.0-tulip-PORT-v3.zip` vs `VoltageOS-6.0-tulip-PORT-v4.zip`) and mounted filesystem hashes (`v3` on-device baseline in `v3_exact_sha256.txt` / original v3 backups vs mounted `v4` partitions in `v4_exact_sha256.txt`, `3,564` regular files across `/system`, `/product`, `/system_ext`).

> **Integrity Note:** Only changes empirically confirmed by ZIP entry hashes, mounted ext4 file SHA-256 hashes, timestamps, permissions, and property diffs are listed below.

---

## 1. Archive & Dynamic Partition Metadata Changes (`ZIP` Container Level)

Source: [`v4_integrity_and_sha256_vs_v3.txt`](v4_integrity_and_sha256_vs_v3.txt), [`v3_vs_v4_entries.txt`](v3_vs_v4_entries.txt).

| ZIP Entry | v3 Length | v4 Length | v3 vs v4 Status | Verified Technical Change |
|---|---:|---:|---|---|
| `VoltageOS-6.0-tulip-PORT-v4.zip` | `1512660653` | `1512660661` | **Modified (+8 B)** | v4 SHA-256: `A48874C46F1DF5514D528D30BF1A326E0D650EE44EB94BE8FE14BAFB5957E20C` |
| `super_dummy.img` | `209572` | `209572` | **Modified** | `v3` (`41FA3823...`) -> `v4` (`077528A0...`): Replaced `whyred_cust` partition entry (`872415232` bytes in v3) with `tulip_cust` (`4` occurrences of `tulip_cust`, `0` occurrences of `whyred_cust` in sparse header/metadata). Allows direct flashing on `tulip` without custom scripts. |
| `unsparse_super_empty.img` | `4772` | `4772` | **Modified** | `v3` (`C1F12657...`) -> `v4` (`98F60C2C...`): Updated raw super empty metadata from `whyred_cust` (`0` in v4) to `tulip_cust` (`1` in v4). |
| `system.new.dat.br` | `611300346` | `611300344` | **Modified (-2 B)** | Repacked at `2026-12-05 09:36:21 UTC` (`14:36:21 +05:00`). Contains updated `/system/build.prop`. |
| `product.new.dat.br` | `307123485` | `307123491` | **Modified (+6 B)** | Repacked at `2026-12-05 09:36:21 UTC`. Contains updated `/product/etc/build.prop`. |
| `system_ext.new.dat.br` | `308362551` | `308362551` | **Modified (same len)** | `v3` (`7E2270EB...`) -> `v4` (`0886B16F...`): Repacked at `2026-12-05 09:36:21 UTC`. Contains updated `/system_ext/etc/build.prop`. |
| `boot.img` | `36368384` | `36368384` | **UNCHANGED** | Identical SHA-256 (`DA7C1CFC48662C52B273F7C5B0ED49875BEBE7254EB723E1040FE7487E58BE03`). Kernel (`4.19.325-cip136-st20-SouthWest-NG-0.23.0`), DTB/DTBO, and ramdisk are 100% identical to v3. |
| `vendor.new.dat.br` | Identical | Identical | **UNCHANGED** | Identical SHA-256 to v3. No changes to vendor HALs, `init.device.rc`, `init.qcom.power.rc`, `powerhint*.json`, audio configs, or camera blobs. |
| `odm.new.dat.br` | Identical | Identical | **UNCHANGED** | Identical SHA-256 to v3. |
| All other 18 ZIP entries (`META-INF/*`, `*.transfer.list`, `*.patch.dat`, `dynamic_partitions_op_list`, `flash_super_dummy.sh`, `install/*`) | Identical | Identical | **UNCHANGED** | Identical SHA-256 hashes between v3 and v4. |

---

## 2. Mounted Filesystem Comparison (`/system`, `/product`, `/system_ext`, `/vendor`, `/odm`)

Source: [`v3_vs_v4_file_diffs.txt`](v3_vs_v4_file_diffs.txt), [`v4_system_build.prop`](v4_system_build.prop), [`v4_product_build.prop`](v4_product_build.prop), [`v4_system_ext_build.prop`](v4_system_ext_build.prop).

### 2.1 Comparison Against Locally-Patched Running v3 (`v3_exact_sha256.txt` -> `v4_exact_sha256.txt`)
- Total files hashed: **`3,564` files** across `/system`, `/product`, `/system_ext`.
- **Content hash differences vs our locally-patched v3 baseline:** **`0` file content differences**. The three `build.prop` files shipped inside `VoltageOS-6.0-tulip-PORT-v4.zip` have byte-for-byte identical SHA-256 digests (`d0eaee49...`, `168ea25b...`, `8b7370a3...`) to the patched `v3` properties already on the test device, differing only in **mtime (`2026-12-05 09:36:21 UTC`)** and **POSIX mode (`0600` instead of `0644`)**.

### 2.2 Comparison Against Original Unmodified v3 Release
Comparing `v4` (`VoltageOS-6.0-tulip-PORT-v4.zip`) against the original unmodified `v3` image backups (`voltageos_sys_build.prop.bak`, `9808 B`; `voltageos_prod_build.prop.bak`, `3951 B`):

1. **`/system/build.prop`** (`9808 B` -> `9322 B`, SHA-256 `d0eaee49b47e4ea24b1b1bc79933bdb2939230e9a6ab6eb63da15ea387c8d343`):
   - **Fixed Keymaster/Gatekeeper OS Patch Level mismatch:** `ro.build.version.security_patch=2026-08-01` -> **`2026-11-01`** (matches `boot.img` header `OS_PATCH_LEVEL=2026-11`, resolving the Keymaster `@3.0` `-38 Configure failed` bootloop on unmodified install).
   - **Device prop section replaced:** Replaced `# from device/xiaomi/whyred/properties/system.prop` and `# from device/xiaomi/miuicamera-whyred/system.prop` block with `# from device/xiaomi/tulip/properties/system.prop` header (note: lines previously under those `whyred` / `miuicamera-whyred` blocks were removed: `persist.vendor.camera.privapp.list=com.android.camera`, `ro.miui.notch=1`, `sys.brightness.disable_gamma_conversion=true`, `camera.aux.packagelist=...`, `vendor.camera.aux.packagelist=...`, and `ro.appcompat_override.ro.boot.verifiedbootstate=green`).
   - **Enabled engineering/ADB debugging props:**
     - `ro.debuggable=0` -> **`ro.debuggable=1`**
     - `ro.adb.secure=1` -> **`ro.adb.secure=0`**
     - Added `persist.sys.usb.config=adb`
   - **Side effect introduced:** File permissions changed from `0644` (`-rw-r--r--`) to **`0600` (`-rw------- 1 root root`)**.

2. **`/product/etc/build.prop`** (`3951 B` -> `3767 B`, SHA-256 `168ea25b66d72f31099ad246cd50c7a8012f03ff62dd8e7d06759516770d766b`):
   - **Fixed Security Patch Level:** `ro.build.version.security_patch=2026-08-01` -> **`2026-11-01`**.
   - **Header/props cleanup:** Replaced `# from device/xiaomi/whyred/properties/product.prop` and `# from device/xiaomi/miuicamera-whyred/product.prop` (`ro.com.google.lens.oem_camera_package=com.android.camera`) with `# from device/xiaomi/tulip/properties/product.prop`.
   - **Side effect introduced:** File permissions changed from `0644` to **`0600` (`-rw------- 1 root root`)**.

3. **`/system_ext/etc/build.prop`** (`1192 B`, SHA-256 `8b7370a3cbb2dcc3b08196d34a4e394fcc48f3b2aa2340e0f0cfaae998fedfc5`):
   - Sets `persist.sys.usb.config=adb` and `ro.adb.secure=0` under `PRODUCT_SYSTEM_EXT_PROPERTIES`.
   - **Permissions:** **`0600` (`-rw------- 1 root root`)**, mtime `2026-12-05 09:36:21 UTC`.

---

## 3. Issues Resolved vs Unresolved in v4

### Resolved in v4 (vs unmodified v3)
- **Flashing Failure (`whyred_cust` in super metadata):** **FIXED.** Unmodified `VoltageOS-6.0-tulip-PORT-v4.zip` sideloaded cleanly (`script succeeded: result was [1.000000]`) in OrangeFox R11.1 (`179 s`) with `tulip_cust` in `super_dummy.img` / `unsparse_super_empty.img`.
- **Keymaster `@3.0` `-38` Boot Failure (`security_patch` mismatch):** **FIXED.** Unmodified v4 booted directly on first attempt in **`41.33 s`** (and **`44.51 s`** on Reboot #2) with `SELinux Enforcing` and working `gatekeeper`/`keymaster-3-0`/`keystore2`.

### Remaining Unchanged or Newly Introduced in v4
- **All `boot.img` (kernel/DTB/ramdisk) and `vendor` / `odm` issues from v3 remain untouched**, including:
  - PowerHAL (`powerhint_636.json`) boot-order race (`late-fs` vs `on boot`), causing `PowerHAL` to load SDM660 `powerhint.json`.
  - Missing `Thermal HAL` (`android.hardware.thermal`).
  - `init.qcom.power.rc` tuning `/sys/block/sda` (non-existent) instead of `/sys/block/mmcblk0`.
  - `bouquet` / `whyred` leftover product/vendor identifiers and `whyred` camera chromatix blobs.
  - Missing Camera app APK in launcher (only `Aperture__infinity_bouquet__auto_generated_rro_vendor.apk` overlay present).
  - Kernel battery profile `3000mah` mismatch, `slpi` load fail, thermal zone `-22` bindings, `bpf_jit` opcode `f1`, and `SELinux` AVC denials.
- **Permission regression on repacked prop files:** `/system/build.prop` and `/product/etc/build.prop` now have **`0600`** permissions (`Permission denied` for non-root UIDs).
- **Release hygiene issue:** `ro.debuggable=1`, `ro.adb.secure=0`, and `persist.sys.usb.config=adb` are enabled in production `build.prop`.
