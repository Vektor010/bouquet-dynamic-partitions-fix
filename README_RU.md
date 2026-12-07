[🇺🇸 English Version](README.md) | **🇷🇺 Русский** | [🇷🇺 Подробные гайды](docs/ru/README.md) | [🇬🇧 English Guides](docs/en/README.md)

# Redmi Note 6 Pro (`tulip`) — исправление динамических разделов (`Error 1`), F2FS и гайд по Android 15–17

<div align="center">
  <img src="assets/branding/cyber_60fps_tulip_banner.svg" alt="Tulip Dynamic Partitions Fix — Redmi Note 6 Pro Android 15–17" width="100%"/>
  <br/><br/>

  [![Release](https://img.shields.io/badge/Release-v2.3.0-10B981?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest)
  [![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)
  [![Device](https://img.shields.io/badge/Device-Redmi%20Note%206%20Pro%20(tulip)-8B5CF6?style=for-the-badge)](#-совместимость-устройства-и-android)
  [![SoC](https://img.shields.io/badge/SoC-Snapdragon%20636%20(SDM636)-orange?style=for-the-badge)](#-совместимость-устройства-и-android)
  [![Android](https://img.shields.io/badge/Android-15%20%7C%2016%20%7C%2017-00F0FF?style=for-the-badge)](#-совместимость-устройства-и-android)
</div>

Открытый инструментарий и подробное руководство для установки кастомных прошивок **Android 15, Android 16 и Android 17** на **Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636)** через **OrangeFox** или **TWRP Recovery**: исправление ошибки **`Error 1: Block device cust size is too small`** и вечной перезагрузки в рекавери (**`F2FS Bootloop`**).

---

## 📑 Содержание

- [Кратко и понятно: в чём проблема](#-кратко-и-понятно-в-чём-проблема)
- [Совместимость устройства и Android](#-совместимость-устройства-и-android)
- [Что проект исправляет (и чего НЕ делает)](#-что-проект-исправляет-и-чего-не-делает)
- [Быстрый старт для новичков](#-быстрый-старт-для-новичков)
- [Выбор нужного руководства](#-выбор-нужного-руководства)
- [Автоматический и ручной патчер прошивки](#-автоматический-и-ручной-патчер-прошивки)
- [Главные команды Fastboot](#-главные-команды-fastboot)
- [Установка Recovery и исправление F2FS Bootloop](#-установка-recovery-и-исправление-f2fs-bootloop)
- [Решение проблем и FAQ](#-решение-проблем-и-faq)
- [Бэкап и откат на сток](#-бэкап-и-откат-на-сток)
- [Портирование, ядра и отчёты разработчикам](#-портирование-ядра-и-отчёты-разработчикам)
- [Структура репозитория и благодарности](#-структура-репозитория-и-благодарности)

---

## 💡 Кратко и понятно: в чём проблема

При прошивке кастомных **Android 15–17 ROM** на **Redmi Note 6 Pro (`tulip`)** почти все сталкиваются с двумя проблемами:

1. **Установка обрывается с `Error 1: Block device cust size is too small`:**  
   Разработчики часто собирают один общий ZIP-архив **`bouquet`** сразу для **Redmi Note 5 Pro (`whyred`)** и **Redmi Note 6 Pro (`tulip`)**. Железо у них почти одинаковое (**Snapdragon 636**), но раздел `cust` у `whyred` равен **`832` МиБ (`872 415 232` байт)**, а у `tulip` с завода — **`830.8` МиБ (`871 366 656` байт)**, то есть ровно на `1` МиБ (`1 048 576` байт) меньше. Проверка `liblp` видит нехватку и прерывает установку с **Error 1**.
2. **Прошивка поставилась, но телефон перезагружается обратно в Recovery (`F2FS Bootloop`):**  
   Современные прошивки с ядром **Linux 4.19** используют шифрование **`fscrypt v2`** на разделе `/data`. Если раздел `/data` остался в старой `ext4`, системный демон `vold` не может его смонтировать при старте, и телефон уходит обратно в рекавери. Перевод `Data` и `Cache` в **F2FS** и `Format Data` полностью решают проблему.

```mermaid
flowchart LR
    A["Прошивка ZIP в OrangeFox/TWRP"] --> B{"Error 1: cust size too small?"}
    B -- "Да (872 415 232 > 871 366 656)" --> C["Патч ZIP на ПК (Автопатчер или HxD + SHA-256)"]
    C --> D["Прошить *-tulip-fixed.zip"]
    B -- "Нет (Status 0 / Успешно)" --> D
    D --> E["Перевести Data и Cache в F2FS + Format Data ('yes')"]
    E --> F["Перезагрузка в систему (первый старт 2-5 мин)"]
```

---

## 📱 Совместимость устройства и Android

| Категория | Проверенные данные | Примечание |
| :--- | :--- | :--- |
| **Поддерживаемое устройство** | **Xiaomi Redmi Note 6 Pro** (`tulip`, `twolip`) | **Snapdragon 636 (`SDM636`)**, Adreno 509, `3/4/6 ГБ` ОЗУ, `32/64 ГБ` eMMC 5.1, `A-only` (без A/B слотов), `ARB 4` |
| **Проверенные на железе ROM (Android 17)** | **VoltageOS 6.0** (`v4`, `v7`, `v11`) • **Project Infinity-X** (`v4.2`, `v4.3` от 07.12 Vanilla) | Проверены напрямую на физическом `tulip` (`4/64 ГБ`, ядра `SanKernel 1.2.1` и `SouthWest-NG 0.23.0`) |
| **Совместимые по схеме ROM (Android 15–17)** | Прочие `bouquet`/`whyred` прошивки с **Retrofit Dynamic Partitions** (`Android 15`, `16`, `17`) | Патчер применим, если `unsparse_super_empty.img` / `super_dummy.img` содержит размер `whyred` (`872415232` байт) |
| **Несовместимые устройства** | Redmi Note 7 (`lavender`), Redmi Note 7 Pro (`violet`), Redmi Note 5A (`ugglite`/`ugg`), MediaTek | **Не применяйте** этот инструментарий на устройствах с заводским `super` или MediaTek |

---

## 🎯 Что проект исправляет (и чего НЕ делает)

### ✅ Что исправляет проект:
1. **`Error 1` при `update_dynamic_partitions`:** безопасно правит `unsparse_super_empty.img` и `super_dummy.img` внутри ZIP (`872 415 232` -> `871 366 656` байт) и пересчитывает контрольные суммы **SHA-256** заголовка `LpMetadataHeader`.
2. **Бутлуп в Recovery (`F2FS Bootloop`):** пошаговая инструкция перевода `Data`/`Cache` в **F2FS** (в том числе через консоль при отсутствии GUI).
3. **Проблемы Fastboot на Windows:** подписанные драйверы Xiaomi и Google с исправленным запуском от администратора (`fltmc`) и обход обрывов на USB 3.0 AMD Ryzen.
4. **Тормоза на 4 ГБ ОЗУ и фиксы A17:** обратимый скрипт настройки (`2.5 ГБ` ZRAM, отключение блюра, `schedutil`/`mq-deadline`), а также проверенные на железе патчи **ИК-порта (`/dev/spidev7.1`)** и **`init.uclamp.rc`**.

### ❌ Чего проект НЕ делает:
* **Не** разблокирует загрузчик (нужен уже разблокированный bootloader).
* **Не** меняет физические границы разделов GPT на eMMC (`parted`/`gdisk` не используются).
* **Не** трогает критические разделы загрузчика (`xbl`, `tz`, `rpm`, `aboot`) и не обходит блокировки FRP/Mi Account.

> [!CAUTION]
> **ОБЯЗАТЕЛЬНОЕ ПРЕДУПРЕЖДЕНИЕ О ПОТЕРЕ ДАННЫХ И ЗАЩИТЕ РАЗДЕЛОВ:**  
> 1. Переход на динамические разделы и **F2FS** требует операции **Format Data** (`yes`), которая **полностью стирает внутреннюю память**. Сохраните личные файлы на ПК или MicroSD заранее!  
> 2. **НИКОГДА не стирайте `Cust` (`/dev/block/mmcblk0p63`), `Persist` и `Modem` (`EFS`)** в рекавери! Форматирование `Cust` не лечит Error 1, а удаление `EFS`/`Persist` лишит телефон IMEI, связи, Wi-Fi и датчиков.

---

## ⚡ Быстрый старт для новичков

1. **Сделайте резервные копии:** перенесите фото/файлы на ПК и в Recovery сохраните **`EFS`**, **`Persist`**, **`Modem`** и **`Boot`** на MicroSD или USB-OTG ([Инструкция по бэкапу](docs/ru/BACKUP_AND_RESTORE.md)).
2. **Установите драйверы Windows** ([`drivers\install_drivers.cmd`](drivers/README.md) от имени администратора) и установите динамическое рекавери (`OrangeFox R11.1+` — [Установка Recovery](docs/ru/RECOVERY_INSTALLATION.md)).
3. **Подготовьте ZIP прошивки:** если установка выдаёт `Error 1`, перетащите ZIP прошивки на [`scripts\patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) — рядом создастся `*-tulip-fixed.zip` ([Автопатчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md)).
4. **Установите прошивку** в OrangeFox (`Files` или `Menu ➔ ADB Sideload ➔ adb sideload ...`) и дождитесь `Status 0` / `Success`.
5. **Устраните F2FS-бутлуп (НЕ перезагружайтесь сразу!):** `Menu ➔ Manage Partitions` ➔ **Data** в **F2FS**, **Cache** в **F2FS** ➔ `Wipe ➔ Format Data` ➔ введите `yes`.
6. **Нажмите `Reboot System`** — первая загрузка длится `2–5` минут.

---

## 🧭 Выбор нужного руководства

| Ваша задача / ошибка | Какой гайд открыть | Уровень |
| :--- | :--- | :--- |
| **«Я новичок, впервые ставлю прошивку»** | [Быстрый старт](docs/ru/GETTING_STARTED.md) • [Единый гайд A17](docs/ru/FULL_TULIP_A17_GUIDE.md) | Новичкам |
| **«Вылетает Error 1: Block device cust size is too small»** | [Автоматический патчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md) • [Ручной патч](docs/ru/MANUAL_PATCH_GUIDE.md) | Всем |
| **«После прошивки снова грузится Recovery»** | [Каталог ошибок и решений](docs/ru/ERRORS_AND_SOLUTIONS.md) | Всем |
| **«Как поставить OrangeFox/TWRP или починить Fastboot?»** | [Установка Recovery](docs/ru/RECOVERY_INSTALLATION.md) • [Справочник Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md) | Всем |
| **«Как устроены GPT, `cust`, `super` и Tulip vs Whyred»** | [Устройство разделов](docs/ru/PARTITIONS_EXPLAINED.md) • [Совместимость](docs/ru/DEVICE_COMPATIBILITY.md) | Всем |
| **«Портирую с `whyred` или собираю ROM из исходников»** | [Гайд по порту уровня v7](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md) • [Сборка из исходников](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md) | Портерам/Сборщикам |

---

## 🛠️ Автоматический и ручной патчер прошивки

* **Автопатчер (Windows без Python и 7-Zip):** [`scripts/patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) использует встроенный обработчик `.NET` (а [`patch_tulip_dynamic_rom.py`](scripts/patch_tulip_dynamic_rom.py) работает и на Linux):
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\rom-bouquet.zip"
  ```
* **Ручной патч (HxD + SHA-256):** замените little-endian байты `00 00 00 34 00 00 00 00` (`872 415 232`) на `00 00 F0 33 00 00 00 00` (`871 366 656`) в `unsparse_super_empty.img` / `super_dummy.img` и пересчитайте SHA-256 заголовка `0PLA` ([подробная инструкция](docs/ru/MANUAL_PATCH_GUIDE.md)).

---

## ⚡ Главные команды Fastboot

`tulip` — устройство **`A-only`** (без слотов `_a`/`_b`) с защитой **Anti-Rollback 4 (`ARB 4`)**. Подключайте в порт **USB 2.0**:

```powershell
fastboot devices               # Проверка связи с ПК
fastboot getvar product        # Должно быть: tulip (или twolip)
fastboot oem device-info       # Должно быть: Device unlocked: true
fastboot getvar anti           # Должно быть: anti: 4 (НЕ шейте старые MIUI ARB 3!)
fastboot flash recovery recovery.img   # Запись Recovery в раздел
fastboot boot recovery.img     # Мгновенный вход в Recovery (чтобы MIUI не затёрла его)
```

---

## 📲 Установка Recovery и исправление F2FS Bootloop

1. Установите актуальный **OrangeFox R11.1+** с поддержкой динамических разделов ([подробнее](docs/ru/RECOVERY_INSTALLATION.md)).
2. Прошейте ZIP через MicroSD/OTG или **`ADB Sideload`** (`adb sideload "путь\к\ROM-tulip-fixed.zip"`). *(OrangeFox R11.1 не расшифровывает `/data` от Android 17 `fscrypt v2` — имена со случайными символами в `/sdcard` до формата нормальны).*
3. **Перед перезагрузкой:** `Menu ➔ Manage Partitions` ➔ **Data** в **F2FS** и **Cache** в **F2FS** ➔ `Wipe ➔ Format Data` (`yes`) ➔ `Reboot System`.

---

## 🚨 Решение проблем и FAQ

| Ошибка / Вопрос | Причина | Решение |
| :--- | :--- | :--- |
| `Block device cust size is too small (expected 872415232, got 871366656)` | Архив `bouquet` ждёт `cust` 832 МБ от `whyred`, на `tulip` — 830.8 МБ | Пропатчите ZIP через [`scripts\patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) |
| После прошивки телефон снова грузит OrangeFox/TWRP | `/data` остался в `ext4`, `vold` не может смонтировать `fscrypt v2` | Переключите **Data** и **Cache** в **F2FS** + **Format Data** (`yes`) |
| `Logical partition metadata has invalid checksum` | Ручная правка hex без пересчёта SHA-256 в `LpMetadataHeader` | Перепатчить оригинальный ZIP автопатчером |
| `fastboot devices` пустой / `.bat` пишет `Access is denied` | Нет прав администратора, драйвера или баг USB 3.0 на AMD Ryzen | Запустите [`drivers\install_drivers.cmd`](drivers/README.md) **от имени администратора** в порту **USB 2.0** |
| OrangeFox R12 висит на лого / `Fox Addons` пишет `File doesn't exist` | Зависание некоторых сборок R12 или установка аддона без полного ZIP | Используйте проверенный **OrangeFox R11.1+** и шейте `Magisk*.zip` через **Install** |
| Есть ли NFC и может ли патчер окирпичить? | **NFC аппаратно отсутствует.** Патчер правит только `.zip` на ПК | Подробности в [FAQ (RU)](docs/ru/FAQ.md) и [Каталоге ошибок](docs/ru/ERRORS_AND_SOLUTIONS.md) |

---

## 💾 Бэкап и откат на сток

* Перед прошивкой сохраните **`EFS`**, **`Persist`**, **`Modem`** и **`Boot`** в Recovery (`Menu ➔ Backup`). Для бэкапа и отката `boot.img` с ПК также есть [`scripts/tulip_diag.ps1`](scripts/tulip_diag.ps1).
* Для отмены `optimize_android17.ps1` запустите `.\scripts\restore_android17.ps1`.
* В **MiFlash** при откате на стоковую MIUI всегда выбирайте **`clean all`** (`flash_all.bat`), **НИКОГДА не выбирайте `clean all and lock`**! Подробнее: [Резервное копирование и откат](docs/ru/BACKUP_AND_RESTORE.md).

---

## 🔧 Портирование, ядра и отчёты разработчикам

| Материал | Содержимое |
| :--- | :--- |
| **[Пакет проверенных A17-фиксов (`v11` / InfX `v4.3`)](patches/tulip-a17-v11-fixes/README.md)** | Готовые шаблоны рабочего **ИК-порта (`/dev/spidev7.1`)**, [`init.uclamp.tulip.rc`](patches/tulip-a17-v11-fixes/init.uclamp.tulip.rc) (вывод `surfaceflinger` из `0-3`), отчёт по `UFFD GC`/`MMAP_TRYLOCK`, `supports_background_blur=0`, `gps.conf`, `dexpreopt`. |
| **[Гайды по порту и сборке (`v7`/`v8`/`v9`)](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md)** | [Порт для новичков](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md), [Сборка из исходников](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md), [`tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md), [`tulip-v9-reference/`](patches/tulip-v9-reference/README.md), [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip). |
| **[Ядра и сводный отчёт A17](kernels/README.md)** | [`kernels/`](kernels/README.md) (`SanKernel 1.2.1` + аудит `.config` `SouthWest-NG-0.23.0`) и **[Сравнение VoltageOS v11 vs Infinity X v4.3](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)**. |
| **[Диагностика и тесты](scripts/tulip_regression_suite.ps1)** | [`tulip_diag.ps1`](scripts/tulip_diag.ps1), [`tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1), [`scripts/bench/Run-TulipBenchmark.ps1`](scripts/bench/Run-TulipBenchmark.ps1) и дампы [`diagnostics/`](diagnostics/). |

---

## 📁 Структура репозитория и благодарности

Полное дерево файлов описано в [README.md](README.md#-project-structure).
* **Автор проекта:** [@Vektor010](https://github.com/Vektor010) ([Telegram: NexCore PC](https://t.me/nexcorepc)).
* **Благодарности:** `INFIYOP` / `@user_why_red` (`San-Kernel`), разработчикам `SouthWest-NG`, `LineageOS` SDM660, командам `OrangeFox` / `TWRP`, `osm0sis` (`AnyKernel3`), `amarullz` (`AROMA`) и тестерам сообщества `tulip`.
* **Участие в развитии:** см. [CONTRIBUTING.md](CONTRIBUTING.md) и [SECURITY.md](SECURITY.md).
