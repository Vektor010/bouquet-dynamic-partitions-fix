# 📱 Device & ROM Compatibility (`tulip` vs `whyred`, Android 15–17)

[🇷🇺 Русская версия](../ru/DEVICE_COMPATIBILITY.md) | [📚 Index](README.md) | [🏠 Home](../../README.md)

---

## 1. What is this?

Technical compatibility reference for the **Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`)**, explaining **Tulip vs Whyred** hardware/partition differences and which Android 15, 16, and 17 Custom ROMs have been verified.

---

## 2. Why do you need it?

Because `tulip` and **Redmi Note 5 Pro (`whyred`)** share the Snapdragon 636 platform, many developers build unified **`bouquet`** ROMs. Knowing exact partition differences (`cust` `830.8 MiB` vs `832 MiB`) and verified ROM/kernel statuses prevents `Error 1`, F2FS bootloops, and soft-bricks from flashing incompatible devices (`lavender`, `violet`).

---

## 3. Requirements & Hardware Comparison (`Tulip vs Whyred`)

| Specification | Redmi Note 6 Pro (`tulip`) | Redmi Note 5 Pro (`whyred`) |
| :--- | :--- | :--- |
| **Codename(s)** | `tulip`, `twolip` | `whyred` |
| **SoC / CPU** | Qualcomm Snapdragon 636 (`SDM636`, 8x Kryo 260) | Qualcomm Snapdragon 636 (`SDM636`, 8x Kryo 260) |
| **GPU** | Qualcomm Adreno 509 | Qualcomm Adreno 509 |
| **RAM / eMMC** | `3 / 4 / 6 GB` RAM • `32 / 64 GB` eMMC 5.1 | `3 / 4 / 6 GB` RAM • `32 / 64 GB` eMMC 5.1 |
| **Slots / Anti-Rollback** | `A-only` (non-A/B) • `ARB 4` | `A-only` (non-A/B) • `ARB 4` |
| **Physical `cust` Partition Size** | **`871,366,656` bytes** (`0x33F00000`, `830.8 MiB`) | **`872,415,232` bytes** (`0x34000000`, `832.0 MiB`) |
| **Size Delta** | **`1,048,576` bytes (`1 MiB`) smaller** | Baseline assumed by many `bouquet` ROMs |
| **Unified Target Name** | `bouquet` | `bouquet` |

---

## 4. Before you start (The Unified `bouquet` Trap)

1. Maintainers compile one `bouquet` ZIP to cover both `whyred` and `tulip`.
2. If the build sets `cust` to `whyred`'s `872,415,232` bytes inside `unsparse_super_empty.img` / `super_dummy.img`, flashing on `tulip` fails `ioctl(BLKGETSIZE64)` with **`Error 1: Block device cust size is too small`**.
3. If the build targets `tulip_cust` properly (or uses `6,236,930,048`-byte dynamic limits fitting `system` + `vendor` + `cust`), it flashes without Error 1—but **F2FS** on `/data` and `/cache` is still mandatory for Linux `4.19` `fscrypt v2` ROMs.

---

## 5. Step-by-Step Compatibility Check

### A. Verified ROM Matrix (Strictly Separated by Evidence)

| Custom ROM | Android | Kernel Tested | Verification Status on `tulip` | Patch Needed? | F2FS Needed? |
| :--- | :---: | :--- | :--- | :---: | :---: |
| **VoltageOS 6.0 (`v4`, `v7`, `v11`)** | `17` | `4.19` (`SanKernel 1.2.1` & `SouthWest-NG`) | ✅ **Hardware-Verified** (full logs, UI, thermal, IR audit on `4/64 GB` unit) | Check `Error 1` if unified | **Mandatory** |
| **Project Infinity-X v4.2** | `17` | `4.19` (`SouthWest-NG`) | ✅ **Hardware-Verified** (full partition, F2FS, UI & ZRAM benchmark in repo) | Yes (if `872415232` `cust`) | **Mandatory** |
| **Project Infinity-X v4.3 (Dec 7 Vanilla)** | `17` | `4.19.325` (`SouthWest-NG 0.23.0`) | ✅ **Hardware-Verified** (full UI `1.0x`/`0.5x`, 7-app RAM, `60s` thermal, camera/video audit) | No (`6,236,930,048` B metadata fits) | **Mandatory** |
| **Other `bouquet`/`whyred` Retrofit ROMs** (`EvolutionX`, `LineageOS`, `crDroid`) | `15–17` | `4.19` | ⚠️ **Pattern-Compatible Only** *(not hardware-benchmarked in this repo)* | If `Error 1` occurs | **Mandatory** (`fscrypt v2`) |
| **Legacy Non-Dynamic ROMs** (`MIUI` / older AOSP) | `9–13` | `4.4` | ⚠️ **Legacy Non-Dynamic** | No | `ext4` supported |

### B. Incompatible Hardware (Never Flash These)
* ❌ **Redmi Note 7 (`lavender`)** — Snapdragon 660, different cameras/display/partitions.
* ❌ **Redmi Note 7 Pro (`violet`)** — Snapdragon 675 (`SM6150`), Adreno 612, non-retrofit partitions.
* ❌ **Redmi Note 5A (`ugglite` / `ugg`)** or any **MediaTek** Redmi device.

---

## 6. Expected Result

Matching your exact `tulip` device against this matrix guarantees you pick a compatible `4.19` dynamic ROM, patch only when needed, and configure `F2FS` cleanly.

---

## 7. Common Mistakes

* ❌ Trying to flash a **Redmi Note 7 Pro (`violet`)** or **`lavender`** ZIP onto `tulip`.
* ❌ Assuming every `bouquet` ROM behaves identically without checking whether `unsparse_super_empty.img` uses `whyred` (`872,415,232`) or `tulip` (`871,366,656`) metadata.

---

## 8. Troubleshooting

* **Still seeing `Error 1`?** Check [Automated Patcher](AUTOMATIC_PATCH_GUIDE.md).
* **Want to port a `whyred` ROM cleanly?** See [Beginner Porting Guide](PORTING_TO_V7_BEGINNER_GUIDE.md) and [Android 17 Fix Pack](../../patches/tulip-a17-v11-fixes/README.md).

---

## 9. Recovery / Rollback

If an incompatible ROM fails to boot or soft-bricks system partitions, reboot to OrangeFox (`Volume Up + Power`) or Fastboot (`Volume Down + Power`) and restore your backup or flash stock MIUI via `clean all` ([Backup & Recovery](BACKUP_AND_RESTORE.md)).
