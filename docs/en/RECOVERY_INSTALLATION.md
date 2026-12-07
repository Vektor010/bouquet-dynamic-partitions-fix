# Recovery Installation & F2FS Flashing Guide (OrangeFox / TWRP)

[Русская версия](../ru/RECOVERY_INSTALLATION.md) | [Docs Index](README.md) | [Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)

**Target device:** Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, Snapdragon 636, `A-only`, `ARB 4`)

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

This guide explains two essential phases in beginner-friendly detail:
1. **Installing a Custom Recovery (`OrangeFox` or `TWRP`)** onto Redmi Note 6 Pro (`tulip`) from your PC using **Fastboot**.
2. **Flashing your patched Custom ROM `.zip`** and formatting `Data` and `Cache` to **F2FS** so Android 15, 16, or 17 boots cleanly instead of looping back into Recovery.

If you are new to these tools:
- **Fastboot** is the bootloader maintenance mode (`Volume Down + Power`) where your PC writes `recovery.img` before Android starts.
- **Custom Recovery** (`OrangeFox` / `TWRP`) replaces Xiaomi's restricted stock recovery so you can back up partitions, switch filesystems (`ext4` <-> `F2FS`), and flash Custom ROMs.
- **F2FS** is the flash storage filesystem expected by modern Android 15–17 `tulip` ROMs on `/data` and `/cache`.

---

## 2. Why do you need it?

- Xiaomi's factory Mi Recovery blocks unsigned Custom ROMs and does not support Retrofit Dynamic Partitions (`qti_dynamic_partitions`).
- Older TWRP/OrangeFox builds either lack **F2FS** formatting tools (`mkfs.f2fs`) or fail to handle retrofitted `super` metadata properly.
- Flashing an Android 15–17 ROM without converting `Data` and `Cache` to **F2FS** and running `Format Data` often triggers an **F2FS / `fscrypt v2` recovery bootloop**.

---

## 3. Requirements

| Requirement | Details |
| :--- | :--- |
| **Unlocked Bootloader** | Open padlock / `unlocked` text shown at power-on (`fastboot oem device-info` shows `Device unlocked: true`) |
| **USB Drivers** | Run [`drivers/install_drivers.cmd`](../../drivers/README.md) as Administrator on Windows |
| **Platform Tools** | `adb` and `fastboot` installed (`winget install Google.PlatformTools` or extracted Google `platform-tools`) |
| **Recovery File** | **OrangeFox R11.1 (`fox_R11.1`) for `tulip`** recommended (extract `recovery.img` from the `.zip`), or latest **TWRP** for `tulip` |
| **Patched ROM ZIP** | Output from **[Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)** (`*-tulip-fixed.zip`) |
| **Storage / Transfer** | MicroSD card, USB-OTG drive, or USB cable for `adb sideload` |

> [!TIP]
> Some `tulip` units freeze on the splash logo with **OrangeFox R12**. Use **`OrangeFox R11.1` (`fox_R11.1`)** if R12 hangs on startup. Also note that OrangeFox R11.1 **cannot auto-decrypt Android 17 FBE `/data`**, so keep ROM ZIPs on MicroSD/USB-OTG or use `adb sideload`.

---

## 4. Before you start

> [!CAUTION]
> **READ BEFORE TYPING ANY COMMAND:**
> 1. **Back up personal data** to your PC — `Format Data` and converting to F2FS erase internal storage completely.
> 2. **Make an OrangeFox backup** of `EFS`, `Persist`, `Modem`, and `Boot` onto MicroSD/USB-OTG before flashing any ROM ([Backup Guide](BACKUP_AND_RESTORE.md)).
> 3. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem`** in Recovery.
> 4. If you have an **AMD Ryzen PC**, use a black **USB 2.0** port or USB 2.0 hub for Fastboot commands.

---

## 5. Step-by-step instructions

### Part A — Flash Custom Recovery via Fastboot

#### Step 1: Enter Fastboot Mode
1. Power off your Redmi Note 6 Pro completely.
2. Hold **Volume Down + Power** together for 5–7 seconds until the orange **FASTBOOT** screen appears.
3. Connect the phone to your PC via Micro-USB (USB 2.0 port preferred).

#### Step 2: Verify Device Connection & Unlock State
Open PowerShell or Command Prompt inside the folder containing `recovery.img`:

```powershell
# 1. Confirm PC detects the phone in Fastboot mode (should print an ID + "fastboot")
fastboot devices

# 2. Verify codename so you never flash another phone's image
fastboot getvar product
# Expected: product: tulip (or twolip)

