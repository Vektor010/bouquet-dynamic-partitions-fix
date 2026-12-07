# 🚨 Errors & Solutions Catalog (`tulip` Error 1, F2FS Bootloop, Recovery & Fastboot)

[🇷🇺 Русская версия](../ru/ERRORS_AND_SOLUTIONS.md) | [📚 Index](README.md) | [🏠 Home](../../README.md)

---

## 1. What is this?

A complete troubleshooting guide for every real-world error encountered when unlocking, flashing **OrangeFox / TWRP**, running Fastboot on Windows, or installing **Android 15–17 Dynamic Partition ROMs** on **Redmi Note 6 Pro (`tulip`)**.

---

## 2. Why do you need it?

Even a single missed step—like old Windows USB drivers, an unofficial OrangeFox R12 splash freeze, `ext4` encryption crashes, or `whyred`'s 1 MiB larger `cust` metadata—can stop a flash cold. Having the exact error message and verified fix prevents panic and dangerous `parted` mistakes.

---

## 3. Requirements

* Your exact error message (or Recovery / PowerShell output).
* Working **ADB / Fastboot** cable (black USB 2.0 port preferred) and this repository.

---

## 4. Before you start

> [!CAUTION]
> * **NEVER** use `parted` or `gdisk` to resize GPT partitions on `tulip`.
> * **NEVER** wipe **`Cust` (`/dev/block/mmcblk0p63`)**, **`Persist`**, or **`Modem` (`EFS`)** to fix an error.
> * **NEVER** select `clean all and lock` in MiFlash.

---

## 5. Step-by-Step Error Catalog & Verified Fixes

### Error 1: `Block device cust size is too small` (`update_dynamic_partitions` ERROR: 1)
```text
assert failed: update_dynamic_partitions(package_extract_file("dynamic_partitions_op_list"), package_extract_file("unsparse_super_empty.img"))
[liblp] Block device cust size is too small (expected 872415232, got 871366656)
Updater process ended with ERROR: 1
```
* **Why:** Unified `bouquet` ROM assumes Whyred's `872,415,232`-byte `cust` instead of Tulip's `871,366,656`-byte `cust`.
* **Fix:** Run [`scripts\patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) ([Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)) or edit the bytes + SHA-256 manually ([Manual Patch Guide](MANUAL_PATCH_GUIDE.md)).

### Error 2: Recovery Bootloop (Boots Logo 1–2 Min, Then Returns to Recovery)
* **Why:** Android `vold` on Linux `4.19` requires **`fscrypt v2`** attributes on `/data`; legacy `ext4` lacks them and triggers Rescue Party.
* **Fix:**
  1. In OrangeFox: `Menu ➔ Manage Partitions` ➔ **Data** ➔ `Change FS` ➔ **F2FS** ➔ Swipe.
  2. Repeat for **Cache** ➔ **F2FS**.
  3. Go to `Wipe ➔ Format Data` ➔ type `yes` ➔ `Reboot System`.

### Error 3: `Logical partition metadata has invalid checksum`
```text
[liblp] Logical partition metadata has invalid checksum
Updater process ended with ERROR: 1
```
* **Why:** `unsparse_super_empty.img` / `super_dummy.img` was hex-edited without recalculating `LpMetadataHeader` SHA-256 checksums.
* **Fix:** Re-patch the untouched original ZIP using [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) or run the SHA-256 script in [Manual Patch Guide](MANUAL_PATCH_GUIDE.md).

### Error 4: `Signature verification failed / error: 21`
* **Why:** Unofficial ROMs use public `test-keys` instead of Google private release keys.
* **Fix:** Non-fatal warning—tap **Install anyway** (`Yes`) in AOSP recovery or uncheck *Zip signature verification* in OrangeFox settings.

### Error 5: `fastboot devices` Empty, `< waiting for any device >`, or Driver `.bat` `Access is denied.`
* **Why:** Uninstalled Fastboot drivers, Windows script launched without Administrator rights (`ERROR: Access is denied.`), or USB 3.0 dropout on AMD Ryzen motherboards.
* **Fix:**
  1. Plug into a **black USB 2.0 port** on the back of your PC (or via a USB 2.0 hub).
  2. Right-click [`drivers\install_drivers.cmd`](../../drivers/README.md) (or any driver `.bat`) ➔ **Run as Administrator**.
  3. Force-reboot a stuck phone straight into Fastboot by holding **Volume Down + Power** for `10–15` seconds.

### Error 6: OrangeFox R12 Stuck on Logo / Encrypted `/sdcard` / `Fox Addons` `File doesn't exist!`
* **Symptoms:**
  1. Phone freezes on the OrangeFox splash logo after flashing an unofficial `R12.0` `.img`, OR
  2. Random folder names appear in `/sdcard` inside `OrangeFox R11.1`, OR
  3. Opening `Fox Addons ➔ Install Magisk` shows `File doesn't exist! Please reflash recovery using the installation zip.`
* **Why:** Unofficial R12 builds hang on some `tulip` devices; `R11.1` cannot auto-decrypt Android 17 `fscrypt v2` `/data`; and `Fox Addons` only works when installed from a full OrangeFox ZIP containing `/FFiles` (and ships outdated Magisk `24.3`).
* **Fix:**
  1. Flash a working dynamic **`OrangeFox R11.1+`** build (`fastboot flash recovery ...` + `fastboot boot ...`).
  2. Flash ROMs/root via **ADB Sideload** (`Menu ➔ ADB Sideload` then `adb sideload file.zip`), MicroSD card, or USB-OTG.
  3. To install Magisk, flash a current `Magisk*.zip` directly from **Install** (do **not** use `Fox Addons`).

---

## 6. Expected Result

Matching your symptom here resolves the block cleanly without risking GPT, EFS, or bootloader partitions.

---

## 7. Common Mistakes

* ❌ Repeatedly wiping `Cust` hoping Error 1 goes away (wiping does not change sector count).
* ❌ Double-clicking a driver `.bat` without Administrator privileges when modifying Windows USB settings.
* ❌ Using ancient `Magisk v20.4` ZIPs on Android 15–17.

---

## 8. Troubleshooting

If your phone still loops or won't enter recovery, hold **Volume Down + Power** for `10–15` seconds until Fastboot appears, check `fastboot devices`, and re-boot recovery via `fastboot boot recovery.img`.

---

## 9. Recovery / Rollback

Full disaster rollback via MiFlash (`clean all` only!) is documented in [Backup & Recovery](BACKUP_AND_RESTORE.md).
