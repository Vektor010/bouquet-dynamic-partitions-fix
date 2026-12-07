# tulip-dynamic-partitions-fix

[![Release](https://img.shields.io/badge/Release-v2.3.0-10B981?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest)
[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)
[![Device](https://img.shields.io/badge/Device-Redmi%20Note%206%20Pro%20(Tulip)-blue.svg)](#-device-compatibility)
[![SoC](https://img.shields.io/badge/SoC-Qualcomm%20Snapdragon%20636-orange.svg)](#-device-compatibility)
[![Android](https://img.shields.io/badge/Android-15%20%7C%2016%20%7C%2017-green.svg)](#-device-compatibility)
[![Kernel](https://img.shields.io/badge/Kernel-4.19%20CIP-lightgrey.svg)](#-device-compatibility)
[![License](https://img.shields.io/badge/License-MIT-brightgreen.svg)](LICENSE)

[🇷🇺 Русская версия](README_RU.md) | **🇺🇸 English** | [🇷🇺 Подробные гайды](docs/ru/README.md) | [🇬🇧 Full Guides](docs/en/README.md)

Open-source toolkit and technical reference for resolving **Error 1 (`update_dynamic_partitions`)** and **Recovery Bootloop** on the **Xiaomi Redmi Note 6 Pro (Tulip / Snapdragon 636)** across retrofitted Android 15, 16, and 17 custom ROMs.

---

## 🎯 Purpose and Scope

### What this project fixes:
1. **Installation Error 1 (`Block device cust size is too small`):**  
   Resolves the physical partition size mismatch where unified `bouquet` ROMs expect Whyred's 832 MB `cust` size instead of Tulip's factory 830.8 MB allocation.
2. **First-Boot Recovery Bootloop:**  
   Resolves `vold` storage encryption crashes (`fscrypt v2` on Linux kernel 4.19) by guiding proper F2FS filesystem configuration.
3. **RAM & Storage Stalls on 4GB Hardware:**  
   Provides optional, reversible post-install ADB scripts for 2.5 GB LZ4 ZRAM and eMMC scheduler optimization.

### What this project does NOT do:
* It does **not** alter bootloader partitions (`xbl`, `tz`, `rpm`, `aboot`).
* It does **not** modify raw eMMC GPT partition boundaries on the device.
* It does **not** bypass carrier or SIM locks.

> [!CAUTION]
> **Data Loss Warning:** Flashing dynamic ROMs and transitioning to F2FS requires formatting user data. Back up all personal files and radio partitions (EFS/Modem) prior to flashing.

---

## ⚡ Capability Overview

| Feature | Purpose | PC Required? | Recovery Method |
| :--- | :--- | :---: | :---: |
| **Recovery Install** | Flash OrangeFox / TWRP image to hardware partition | Yes (Fastboot) | `fastboot flash recovery` |
| **Fastboot Reference** | Complete hardware diagnostics, ARB 4 check, safe wipes | Yes (Fastboot) | [Fastboot Cheat Sheet](docs/ru/FASTBOOT_CHEAT_SHEET.md) |
| **Diagnostics** | Hardware, partition, and RAM verification | Yes (ADB) | Not applicable |
| **ROM Patcher** | Automated `unsparse_super_empty.img` byte & SHA-256 fix | Yes (Windows/Python) | Flash patched ZIP |
| **Manual Patch** | In-depth hex editing and independent checksum validation | Yes (Hex Editor) | Flash modified ZIP |
| **F2FS Setup** | Eliminates kernel 4.19 encryption bootloops | **No (Phone only)** | OrangeFox / TWRP |
| **System Tuning** | Optional bloatware cleanup & ZRAM tuning for 4GB RAM | Yes (ADB Root) | Post-boot script |

---

## 🚀 Fastboot: Essential Commands / Главные команды Fastboot

Complete, safe commands to install recovery and inspect hardware on Redmi Note 6 Pro:

```powershell
# 1. Проверить подключение и модель устройства / Check connection & model
fastboot devices
fastboot getvar product          # Ожидается: tulip (или twolip)

# 2. Проверить статус загрузчика и Anti-Rollback / Check bootloader & ARB
fastboot oem device-info         # Ожидается: Device unlocked: true
fastboot getvar anti             # Ожидается: anti: 4 (НИКОГДА не шейте старый MIUI ARB 3!)

# 3. Прошить кастомное рекавери / Flash Custom Recovery
fastboot flash recovery recovery.img

# 4. СРАЗУ запустить рекавери (защита от авто-затирания стоковой MIUI) / Boot immediately
fastboot boot recovery.img
```

> [!TIP]
> Полный справочник команд с описанием всех разделов, режимов EDL, очистки кэша и решением проблем с USB 3.0 на AMD Ryzen доступен в **[Справочнике команд Fastboot (RU)](docs/ru/FASTBOOT_CHEAT_SHEET.md)** и **[Fastboot Command Reference (EN)](docs/en/FASTBOOT_CHEAT_SHEET.md)**.

---

## 🔧 Porting (`whyred -> tulip`), Overclocked Kernel & Building Clean ROMs

Once you know the basics above, choose the workflow that fits what you want to do:

| Workflow | Guide / Files | Best For |
|---|---|---|
| **100% Manual DIY Porting (or with Patches)** | 🇷🇺 [`PORTING_TO_V7_BEGINNER_GUIDE.md`](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md) • 🇬🇧 [`PORTING_TO_V7_BEGINNER_GUIDE.md`](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md) | Step-by-step unpacking, removing `whyred` bloat, no-blur, PowerHAL `paths`, `schedutil`, eMMC `mq-deadline`, and thermal config — **fully manual without scripts OR using ready patches**. |
| **Building From ROM Source (`device/xiaomi/tulip`)** | 🇷🇺 [`ROM_BUILDER_SOURCE_GUIDE.md`](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md) • 🇬🇧 [`ROM_BUILDER_SOURCE_GUIDE.md`](docs/en/ROM_BUILDER_SOURCE_GUIDE.md) | Strip `whyred` leftovers at build time, integrate `tulip_cust`, `WITH_DEXPREOPT`, `Thermal HAL`, and `0.5x` overlays directly in `device.mk` / `BoardConfig.mk`. |
| **Overclocked Kernels (`SanKernel 1.2.1`) & Comparison** | [`kernels/`](kernels/README.md) ([`boot-2.2GHz-v7.img`](kernels/boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img) • [`AROMA ZIP`](kernels/SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip)) | Best daily **`2.2 GHz Perf-noroot`** (`v7`) image, universal AROMA installer (`2.2/2.45 GHz` + root), and **Stock vs `2.45 GHz` vs `2.2 GHz`** benchmark table. |
| **Ready Config Templates & Recovery Patch** | [`patches/tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md) • [`tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md) • [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip) | Drop-in `powerhint_636.json`, `/dev/spidev7.1` IR HAL fix, `init.uclamp.tulip.rc`, `thermal-engine-tulip.conf`, `v9` reference, or recovery ZIP patch. |
| **A17 Benchmarks & Diagnostics Suite** | [`VoltageOS v11 vs Infinity X 4.3`](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) • [`tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1) • [`tulip_diag.ps1`](scripts/tulip_diag.ps1) | Hardware-verified UI jank (`1.0x`/`0.5x`), 7-app RAM stress, `60s` thermal checks, and safe `boot.img` backup/rollback. |

---

## 🧭 Navigation & Documentation Index

### 🇷🇺 Документация (Русский)
* **[🛠 Гайд для новичков: порт уровня `v7`](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md)** — Пошаговая инструкция с нуля: чистка `whyred`, блюр, PowerHAL, eMMC `mq-deadline`, термал + **[готовые патчи `v7/v8`](patches/tulip-v7-baseline/README.md)**.
* **[🏗 Гайд для сборщиков ROM (исходники)](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md)** — Как сразу убрать мусор и вшить файлы `tulip` в `device.mk` / `BoardConfig.mk`.
* [Быстрый старт](docs/ru/GETTING_STARTED.md) — Пошаговое руководство для новичков.
* [Справочник команд Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md) — Все команды Fastboot, ARB 4, EDL, решение проблем с USB 3.0.
* [Совместимость устройств](docs/ru/DEVICE_COMPATIBILITY.md) — Tulip vs Whyred, проверенные ROM.
* [Архитектура разделов](docs/ru/PARTITIONS_EXPLAINED.md) — Что такое Retrofit Super, GPT и `liblp`.
* [Каталог ошибок](docs/ru/ERRORS_AND_SOLUTIONS.md) — Подробный разбор Error 1, bootloop, Error 21.
* [Ручной способ правки](docs/ru/MANUAL_PATCH_GUIDE.md) — Редактирование в HxD без закрытых скриптов.
* [Автоматический патчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md) — Использование PowerShell/Python утилит.
* [Порт Whyred -> Tulip и recovery-патч](docs/ru/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) — Разбор гонки PowerHAL, блюра, `Keymaster -38` и `update-binary` патч.
* [Установка Recovery и прошивка](docs/ru/RECOVERY_INSTALLATION.md) — Команды Fastboot, OrangeFox и TWRP, F2FS.
* [Бэкап и откат](docs/ru/BACKUP_AND_RESTORE.md) — Защита IMEI (EFS), откат на стоковую MIUI.
* [Частые вопросы (FAQ)](docs/ru/FAQ.md) — Ответы на популярные вопросы.

### 🇬🇧 Documentation (English)
* **[🛠 Beginner Guide: Porting a ROM to `v7` Quality](docs/en/PORTING_TO_V7_BEGINNER_GUIDE.md)** — Step-by-step handbook: purging `whyred`, no-blur, PowerHAL, eMMC `mq-deadline`, thermals + **[ready `v7/v8` patches](patches/tulip-v7-baseline/README.md)**.
* **[🏗 ROM Builder Source Tree Guide](docs/en/ROM_BUILDER_SOURCE_GUIDE.md)** — Strip `whyred` bloat and integrate `tulip` configs directly in `device.mk` / `BoardConfig.mk`.
* [Getting Started](docs/en/GETTING_STARTED.md) — Step-by-step guide for beginners.
* [Fastboot Command Reference](docs/en/FASTBOOT_CHEAT_SHEET.md) — Full Fastboot CLI reference, ARB 4, EDL, USB 3.0 fix.
* [Device Compatibility](docs/en/DEVICE_COMPATIBILITY.md) — Tulip vs Whyred specs, tested ROMs.
* [Partition Architecture](docs/en/PARTITIONS_EXPLAINED.md) — Retrofit Super, GPT geometry, `liblp`.
* [Errors and Solutions](docs/en/ERRORS_AND_SOLUTIONS.md) — Comprehensive Error 1 & bootloop teardown.
* [Manual Binary Patch](docs/en/MANUAL_PATCH_GUIDE.md) — Direct HxD hex modification instructions.
* [Automated Patcher](docs/en/AUTOMATIC_PATCH_GUIDE.md) — PowerShell & Python 1-click workflows.
* [Whyred -> Tulip Porting & Fix Patch](docs/en/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) — Porting `whyred` ROMs, PowerHAL race fix, blur lag, `Keymaster -38`, and recovery patch ZIP.
* [VoltageOS v4 Diagnostics](docs/reference/voltageos-v4/DEVELOPER_REPORT.md) — Full 14-section A17 hardware, boot, kernel, and bug audit (`BUGS.md`, `CHANGES.md`, `RECOMMENDED_FIXES.md`).
* [VoltageOS v11 vs Infinity X v4.3 A17 Report](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) — Dec 2026 benchmarks, `SouthWest-NG-0.23.0` `.config` audit, IR `/dev/spidev7.1`, `uclamp`, and RAM stress.
* [Recovery Installation & Flashing](docs/en/RECOVERY_INSTALLATION.md) — Fastboot recovery flashing, OrangeFox/TWRP, F2FS.
* [Backup and Rollback](docs/en/BACKUP_AND_RESTORE.md) — EFS protection, clean MIUI rollback.
* [FAQ](docs/en/FAQ.md) — Answers to community questions.

---

## 📁 Repository Structure

```text
tulip-dynamic-partitions-fix/
├── docs/
│   ├── ru/                      # Русскоязычная документация (вкл. гайд для новичков уровня v7)
│   ├── en/                      # English documentation (incl. Beginner v7 Porting Guide)
│   ├── diagrams/                # Схемы архитектуры и Mermaid-диаграммы
│   └── reference/               # Аппаратные замеры и отчёты (вкл. voltageos-v4/)
├── patches/
│   └── tulip-v7-baseline/       # Готовые шаблоны и конфиги (powerhint_636, schedutil+eMMC, thermal, props)
├── kernels/                     # Ядро с разгоном SanKernel v1.2.1 (AROMA: 2.2/2.45 GHz CPU, GPU OC, ZRAM)
├── patch_src/                   # Исходник recovery-патча v2.2.0 (update-binary) для Tulip
├── tulip-post-rom-fix-patch.zip # Готовый recovery ZIP-патч v2.2.0 для OrangeFox/TWRP
├── drivers/
│   ├── install_drivers.cmd      # Установщик драйверов Windows в 1 клик
│   ├── xiaomi_usb_driver/       # Официальные драйверы Xiaomi Technology Inc.
│   ├── google_usb_driver/       # Официальные драйверы Google WinUSB (r13)
│   └── README.md                # Руководство по установке драйверов
├── scripts/
│   ├── patch_tulip_dynamic_rom.ps1   # PowerShell-обертка с drag-and-drop
│   ├── patch_tulip_dynamic_rom.py    # Кроссплатформенный бинарный патчер
│   ├── build_tulip_post_rom_patch.ps1 # Сборка recovery ZIP-патча из patch_src/
│   ├── optimize_android17.ps1        # Скрипт тонкой настройки Android 17
│   ├── restore_android17.ps1         # Полный откат изменений оптимизации
│   └── 99-performance-tuning.sh      # Сервисный скрипт для zram и eMMC
├── diagnostics/                 # 56 аппаратных дампов телеметрии с реального Tulip
└── README.md                    # Главная страница проекта
```

---

## 🏷️ Search Keywords / Поисковые запросы

```text
- "assert failed: update_dynamic_partitions"
- "ERROR: 1"
- "Block device cust size is too small (expected 872415232, got 871366656)"
- "Tulip bootloop to recovery fix F2FS"
- "Redmi Note 6 Pro dynamic partitions"
- "fastboot flash recovery tulip"
- "fastboot boot recovery.img"
- "fastboot getvar anti tulip"
```

---

<div align="center">

### 📣 Telegram Community — **NexCore PC**

[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC_%7C_@nexcorepc-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)

Android tuning, PC performance & software releases: **[https://t.me/nexcorepc](https://t.me/nexcorepc)**

</div>