# 3. Confirm bootloader is unlocked before flashing
fastboot oem device-info
# Must include: Device unlocked: true
```

#### Step 3: Flash the Recovery Image
```powershell
# Writes recovery.img to the dedicated physical recovery partition (safe on A-only tulip)
fastboot flash recovery recovery.img
```

*Expected output:*
```text
Sending 'recovery' (35728 KB)... OKAY [  1.120s]
Writing 'recovery'...            OKAY [  0.345s]
Finished. Total time: 1.512s
```

#### Step 4: Boot Immediately Into Custom Recovery (Prevent Stock Overwrite!)

> [!CAUTION]
> **DO NOT reboot normally into MIUI right after `fastboot flash recovery`!**
> Stock MIUI automatically overwrites custom recovery back to stock Mi Recovery on normal boot. Boot directly into OrangeFox/TWRP now:

```powershell
# Temporarily boots recovery.img directly without letting MIUI start
fastboot boot recovery.img
```
*(Alternative: hold **Volume Up + Power**, run `fastboot reboot`, release Power once the screen turns black, and keep holding **Volume Up** until OrangeFox/TWRP appears.)*

#### Step 5: Make OrangeFox Permanent (OrangeFox `.zip` users)
1. Once inside OrangeFox, copy the full `OrangeFox-*.zip` onto a MicroSD card (or use `adb sideload`).
2. Tap **Files** -> select `OrangeFox-*.zip` -> **Swipe to Install**.
3. OrangeFox installs its survival scripts and reboots back into permanent OrangeFox.

---

### Part B — Flash Patched ROM & Configure F2FS in OrangeFox

#### Step 6: Deliver the Patched ROM ZIP
- **Option 1 (Recommended on A17 R11.1): MicroSD / USB-OTG** — Copy `YourROM-tulip-fixed.zip` onto a MicroSD card or USB-OTG flash drive.
- **Option 2: `adb sideload`** — In OrangeFox, open **Menu -> ADB Sideload -> Swipe**, then run on your PC:
  ```powershell
  # Streams the patched ZIP directly from your PC over USB into Recovery
  adb sideload "C:\Path\To\YourROM-tulip-fixed.zip"
  ```

#### Step 7: Flash the ROM ZIP
1. In OrangeFox **Files**, tap `YourROM-tulip-fixed.zip` (or finish `adb sideload`).
2. **Swipe to Install**.
3. Wait until it finishes with **`Success` / `Process ended with signal: 0`**.

#### Step 8: Convert `Data` and `Cache` to F2FS (Anti-Bootloop Step)

> [!IMPORTANT]
> **DO NOT TAP `Reboot System` RIGHT AFTER FLASHING!**

1. Tap **Menu** (bottom-right three lines) -> **Manage Partitions**.
2. Tap **`Data`** -> **Change FS** -> choose **`F2FS`** -> **Swipe**.
3. Go back one step, tap **`Cache`** -> **Change FS** -> choose **`F2FS`** -> **Swipe**.

#### Step 9: Format Data & Boot Android
1. Open the **Wipe** tab (trash icon) -> tap **Format Data**.
2. Type `yes` and confirm. *(Required to initialize fresh F2FS encryption metadata.)*
3. Tap **Reboot System**.

---

### Alternative — Same Post-Flash Steps in TWRP
1. **Install** -> pick `*-tulip-fixed.zip` -> **Swipe to confirm Flash**.
2. Return to home -> **Wipe -> Advanced Wipe** -> check **ONLY `Data`** (do NOT swipe!) -> **Repair or Change File System** -> **Change File System** -> **`F2FS`** -> **Swipe to Change**.
3. Repeat for **ONLY `Cache`** -> **`F2FS`**.
4. Return to **Wipe -> Format Data -> type `yes` -> Enter**.
5. **Reboot -> System**.

---

## 6. Expected result

- `fastboot devices` shows your device serial, `fastboot flash recovery` finishes with `OKAY`, and OrangeFox opens cleanly.
- Flashing `*-tulip-fixed.zip` completes with zero `Error 1` messages.
- After F2FS conversion + `Format Data (yes)`, the ROM boots into the Android setup screen in **3–7 minutes**.

---

## 7. Common mistakes

| Mistake | Consequence | Fix |
| :--- | :--- | :--- |
| Running `fastboot reboot` normally right after flashing recovery | MIUI restores factory recovery | Run `fastboot boot recovery.img` immediately |
| Tapping `Reboot System` before switching `Data`/`Cache` to F2FS and formatting `Data` | Phone loops straight back into OrangeFox | Boot back to OrangeFox, set `Data` + `Cache` -> `F2FS`, run `Format Data` (`yes`) |
| Checking `Cust` in `Advanced Wipe` | Breaks or interferes with `qti_dynamic_partitions` | Never wipe `Cust`, `Persist`, or `Modem` |
| Using OrangeFox R11.1 `Fox Addons` menu | Triggers `File doesn't exist` because `/sdcard` A17 data is encrypted | Use PC `adb sideload` or external MicroSD instead |

---

## 8. Troubleshooting

- **Recovery has no `F2FS` button or fails with `mkfs.f2fs not found`:** Your recovery build is outdated. Flash **OrangeFox R11.1 (`fox_R11.1`)** or newer for `tulip`/`whyred`.
- **OrangeFox R12 freezes on logo:** Flash **OrangeFox R11.1** via `fastboot flash recovery`.
- **`Error 1: Block device cust size is too small`:** You selected an unpatched ZIP or wrong file — patch it with `scripts\patch_tulip_dynamic_rom.ps1`.
- **More errors (`Access is denied` on driver `.bat`, Ryzen USB 3.0):** See **[Errors & Solutions](ERRORS_AND_SOLUTIONS.md)** and **[Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)**.

---

## 9. Recovery / rollback

- **ROM fails to boot:** Hold **Volume Up + Power** to re-enter OrangeFox, flash another verified `*-tulip-fixed.zip` (such as `VoltageOS 6.0` or `Project Infinity-X v4.3`), re-apply **F2FS** on `Data`/`Cache`, and run `Format Data` (`yes`).
- **Restore EFS/Persist/Boot:** Use OrangeFox **Restore** from your MicroSD/USB-OTG backup.
- **Emergency return to stock MIUI:** Follow MiFlash **`clean all`** (`flash_all.bat` ONLY) in **[Backup & Restore Guide](BACKUP_AND_RESTORE.md)**.
