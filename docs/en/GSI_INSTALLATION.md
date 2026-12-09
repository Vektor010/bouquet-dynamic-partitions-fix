[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **GSI Installation Guide**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](GSI_INSTALLATION.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/GSI_INSTALLATION.md)

# 🚀 Beginner's Guide: How to Install a GSI on Redmi Note 6 Pro (`tulip`)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Target Device** | Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, `SDM636`, `ARB 4`) |
| **Recommended Recovery** | [**OrangeFox `R12.0` (`F2FS-FBEv2`, `R12.0-A17`)**](https://github.com/Vektor010/OrangeFox-tulip-R12/releases/tag/R12.0-A17) |
| **Dynamic Group** | `qti_dynamic_partitions` (`system` + `vendor` + `cust`) |
| **Required GSI Architecture** | **ARM64 `A/B` (`SAR` / System-as-Root)** — e.g. `arm64_bvN` or `arm64_bgN` |
| **Audit Status** | `/system_image` target & `fastbootd` entry hardware-verified; live GSI `fastboot flash system` untested |

---

<a id="toc"></a>
## 📑 Table of Contents

- [1. What Is a GSI? (Plain Words)](#what)
- [2. How `system` Size Works on `tulip`](#partitions)
- [3. Which GSI File You Need to Download](#download-gsi)
- [4. Which Method Should You Choose?](#choose-method)
- [5. What You Need & Safety Rules](#need)
- [6. Method 1: Easy Install via OrangeFox (No PC)](#method-1)
- [7. Method 2: Install Large GSI via `fastbootd` (With PC)](#method-2)
- [8. Expected Result & How to Verify](#verify)
- [9. Safe Rollback & Common Errors](#errors)

---

<a id="what"></a>
## 🎯 1. What Is a GSI? (Plain Words)

A **GSI (Generic System Image)** is a clean Android system image (`.img` file) built to boot on many phones on top of your existing **`vendor`** and **kernel**.

- A regular **Custom ROM (`.zip`)** replaces everything: `system`, `vendor`, `product`, and `boot`.
- A **GSI (`.img`)** replaces **only `system`** while keeping the `vendor`, `boot` (kernel), and hardware drivers from the dynamic ROM currently installed on your phone.

> [!NOTE]
> Make sure your phone is **already running a dynamic-partition Android ROM** (for example `InfinityX` or `VoltageOS` for `tulip`, fixed with [`bouquet-dynamic-partitions-fix`](AUTOMATIC_PATCH_GUIDE.md)) before flashing a GSI. You cannot flash a dynamic GSI cleanly over legacy stock MIUI 12 partitions without dynamic `qti_dynamic_partitions` vendor!

---

<a id="partitions"></a>
## 🧩 2. How `system` Size Works on `tulip`

Redmi Note 6 Pro does not have a factory `super` partition. Retrofit dynamic builds join physical `system`, `vendor`, and `cust` (`871,366,656` B on `tulip`) into one virtual pool called **`qti_dynamic_partitions`**.

<div align="center">
  <img src="../../assets/branding/cyber_60fps_partitions_en.svg" alt="Retrofit Dynamic Partitions Layout on Redmi Note 6 Pro (tulip)" width="100%"/>
</div>

- Because logical partitions resize dynamically per ROM, **there is no single fixed `system` size**.
- On a tested `64 GB` `InfinityX 3.12` (`tulip`) layout, `/dev/block/mapper/system` was **`~1.33 GiB`**, while **`~2.28 GiB`** remained unallocated free space in `qti_dynamic_partitions`.
- If your unpacked `.img` fits inside your current `system`, you can flash right on the phone (**Method 1**). If your GSI is larger (`1.5 – 3.5+ GB`), use **`fastbootd`** on PC so Android automatically resizes `system` into the free pool (**Method 2**).

---

<a id="download-gsi"></a>
## 📦 3. Which GSI File You Need to Download

Even though `tulip` uses single-slot boot partitions (`A-only`), Android dynamic/System-as-Root builds require **`A/B` (`SAR`)** GSI releases:

1. **Architecture:** always choose **`arm64`** (64-bit).
2. **Partition style:** always choose **`b`** / **`A/B`** / **`SAR`** (never `a` / `A-only` legacy builds).
3. **Variant letters (common Treble naming):**
   - `arm64_bgN` / `bgS` / `bgZ` = includes Google Apps (`GApps`)
   - `arm64_bvN` / `bvS` / `bvZ` = Vanilla (no Google Apps)
4. **Extract before flashing:** GSI files usually arrive compressed as `.img.xz` or `.zip`. Always unpack on PC or phone (for example with 7-Zip or ZArchiver) until you have a plain **`.img`** file!

---

<a id="choose-method"></a>
## 🧭 4. Which Method Should You Choose?

| Method | Needs PC? | When to Use | Current Audit Status |
| :--- | :---: | :--- | :--- |
| **Method 1: OrangeFox `Install Image`** | **No** | Extracted `.img` fits inside your current `system` size (e.g. `<= 1.33 GiB` on tested layout) | 🟢 **Target Verified:** `/system_image` points safely to `/dev/block/mapper/system` in OrangeFox `R12.0` |
| **Method 2: Built-in `fastbootd`** | **Yes** | Large GSIs (`1.5 – 3.5+ GB`, e.g. GApps builds) needing automatic `system` resize | 🟡 **Partial Audit:** `fastbootd` startup & Windows `PID_4EE0` driver verified; live `fastboot flash system` untested on a GSI |

---

<a id="need"></a>
## 📋 5. What You Need & Safety Rules

### Checklist
- Unlocked Xiaomi Redmi Note 6 Pro (`tulip`) with `60%+` battery.
- **Dynamic base ROM already installed** (Android 15/16/17 `tulip` ROM with matching `vendor` + kernel).
- [**OrangeFox `R12.0` (`R12.0-A17`)**](https://github.com/Vektor010/OrangeFox-tulip-R12/releases/tag/R12.0-A17) installed (maps `/system_image` cleanly to `/dev/block/mapper/system` and includes `fastbootd`).
- *(For Method 2)* PC with USB `2.0` cable, [Platform Tools (`fastboot`)](https://developer.android.com/tools/releases/platform-tools), and [Windows USB Drivers (`drivers/install_drivers.cmd`)](../../drivers/README.md).
- Unpacked GSI file (`your_gsi.img`).

> [!CAUTION]
> **MANDATORY SAFETY RULES BEFORE FLASHING:**
> 1. **Back up first:** Copy photos/files to your PC, then back up **`EFS`**, **`Persist`**, **`Modem`**, and **`Boot`** in OrangeFox onto MicroSD/USB-OTG ([Backup Guide](BACKUP_AND_RESTORE.md)).
> 2. **`Format Data` erases everything:** Switching to a GSI requires `Format Data` (`yes`), which wipes all apps, accounts, and Internal Storage (`/sdcard`).
> 3. **NEVER wipe `Cust` (`/dev/block/mmcblk0p63`), `Persist`, or `Modem` (`EFS`)!** `Cust` holds active dynamic partition extents.
> 4. **Use OrangeFox `R12.0` for `Install Image`:** Older recoveries that map `/system_image` to `/dev/block/bootdevice/by-name/system` overwrite `super` metadata and soft-brick dynamic ROMs.

---

<a id="method-1"></a>
## 📱 6. Method 1: Easy Install via OrangeFox (No PC)

Use this method if your unpacked `.img` is smaller than your current `system` size.

1. Copy your unpacked **`gsi.img`** onto your **MicroSD card** (or Internal Storage before wiping).
2. Hold **Volume Up + Power** to boot into **OrangeFox `R12.0`**.
3. Open **Files** → tap **`Install Image`** (bottom right button in file view).
4. Select your **`gsi.img`** file.
5. In the target partition list, select **`System Image`** (`⚠️` double-check it says `System Image`, not `Boot` or `Recovery`).
6. **Swipe to Flash** and wait for `Process ended with no errors`.
7. Go back to main menu → **Wipe → Format Data** → type **`yes`** → confirm. *(⚠️ Deletes all personal files on Internal Storage.)*
8. Tap **Reboot → System**.

### What if `Size of image is larger than target device` appears?
That simply means the GSI `.img` is bigger than your current `system` partition. Nothing was broken — use **Method 2 (`fastbootd`)** below so `fastbootd` automatically resizes `system` for you.

---

<a id="method-2"></a>
## 💻 7. Method 2: Install Large GSI via `fastbootd` (With PC)

> [!NOTE]
> Starting `fastbootd` from OrangeFox (`VID_18D1&PID_4EE0`, `is-userspace: yes`) and fixing Windows drivers are hardware-verified on `tulip`. The `fastboot flash system` command below follows standard AOSP `fastbootd` behavior and has **not yet been live-tested** against a GSI image in this project.

### Step A — Enter `fastbootd` on the Phone
1. Boot into **OrangeFox `R12.0`** (**Volume Up + Power**).
2. Tap **Menu → Reboot → Fastboot**.
   *(⚠️ Do **NOT** use `adb reboot fastboot` on `tulip` — the bootloader does not switch to `fastbootd` with that command!)*
3. Connect the phone to a **black USB 2.0 port** on your PC.

### Step B — Check Connection & Fix Windows Driver (If `< waiting for any device >`)
Run this in PowerShell / Command Prompt inside your `platform-tools` folder:

```powershell
fastboot devices
fastboot getvar is-userspace
```

- **Expected result:** `fastboot devices` shows your serial ID, and `is-userspace` prints **`yes`**.
- **If Windows shows `< waiting for any device >`:** Xiaomi's older 2016 driver does not recognize `fastbootd` (`VID_18D1&PID_4EE0`, Code 28).
  1. First install [`drivers/install_drivers.cmd`](../../drivers/README.md) as Administrator if you have not already.
  2. Open **Windows Device Manager** → find **`Redmi Note 6 Pro`** with a yellow warning icon → **Update Driver** → **Browse my computer for drivers** → **Let me pick from a list** → **Android Device** → choose **`Android Bootloader Interface`** → click **Yes** if Windows warns about compatibility.
  3. Re-run `fastboot getvar is-userspace` — it will now respond `yes`.

### Step C — Flash the GSI Image
Copy your unpacked `gsi.img` into `platform-tools` (or pass its full path) and run:

```powershell
fastboot flash system gsi.img
```

Wait until both resizing and writing finish with `OKAY`.

> [!WARNING]
> **DO NOT blindly run `fastboot delete-logical-partition product`!**
> Some generic online GSI guides tell you to delete `product`. On tested `tulip` dynamic ROMs (`InfinityX`), `/dev/block/mapper/product` (`~598 MiB`) actively holds `app`, `priv-app`, `framework`, and `overlay`, while `~2.28 GiB` free pool already lets `system` expand up to `~3.61 GiB` without deleting `product`. Deleting `product` also prevents booting normal dynamic ROMs until you re-flash a full ROM `.zip`.

### Step D — Return to OrangeFox & Format Data
1. **Right on your phone's `fastbootd` screen**, tap **`Reboot to Recovery`**.
   *(⚠️ Do **NOT** rely on `fastboot reboot recovery` from bootloader `aboot` — on `tulip`, it boots Android OS instead of OrangeFox!)*
2. Back inside **OrangeFox**, tap **Wipe → Format Data** → type **`yes`** → confirm.
3. Tap **Reboot → System** and wait `3–7` minutes for first boot.

<details>
<summary>🧪 Advanced / Experimental (No PC): Check or resize <code>system</code> with <code>lptools</code></summary>

The `/system/bin/lptools` binary is built into OrangeFox `R12.0` (`Usage: lptools resize <partition name> <newsize>`), though live resizing + GSI flashing without a PC has **not** been hardware-tested:

```bash
lptools free
```

*(Only resize if `lptools free` reports enough free bytes for your `.img` plus overhead, then reboot back into Recovery before using `Install Image`.)*

</details>

---

<a id="verify"></a>
## ✅ 8. Expected Result & How to Verify

- First boot takes **`3–7` minutes** and reaches the Android setup wizard.
- Hardware basics (touchscreen, Wi-Fi, Bluetooth, mobile signal, sound) initialize using your existing `vendor`.
- To verify `/data` stays on **F2FS** (with USB Debugging enabled):

```powershell
adb shell df -T /data
```

---

<a id="errors"></a>
## ↩️ 9. Safe Rollback & Common Errors

### Quick Error Table

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| `Size of image is larger than target device` | GSI `.img` exceeds current `system` size | Switch to **Method 2 (`fastbootd`)** so `system` expands automatically |
| `< waiting for any device >` in `fastbootd` | Missing `PID_4EE0` driver mapping on Windows | Assign **`Android Bootloader Interface`** in Device Manager (`Redmi Note 6 Pro`, Code 28) |
| Phone boots back to OrangeFox instead of GSI | Forgot `Format Data` (`yes`), wrong architecture (`A-only` instead of `A/B` `arm64`), or `/data` not `F2FS` | Verify GSI is `arm64` `A/B` (`SAR`), convert `Data`/`Cache` to **F2FS**, and run `Format Data` (`yes`) |
| Booted Android after `fastboot reboot recovery` | `tulip` bootloader ignores `recovery` reboot flag in bootloader mode | Hold **Volume Up + Power**, or tap **`Reboot to Recovery`** on the `fastbootd` screen |

### Safe Rollback to Your Previous ROM
1. Hold **Volume Up + Power** to enter **OrangeFox**.
2. Flash a full dynamic ROM `.zip` for `tulip` (patched with [`patch_tulip_dynamic_rom.ps1`](AUTOMATIC_PATCH_GUIDE.md) if it is a `bouquet` ROM).
3. If `Data`/`Cache` need resetting, switch them to **F2FS**, run **Wipe → Format Data** (`yes`), and reboot.
4. For full factory stock return, use MiFlash strictly in **`clean all`** mode ([Backup & Restore Guide](BACKUP_AND_RESTORE.md)).

---

[🏠 Home](../../README.md) | ⬅️ [Recovery & F2FS Guide](RECOVERY_INSTALLATION.md) | ➡️ [Fastboot Cheat Sheet](FASTBOOT_CHEAT_SHEET.md)
