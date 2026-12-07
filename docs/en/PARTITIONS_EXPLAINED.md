# GPT Partitions, `cust` Size & Retrofit Dynamic Partitions Explained

[Русская версия](../ru/PARTITIONS_EXPLAINED.md) | [Docs Index](README.md) | [Main README](../../README.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip`) vs Redmi Note 5 Pro (`whyred`)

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

This guide explains **how storage works inside your Redmi Note 6 Pro (`tulip`)** without assuming any prior knowledge of Android partitions, GPT, Retrofit Dynamic Partitions, or F2FS.

| Concept | Beginner Explanation |
| :--- | :--- |
| **GPT (GUID Partition Table)** | Your phone's `eMMC 5.1` flash chip (`mmcblk0`) is permanently divided into physical rooms called **partitions** (just like `C:` and `D:` on a PC, except stored in the hardware GPT table): `boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`. |
| **`cust` partition (`/dev/block/mmcblk0p63`)** | In factory MIUI from 2018, `cust` held regional carrier settings. In modern Android 15–17 Custom ROMs, it is repurposed as storage space for the system. |
| **Dynamic Partitions (`super`)** | Starting in Android 10, Google merged `system`, `vendor`, `product`, and `system_ext` into one expandable container (`super`) so each sub-partition can resize flexibly. |
| **Retrofit Dynamic Partitions** | Because 2018 phones like `tulip` and `whyred` have **no hardware `super` partition**, Custom ROMs virtually combine physical `system` + unused `cust` into one logical pool named **`qti_dynamic_partitions`** using Google's `dm-linear` kernel driver. |
| **`unsparse_super_empty.img` / `super_dummy.img`** | Small binary configuration headers (`liblp` / `0PLA` format) inside the ROM `.zip`. They tell Android Recovery the exact byte sizes of physical `system` and `cust` blocks. |
| **F2FS (`fscrypt v2`)** | Flash-Friendly File System for `/data` and `/cache`. Modern Android 15–17 trees use it together with File-Based Encryption (`fscrypt v2`). |

```text
Physical eMMC Partitions (mmcblk0 on tulip):
[ ... | system (physical) | vendor | cust (p63: 871,366,656 B) | userdata ... ]
              │                                    │
              └─────────────────┬──────────────────┘
                                ▼
Virtual Pool: "qti_dynamic_partitions" (Retrofit Super ~6.2 GB max on Infinity X 4.3)
┌────────────────┬───────────────┬───────────────┬────────────────┐
│ /system (dyn.) │ /vendor (dyn) │ /product (dyn)│ /system_ext    │
└────────────────┴───────────────┴───────────────┴────────────────┘
```

---

## 2. Why do you need it?

Because Redmi Note 6 Pro (`tulip`) and Redmi Note 5 Pro (`whyred`) share the same Snapdragon 636 processor (`SDM636`), developers often share a unified device tree or port ROMs directly from `whyred`. However, their factory GPT partition tables differ by **1 MiB** on `cust`:

| Property | Redmi Note 5 Pro (`whyred`) | Redmi Note 6 Pro (`tulip`) |
| :--- | :--- | :--- |
| **`cust` GPT Size (Decimal)** | `872,415,232` bytes | `871,366,656` bytes |
| **`cust` Size (MiB)** | `832.0 MiB` | `830.8 MiB` |
| **Hex (`uint64_t`)** | `0x34000000` | `0x33F00000` |
| **Difference** | Baseline | **`-1,048,576` bytes (`-1 MiB`) smaller** |

When recovery runs `update_dynamic_partitions`, it queries the Linux kernel via `ioctl(BLKGETSIZE64)` for `/dev/block/mmcblk0p63` (`cust`).
- Kernel replies: **`871,366,656` bytes** (`tulip` hardware limit).
- Unpatched `whyred` metadata asks for: **`872,415,232` bytes**.
- Recovery immediately aborts: **`Block device cust size (871366656) is too small` -> `ERROR: 1`**.

---

## 3. Requirements

To inspect partitions safely yourself (optional, read-only), you only need:
- Your phone booted into **OrangeFox / Android** with USB Debugging enabled, OR a root/recovery ADB shell.
- `adb` installed on your PC (`winget install Google.PlatformTools`).

---

## 4. Before you start

> [!CAUTION]
> **NEVER WIPE OR FORMAT `cust` (`/dev/block/mmcblk0p63`)!**
> In Retrofit Dynamic Partitions, `cust` is actively bound to `qti_dynamic_partitions`. Also **NEVER wipe `Persist` or `Modem`**, and never modify raw GPT partition tables manually.

> [!NOTE]
> **Why wiping/formatting `cust` NEVER fixes `Error 1`:**
> Formatting creates an empty filesystem *inside* a partition — it **cannot resize** GPT boundaries on your `eMMC` chip. The only safe fix is adjusting the ROM's `unsparse_super_empty.img` / `super_dummy.img` metadata to match `tulip`'s `871,366,656` bytes.

---

## 5. Step-by-step instructions

### Step 1: Read Your Phone's Real Partition Sizes (Read-Only Check)
If you want to verify `tulip`'s `cust` size and retrofit group on your own device via ADB in Recovery or rooted Android:

```powershell
# Reads block size of cust (mmcblk0p63) in bytes (read-only)
adb shell blockdev --getsize64 /dev/block/by-name/cust
# Expected on tulip: 871366656

# Lists logical partitions inside retrofit super (when dynamic partitions are active)
adb shell lpdump
```

*What this does:* `blockdev --getsize64` asks the Linux kernel how many bytes `/dev/block/by-name/cust` physically contains without touching any data. `lpdump` displays the active `qti_dynamic_partitions` layout (e.g., max size `6,236,930,048` bytes on Project Infinity-X v4.3).

### Step 2: Match the ROM Metadata to Your Hardware
Instead of risking your phone's GPT partition table, patch the ROM `.zip` on your PC with **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** so the installer accepts `871,366,656` bytes cleanly.

---

## 6. Expected result

- `blockdev --getsize64 /dev/block/by-name/cust` returns **`871366656`** on `tulip`.
- Flashing a ROM whose `unsparse_super_empty.img` matches `871,366,656` bytes mounts `qti_dynamic_partitions` (`system`, `vendor`, `product`, `system_ext`) cleanly with zero size errors.

---

## 7. Common mistakes

| Myth / Mistake | Technical Reality | Safe Action |
| :--- | :--- | :--- |
| *"Wipe Cust in OrangeFox to free space for Error 1"* | Wiping `Cust` does not change its `871,366,656`-byte GPT boundary; it only risks breaking retrofit metadata | Leave `Cust` untouched; patch the ROM `.zip` instead |
| *"Use TWRP resize partition tool to add 1 MB to Cust"* | Adding 1 MB to GPT shifts adjacent offsets and can corrupt your eMMC partition table or brick the phone | Never edit GPT manually; update `unsparse_super_empty.img` in the `.zip` |
| *"Skip F2FS conversion because Android 9 used ext4"* | Modern Android 15–17 `tulip` ROMs specify `f2fs` + `fscrypt v2` in `fstab` | Always set `Data` + `Cache` -> **F2FS** and run `Format Data` (`yes`) |

---

## 8. Troubleshooting

- **`blockdev` returns `871366656` yet ROM still throws `Error 1`:** Either the ROM was **not patched**, `super_dummy.img` still contains `0x34000000` in backup slots, or your recovery build is too old for Retrofit Dynamic Partitions. Re-run `scripts\patch_tulip_dynamic_rom.ps1` and check **[Errors & Solutions](ERRORS_AND_SOLUTIONS.md)**.
- **Want raw `Tulip` partition & `lpdump` reference logs?** See **[VoltageOS v11 vs Infinity X v4.3 Developer Report](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)**.

---

## 9. Recovery / rollback

- If retrofit partitions ever get into a bad state, flashing any known-good `*-tulip-fixed.zip` with OrangeFox R11.1 + `Format Data` (`yes`) rebuilds `qti_dynamic_partitions` cleanly.
- To restore pure stock non-retrofit partitions (original MIUI layout), run **MiFlash Tool** with **`clean all`** (`flash_all.bat` ONLY) per **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)**.
