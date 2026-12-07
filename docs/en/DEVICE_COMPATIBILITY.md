[🏠 Home](../../README.md) › **[Guides Index](README.md)** › **Device & ROM Compatibility**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](DEVICE_COMPATIBILITY.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/DEVICE_COMPATIBILITY.md)

# 📱 Device & ROM Compatibility (`tulip` vs `whyred`, Android 15–17)

| Parameter | Compatibility Passport |
| :--- | :--- |
| **Supported Device** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`) |
| **SoC / GPU** | Qualcomm Snapdragon `636` (`SDM636`), Adreno `509`, `3/4/6 GB` RAM |
| **Partition Scheme** | `A-only` (non-A/B), `ARB 4`, `cust` = `871,366,656` bytes (`830.8 MiB`) |
| **Hardware-Verified ROMs** | **VoltageOS 6.0** (`v4`, `v7`, `v11`), **Project Infinity-X** (`v4.2`, `v4.3` Dec 7 Vanilla) |
| **Kernels Verified** | **`SanKernel 1.2.1`** (`4.19`), **`SouthWest-NG-0.23.0`** (`IKCONFIG` verified) |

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

We separate **hardware-verified `tulip` ROMs & kernels** (tested on a physical device with full telemetry in this repo) from **pattern-compatible** unified `SDM636` / `bouquet` ROMs, and list exact `tulip` vs `whyred` hardware limits so you never flash an incompatible phone's image.

---

<a id="why"></a>
## 💡 Why You Need This (Plain English)

Because **Redmi Note 6 Pro (`tulip`)** and **Redmi Note 5 Pro (`whyred`)** share Snapdragon `636`, many developers ship one shared **`bouquet`** ROM ZIP:

| Specification | Redmi Note 6 Pro (`tulip`) | Redmi Note 5 Pro (`whyred`) |
| :--- | :--- | :--- |
| **Codename(s)** | `tulip`, `twolip` | `whyred` |
| **SoC / GPU** | Snapdragon `636` / Adreno `509` | Snapdragon `636` / Adreno `509` |
| **Slots / Anti-Rollback** | `A-only` • `ARB 4` | `A-only` • `ARB 4` |
| **Physical `cust` Size** | **`871,366,656` B** (`0x33F00000`, `830.8 MiB`) | **`872,415,232` B** (`0x34000000`, `832.0 MiB`) |
| **Delta** | **`1,048,576` B (`1 MiB`) smaller** | Baseline assumed by many `bouquet` zips |

If the build leaves `whyred`'s `872,415,232` bytes in `unsparse_super_empty.img` / `super_dummy.img`, flashing on `tulip` fails with `Error 1`. Even when a build already fits `6,236,930,048`-byte dynamic limits (`Infinity-X v4.3`), `F2FS` on `/data` & `/cache` stays mandatory for `fscrypt v2` ROMs.

### ROM & Script Compatibility Matrix (`Tested` vs `Partially Tested` vs `Untested`)

| Target / Build | Android | Kernel Tested | Status Tier | Patch Needed? | F2FS Needed? |
| :--- | :---: | :--- | :--- | :---: | :---: |
| **VoltageOS `6.0` (`v4`, `v7`, `v11`) on `tulip`** | `17` | `4.19` (`SanKernel 1.2.1` & `SouthWest-NG`) | ✅ **Tested (Hardware-Verified)** (`4/64 GB` logs, UI, thermal, IR audit) | Check if unified `bouquet` | **Yes** |
| **Project Infinity-X `v4.2` on `tulip`** | `17` | `4.19` (`SouthWest-NG`) | ✅ **Tested (Hardware-Verified)** (full partition, `F2FS`, UI & ZRAM report) | Yes (if `872415232` `cust`) | **Yes** |
| **Project Infinity-X `v4.3` (Dec 7 Vanilla) on `tulip`** | `17` | `4.19.325` (`SouthWest-NG 0.23.0`) | ✅ **Tested (Hardware-Verified)** (`1.0x`/`0.5x` UI, 7-app RAM, `60s` thermal, camera) | No (`6,236,930,048` B fits) | **Yes** |
| **Other `bouquet`/`whyred` Retrofit ROMs (`tulip`)** (`EvolutionX`, `LineageOS`, `crDroid`) | `15–17` | `4.19` | 🟡 **Partially Tested (Pattern-Compatible Only)** *(not benchmarked on hardware here)* | If `Error 1` occurs | **Yes** (`fscrypt v2`) |
| **Redmi Note 5 Pro (`whyred`) Stock/ROMs** | `15–17` | `4.19` | ⚪ **Untested on Physical `whyred` Here** *(do NOT run `tulip` Error 1 shrinker or `tulip-post-rom-fix-patch.zip` on `whyred`)* | **No** (`832.0 MiB` native) | **ROM-dependent** |
| **Legacy Non-Dynamic ROMs** (`MIUI` / AOSP `9–13`) | `9–13` | `4.4` | 🟡 **Legacy Non-Dynamic** | No | `ext4` supported |

> [!IMPORTANT]
> **DO NOT CONFUSE `tulip` TOOLS WITH `whyred` SUPPORT:**
> * **`patch_tulip_dynamic_rom.*`:** Only for **`tulip`** when flashing `bouquet`/`whyred` ZIPs. `whyred` does not hit `tulip`'s `Error 1`.
> * **`tulip-post-rom-fix-patch.zip` & `clean_whyred_bloat.sh`:** Strip `whyred` overlays & `whyred` camera libraries for `tulip` ports — **never flash/run on `whyred`**.
> * **`tulip_diag.ps1`:** Rejects non-`tulip` devices in Fastboot by default (`ExpectedProduct = "tulip"`).

> [!CAUTION]
> **NEVER FLASH OTHER MODELS ON `tulip`:**
> Do **not** flash ROMs or recoveries built for **Redmi Note 7 (`lavender`)**, **Redmi Note 7 Pro (`violet`)**, **Redmi Note 5A (`ugglite`/`ugg`)**, or MediaTek Xiaomi models.

---

<a id="need"></a>
## 📋 What You Will Need

* Confirmed Redmi Note 6 Pro codename (`tulip` or `twolip`).
* Target ROM ZIP from a trusted `tulip` or `bouquet` (`SDM636`) maintainer.
* Windows PC with `adb` / `fastboot` or this repository's `.ps1` / `.py` patcher.

---

<a id="steps"></a>
## 🛠 Step-by-Step Setup

1. Verify your hardware codename via Fastboot or ADB before downloading/flashing any ROM.
2. Check if the ROM ZIP needs patching with `-WhatIf` (no files written).
3. If `whyred` (`872415232`) metadata is found, run `patch_tulip_dynamic_rom.ps1` ([Automated Patcher Guide](AUTOMATIC_PATCH_GUIDE.md)).
4. Flash with **OrangeFox `R11.1`** + switch `Data` & `Cache` -> **F2FS** + `Format Data` (`yes`).

---

<a id="commands"></a>
## 💻 Commands Explained

*Confirm your phone's hardware codename in Fastboot mode (`tulip` / `twolip`):*

```powershell
fastboot getvar product
```

*Confirm hardware codename inside running Android or Recovery:*

```powershell
adb shell getprop ro.product.device
```

*Check safely whether a downloaded ROM ZIP requires the `cust` patch (no file modified):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip" -WhatIf
```

---

<a id="result"></a>
## 📸 Expected Result

* `getvar product` prints `tulip` or `twolip`.
* Compatibility check tells you upfront whether `-tulip-fixed.zip` patching is required before you wipe `/data`.

---

<a id="verify"></a>
## ✅ How to Verify

See full benchmark telemetry comparing verified Android `17` builds and kernels in **[VoltageOS v11 vs Infinity X v4.3 Developer Report](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** and **[Kernel Comparison](../../kernels/README.md)**.

---

<a id="rollback"></a>
## ↩️ Safe Rollback

If an untested third-party ROM fails to boot, hold **Volume Up + Power** into OrangeFox `R11.1`, restore your backup, or flash **VoltageOS `6.0`** / **Project Infinity-X `v4.3`**, or roll back cleanly via MiFlash **`clean all`** ([Backup & Restore](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Common Mistakes

* **Assuming every `bouquet` ZIP is identical:** Maintainers switch between `whyred` (`872,415,232` B) and `tulip_cust` (`871,366,656` B) across releases — always check with `-WhatIf`.
* **Confusing `tulip` (`SDM636`) with `lavender` (`SDM660`) or `violet` (`SDM675`):** Incompatible hardware, cameras, and GPT layouts.

---

⬅️ **Previous:** [Partitions Explained](PARTITIONS_EXPLAINED.md) | [🏠 Home](../../README.md) | ➡️ **Next:** [Errors & Solutions](ERRORS_AND_SOLUTIONS.md)
