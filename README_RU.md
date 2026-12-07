[🏠 Главная](README.md) › **🇷🇺 Русский** › **Redmi Note 6 Pro (Tulip) — Android 15–17**

# 📱 Xiaomi Redmi Note 6 Pro (Tulip) — Retrofit Dynamic Partitions, F2FS и оптимизация Android 15–17

<div align="center">
  <img src="assets/branding/cyber_60fps_tulip_banner.svg" alt="Tulip Dynamic Partitions Fix — Redmi Note 6 Pro Android 15–17" width="100%"/>
  <br/><br/>

  [![Release](https://img.shields.io/badge/Release-v2.3.0-10B981?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest)
  [![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)
  [![Device](https://img.shields.io/badge/Device-Redmi%20Note%206%20Pro%20(Tulip)-8B5CF6?style=for-the-badge)](#-паспорт-совместимости)
  [![Android](https://img.shields.io/badge/Android-15%20%7C%2016%20%7C%2017-00F0FF?style=for-the-badge)](#-паспорт-совместимости)
</div>

---

## 📋 Паспорт совместимости

| Параметр | Значение / Статус | Примечание и источники |
| :--- | :--- | :--- |
| **Смартфон и кодовое имя** | `Xiaomi Redmi Note 6 Pro` (`tulip`, `twolip`) | Архитектура `A-only`, загрузчик Qualcomm LK (`[VERIFIED-A17]`) |
| **Платформа и графика** | `Qualcomm Snapdragon 636` (`SDM636`), `Adreno 509` | ОЗУ `3 / 4 / 6 ГБ`, память `eMMC 5.1`, заводской `cust` = `871 366 656` Б (`[VERIFIED-A17]`) |
| **Поддерживаемые ОС** | `Android 15`, `Android 16`, `Android 17` | Проверено на `Project Infinity-X v4.2 (bouquet)` + ядро `Linux 4.19 CIP` (`[VERIFIED-A17]`) |
| **Среда прошивки (телефон)** | `Fastboot`, `OrangeFox`, `TWRP`, `AOSP Recovery` | Для `F2FS` и `fscrypt v2` нужен образ Recovery с поддержкой ядра `4.19` (`[SOURCE-VERIFIED]`) |
| **Среда управления (ПК)** | `Windows 10 / 11` (`PowerShell 5.1+`, `cmd`), `Linux` | Автономный патчер на `.NET` работает без `Python` и `7-Zip` (`[VERIFIED-WIN11]`) |
| **Официальные инструменты** | [Google Platform-Tools](https://developer.android.com/tools/releases/platform-tools) • [OrangeFox](https://orangefox.download/device/tulip) • [Релизы проекта](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest) | Подписанные драйверы `Xiaomi` и `Google` включены в [`drivers/`](drivers/README.md) (`[DOC-VERIFIED]`) |

---

## 📑 Содержание

- [🎯 Что будем делать](#goal)
- [💡 Для чего это нужно простыми словами](#why)
- [📋 Что понадобится и где скачать](#prep)
- [🛠 Пошаговая инструкция](#steps)
- [💻 Команды с объяснением](#commands)
- [📸 Ожидаемый результат](#result)
- [✅ Как проверить, что всё работает](#verify)
- [↩️ Как безопасно отменить изменения](#rollback)
- [🔧 Портирование, ядро с разгоном и сборка ROM](#porting)
- [❓ Частые ошибки и способы решения](#faq)

---

<a id="goal"></a>
## 🎯 Что будем делать

Мы подготовим **Xiaomi Redmi Note 6 Pro (`tulip`)** и ПК на Windows к безошибочной установке современных кастомных прошивок **Android 15–17**, устраним две критические ошибки прошивки и ускорим работу системы на 4 ГБ ОЗУ:

1. Установим подписанные USB-драйверы для режимов `Fastboot` и `ADB` с исправленным скриптом повышения прав.
2. Прошьём и безопасно запустим кастомное `Recovery` (`OrangeFox` / `TWRP`) с поддержкой динамических разделов.
3. Исправим ошибку `Error 1: Block device cust size is too small` внутри ZIP-архива прошивки с пересчётом контрольных сумм `SHA-256`.
4. Переведём разделы `/data` и `/cache` в файловую систему `F2FS` (в том числе через консоль, если в `Recovery` от прошивки нет графического меню смены ФС).
5. Устраним программные тормоза интерфейса за счёт рабочего `ZRAM` (`2.5 ГБ LZ4`), настройки порогов планировщика, отключения блюра и анимаций.

> [!CAUTION]
> Перед переходом на динамические прошивки и форматированием в `F2FS` **обязательно** сохраните все личные файлы на ПК и сделайте резервную копию разделов `EFS` (`modemst1`, `modemst2`, `fsc`, `fsg`), `Modem`, `Persist` и текущего `boot`. Операция `Format Data` полностью очищает внутреннюю память телефона.

---

<a id="why"></a>
## 💡 Для чего это нужно простыми словами

<div align="center">
  <img src="assets/branding/cyber_60fps_partitions.svg" alt="Схема Retrofit Dynamic Partitions и исправления Error 1 на Tulip" width="100%"/>
</div>

Чтобы уверенно прошивать смартфон, полезно понимать несколько терминов, с которыми вы столкнётесь:

- **`GPT` (GUID Partition Table)** — таблица разметки внутренней флеш-памяти `eMMC`, которая задаёт точные границы разделов (`boot`, `recovery`, `system`, `cust`, `userdata`).
- **`Retrofit Dynamic Partitions` и `super`** — начиная с Android 10, разделы системы стали виртуальными и живут внутри одного общего пула `super`. Поскольку на Redmi Note 6 Pro (`2018` год) заводского раздела `super` нет, разработчики программно объединяют физические разделы `system` и `cust` в виртуальную группу `qti_dynamic_partitions`.
- **`cust` и `liblp` (`Error 1`)** — многие свежие прошивки собирают общим архивом сразу для двух родственных смартфонов (`bouquet` = `whyred` + `tulip`). Но на Redmi Note 5 Pro (`whyred`) раздел `cust` равен `872 415 232` байт (`832` МиБ), а на Redmi Note 6 Pro (`tulip`) — `871 366 656` байт (`830.8` МиБ). Библиотека `liblp` при установке проверяет размер из файла `unsparse_super_empty.img`, видит нехватку 1 МиБ и обрывает прошивку с ошибкой `Error 1`.
- **`F2FS` и `fscrypt v2`** — быстрая файловая система для флеш-памяти (`Flash-Friendly File System`) и современный стандарт шифрования пользовательских данных в Android 15–17 на ядре `Linux 4.19`. Если оставить `/data` в старой `ext4`, служба монтирования `vold` не сможет расшифровать раздел при старте, и телефон уйдёт в вечную перезагрузку обратно в `Recovery`.
- **`Fastboot` и `ADB`** — два сервисных протокола связи телефона с ПК: `Fastboot` работает на уровне загрузчика (до запуска Android, используется для прошивки `recovery` и `boot`), а `ADB` (`Android Debug Bridge`) работает внутри `Recovery` или загруженной ОС.
- **`ARB 4` (Anti-Rollback)** — аппаратный предохранитель Xiaomi. На `tulip` установлен уровень `4`, поэтому нельзя прошивать старые официальные архивы MIUI с индексом `ARB 3` или ниже — это приводит к жёсткой блокировке устройства (`EDL 9008`).
- **`ZRAM` и `KernelSU`** — сжатый файл подкачки в оперативной памяти (позволяет 4 ГБ ОЗУ вмещать больше приложений без фризов) и современный `root`-менеджер на уровне ядра, позволяющий автоматически применять настройки при старте через `/data/adb/service.d/`.

---

<a id="prep"></a>
## 📋 Что понадобится и где скачать

1. **Инструменты этого репозитория:** скачайте готовый релиз [`Tulip-Dynamic-Partitions-Fix`](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest) или клонируйте репозиторий (`git clone https://github.com/Vektor010/tulip-dynamic-partitions-fix.git`).
2. **Утилиты `ADB` и `Fastboot`:** официальный пакет [Google Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) (распакуйте в папку `adb\` рядом с репозиторием или добавьте в системный `PATH`).
3. **Драйверы для Windows:** уже лежат в папке [`drivers/`](drivers/README.md) (`xiaomi_usb_driver`, `google_usb_driver` и установщик `install_drivers.cmd`).
4. **Динамическое `Recovery`:** актуальный образ `OrangeFox` или `TWRP` с поддержкой `ro.boot.dynamic_partitions=true` и ядра `4.19` для `tulip` (файл `recovery.img`, извлечённый из архива рекавери).
5. **Архив прошивки (ROM):** выбранный кастомный `Android 15–17` для `tulip` / `bouquet` и, при необходимости, патченный через `scripts\patch_tulip_dynamic_rom.ps1`.
6. **Оборудование:** разблокированный загрузчик (`Device unlocked: true`), заряд АКБ от `50%`, качественный кабель `Micro-USB`.

> [!TIP]
> На материнских платах **AMD Ryzen** (B450 / B550 / X570 и новее) подключайте телефон **только в чёрный порт USB 2.0** на задней панели ПК или через недорогой USB 2.0-хаб — порты USB 3.0/3.1 на AMD часто обрывают обмен по протоколу `Fastboot`.

---

<a id="steps"></a>
## 🛠 Пошаговая инструкция

### Шаг 1. Установка драйверов на ПК
1. Откройте папку [`drivers\`](drivers/README.md) и запустите `install_drivers.cmd` (двойным кликом — скрипт проверит права через `fltmc` без зависимости от службы `LanmanServer`).
2. Дождитесь автоматической установки `Xiaomi USB Driver`.
3. На шаге установки `Google USB Driver`, если Windows покажет окно безопасности с издателем `Google LLC`, нажмите **«Установить»**.

### Шаг 2. Прошивка и первый вход в `OrangeFox` / `TWRP`
1. Выключите смартфон, зажмите **Громкость Вниз + Питание** на 5–7 секунд до появления надписи `FASTBOOT` и подключите его к порту USB 2.0.
2. Проверьте модель, статус загрузчика и индекс `ARB 4`, прошейте `recovery.img` и сразу выполните прямую загрузку в него (команды приведены в блоке [💻 Команды с объяснением](#commands)).
3. В интерфейсе `OrangeFox` сделайте резервную копию `EFS`, `Modem` и `Persist` на карту памяти `MicroSD` или `USB-OTG`: `Menu ➔ Backup`.

> [!NOTE]
> Если в `OrangeFox` папка `/sdcard` показывает имена со случайными символами, данные **не сломаны** — просто текущая сборка рекавери не расшифровывает `fscrypt v2` от Android 17. Прошивайте ZIP-архивы через `ADB Sideload`, `MicroSD` или `USB-OTG`.

### Шаг 3. Патч архива прошивки (если прошивка `bouquet`)
1. Передайте путь к скачанному ZIP прошивки в скрипт `scripts\patch_tulip_dynamic_rom.ps1`.
2. Скрипт работает даже на чистой Windows без `Python` и `7-Zip` (встроенный обработчик на `.NET`) и создаст рядом готовый файл `*-tulip-fixed.zip`.
3. Если вы перепаковываете ZIP вручную, всегда выделяйте **внутренние файлы и папки** (`META-INF`, `boot.img`, `system.*`), а не сам внешний каталог, и сохраняйте архив в формате `.zip` со сжатием `Store` или `Fast`.

### Шаг 4. Прошивка ROM и перевод разделов в `F2FS`
1. В `OrangeFox` перейдите в `Files` (или `Menu ➔ ADB Sideload ➔ Swipe`) и установите подготовленный `*-tulip-fixed.zip`.
2. **Не перезагружайтесь в систему сразу после установки!** Переключите файловую систему разделов `Data` и `Cache`:
   - В `OrangeFox`: `Menu ➔ Manage Partitions ➔ Data ➔ Change FS ➔ F2FS ➔ Swipe`, затем `Cache ➔ Change FS ➔ F2FS ➔ Swipe`.
   - В `TWRP`: `Wipe ➔ Advanced Wipe ➔ Data ➔ Repair or Change File System ➔ Change File System ➔ F2FS ➔ Swipe`, затем то же самое для `Cache`.
3. Выполните финальную очистку: `Wipe ➔ Format Data`, введите `yes` и подтвердите, затем нажмите `Reboot System`.

> [!IMPORTANT]
> **Что делать, если поставилось `AOSP / Lineage Recovery` от самой прошивки, где нет меню `Change FS`?**
> - **Вариант А (проще всего):** перезагрузитесь в `Fastboot` (`Reboot to bootloader`) и временно запустите `OrangeFox` в оперативной памяти командой `fastboot boot recovery.img` (она не затирает рекавери прошивки). В открывшемся `OrangeFox` переведите `Data` и `Cache` в `F2FS` и сделайте `Format Data`.
> - **Вариант Б (через консоль):** включите `ADB` в рекавери (`Apply update ➔ Apply from ADB` или в меню разработчика рекавери) и отформатируйте разделы вручную через `make_f2fs` (см. блок ниже).

---

<a id="commands"></a>
## 💻 Команды с объяснением

> [!TIP]
> Все блоки ниже разделены строго по средам выполнения (`Windows PowerShell`, `Fastboot`, `Recovery ADB Shell`, `Android ADB`) — каждый блок можно копировать и выполнять целиком без смешивания сред.

### 1. Патч архива прошивки (среда: ПК `Windows PowerShell`)

```powershell
# Автоматически исправляет размер cust (872415232 -> 871366656) и пересчитывает SHA-256
# Работает как с Python/7-Zip, так и на встроенном .NET без сторонних программ
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROM\YourRom-bouquet.zip"
```

### 2. Проверка загрузчика, прошивка и запуск `Recovery` (среда: ПК `Fastboot`)

```powershell
# 1. Проверяем подключение, кодовое имя и защиту Anti-Rollback (должно быть anti: 4)
.\adb\fastboot.exe devices
.\adb\fastboot.exe getvar product
.\adb\fastboot.exe getvar anti
.\adb\fastboot.exe oem device-info

# 2. Записываем кастомное рекавери и сразу запускаем его в ОЗУ (защита от перезаписи MIUI)
.\adb\fastboot.exe flash recovery .\recovery\recovery.img
.\adb\fastboot.exe boot .\recovery\recovery.img
```

### 3. Установка прошивки через `ADB Sideload` (среда: ПК `Recovery ADB`)

```powershell
# На телефоне предварительно включите режим "ADB Sideload" в меню Recovery
.\adb\adb.exe sideload "C:\ROM\YourRom-bouquet-tulip-fixed.zip"
```

### 4. Форматирование `Data` и `Cache` в `F2FS` без графической оболочки (среда: `Recovery ADB Shell`)

```sh
# 1. Размонтируем разделы перед форматированием
umount /data 2>/dev/null || true
umount /cache 2>/dev/null || true

# 2. Форматируем userdata (с поддержкой fscrypt-шифрования) и cache в F2FS
make_f2fs -g android -f -O encrypt,extra_attr,inode_checksum,sb_checksum /dev/block/bootdevice/by-name/userdata
make_f2fs -g android -f -O extra_attr,inode_checksum,sb_checksum /dev/block/bootdevice/by-name/cache

# 3. Проверяем тип файловой системы
blkid /dev/block/bootdevice/by-name/userdata /dev/block/bootdevice/by-name/cache
```

### 5. Ускорение Android 17 после первого запуска (среда: ПК `Windows PowerShell` при активном `ADB Root`)

```powershell
# Отключает анимации (0) и блюр, запускает ZRAM 2.5 ГБ LZ4, настраивает планировщик и ART speed
powershell -ExecutionPolicy Bypass -File .\scripts\optimize_android17.ps1
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

- **`Fastboot` после проверки и прошивки `[VERIFIED-A17]`:**
  ```text
  product: tulip
  anti: 4
  (bootloader) Device unlocked: true
  Sending 'recovery' (43300 KB)  OKAY
  Writing 'recovery'             OKAY
  Booting                        OKAY
  ```
- **Установка пропатченного ZIP в `Recovery` `[SOURCE-VERIFIED]`:** завершается с `Success` / `Process ended with signal: 0` без `Error 1`.
- **После применения `optimize_android17.ps1` на `Project Infinity-X v4.2` (`Android 17`, `Linux 4.19 CIP`) `[VERIFIED-A17]`:**
  - `ZRAM` активен: `2560` МБ со сжатием `lz4` (`/dev/block/zram0`, приоритет `32758`),
  - пороги миграции планировщика снижены с `96 / 90` до `75 / 55` (чтобы потоки интерфейса подключали быстрые ядра `cpu4–7`),
  - при прокрутке `Settings` (`60` Гц, порог кадра `16.67` мс) медиана времени кадра снизилась с **`25` мс** до **`16` мс**, `90th percentile` — с **`34` мс** до **`19` мс**, а доля `Janky frames (legacy)` упала с **`43.30%`** до **`8.24%`**.

---

<a id="verify"></a>
## ✅ Как проверить, что всё работает

Запустите из ПК в загруженном `Android 17` (среда: `Windows PowerShell` / `ADB`):

```powershell
# Проверяем активный ZRAM, файловую систему /data и /cache (f2fs), настройки блюра/анимаций и пороги планировщика
.\adb\adb.exe shell "cat /proc/swaps; mount | grep -E ' /data | /cache '; settings get global disable_window_blurs; settings get global window_animation_scale; sysctl kernel.sched_downmigrate kernel.sched_upmigrate"
```

Признаки полностью исправной конфигурации:
- в `/proc/swaps` присутствует строка `/dev/block/zram0` размером `2621436` КБ (`~2.5` ГБ);
- `/data` и `/cache` смонтированы с типом `f2fs`;
- `disable_window_blurs` = `1`, `window_animation_scale` = `0`;
- на совместимых ядрах `kernel.sched_downmigrate = 55`, `kernel.sched_upmigrate = 75`.

Дополнительный полный аудит системы можно снять в один клик:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\collect_android17_optimized.ps1
```

---

<a id="rollback"></a>
## ↩️ Как безопасно отменить изменения

1. **Откат оптимизаций `optimize_android17.ps1` (среда: ПК `Windows PowerShell`):**
   ```powershell
   # Возвращает скрытые для user 0 пакеты, анимации 1.0, блюр, стоковые пороги планировщика и удаляет скрипт из service.d
   powershell -ExecutionPolicy Bypass -File .\scripts\restore_android17.ps1
   ```
2. **Откат тестового ядра на сохранённый бэкап `boot.img` и `vbmeta.img` (среда: ПК `Fastboot`):**
   ```powershell
   .\adb\fastboot.exe flash boot .\backups\boot_backup.img
   .\adb\fastboot.exe flash vbmeta .\backups\vbmeta_backup.img
   .\adb\fastboot.exe reboot
   ```
3. **Возврат на классическую прошивку (`Android 10–13` / `MIUI`):** подробная инструкция по бэкапу и откату приведена в [`docs/ru/BACKUP_AND_RESTORE.md`](docs/ru/BACKUP_AND_RESTORE.md).

> [!WARNING]
> Никогда не прошивайте через `Fastboot` или `EDL` старые заводские образы MIUI с индексом `ARB 3` на аппарат с `anti: 4` — это приведёт к необратимой блокировке загрузчика (`hard brick`).

---

<a id="porting"></a>
## 🔧 Портирование, ядро с разгоном и сборка чистых ROM

Когда базовая прошивка и восстановление понятны, здесь собрано всё для тех, кто хочет **довести порт до уровня VoltageOS v7**, поставить **ядро с разгоном** или **собирать ROM из исходников без мусора**:

| Сценарий | Что открыть | Что внутри |
|---|---|---|
| **Порт `whyred -> tulip` с нуля (вручную или патчами)** | **[`PORTING_TO_V7_BEGINNER_GUIDE.md`](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md)** | Подробная инструкция для новичков: как **самостоятельно вручную** распаковать образы, почистить `whyred`, отключить блюр, поправить `PowerHAL`, `schedutil`, eMMC (`mq-deadline`/`kyber`) и термоконтроль без наших скриптов, либо с готовыми патчами. |
| **Сборка ROM из исходников (`device/xiaomi/tulip`)** | **[`ROM_BUILDER_SOURCE_GUIDE.md`](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md)** | Как сразу на этапе компиляции вырезать `whyred`-библиотеки/оверлеи, вшить `powerhint_636.json`, `Thermal HAL`, `tulip_cust` и `WITH_DEXPREOPT` (включая `Aperture`). |
| **Ядра с разгоном (`SanKernel 1.2.1`) и таблица сравнения** | **[`kernels/`](kernels/README.md)** ([`boot-2.2GHz-perf-noroot.img`](kernels/boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img) • [`AROMA ZIP`](kernels/SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip)) | Лучшее повседневное ядро `2.2 GHz Perf-noroot` (`v7`), AROMA-установщик (`2.2/2.45 GHz` + root) и подробная таблица сравнения **Сток vs `2.45 ГГц` vs `2.2 ГГц`**. |
| **Готовые конфиги, A17-фиксы и ZIP-патч** | **[`tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md)** • **[`tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md)** • **[`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip)** | Готовые `powerhint_636.json`, фикс ИК-порта (`/dev/spidev7.1`), `init.uclamp.tulip.rc`, `thermal-engine-tulip.conf`, шаблон `v9` и recovery-патч. |
| **Тесты A17 (`VoltageOS v11` vs `Infinity X 4.3`)** | **[`Сводный отчёт A17`](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** • **[`tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1)** • **[`tulip_diag.ps1`](scripts/tulip_diag.ps1)** | Замеры интерфейса (`1.0x`/`0.5x`), нагрузка ОЗУ (7 приложений, `0` выгрузок), термостресс 60 с, аудит ядра `SouthWest-NG` и бэкап `boot.img`. |

---

<a id="faq"></a>
## ❓ Частые ошибки и способы решения

| Ошибка / Симптом | Причина | Как решить |
|---|---|---|
| `Error 1: Block device cust size is too small` | Архив `bouquet` ждёт `cust` = `832` МиБ (`whyred`), на `tulip` — `830.8` МиБ | Пропатчите ZIP через `scripts\patch_tulip_dynamic_rom.ps1` |
| `Logical partition metadata has invalid checksum` | Ручная правка `unsparse_super_empty.img` без пересчёта `SHA-256` | Перепатчить оригинальный ZIP через `patch_tulip_dynamic_rom.ps1` / `.py` |
| Перезагрузка обратно в `Recovery` после прошивки ROM | `/data` или `/cache` остались в `ext4` вместо `F2FS` | Перевести оба раздела в `F2FS` и выполнить `Format Data` (`yes`) |
| В `AOSP Recovery` нет меню `Change FS ➔ F2FS` | Рекавери от прошивки не имеет графического менеджера разделов | Запустить `OrangeFox` в ОЗУ (`fastboot boot recovery.img`) или выполнить `make_f2fs` через `ADB` |
| В `OrangeFox` имена файлов в `/sdcard` зашифрованы | Сборка рекавери не расшифровывает `fscrypt v2` от Android 15–17 | Не форматируйте без нужды; шейте через `ADB Sideload`, `MicroSD` или `USB-OTG` |
| `Error 21 / Signature verification failed` | Архив подписан тестовыми ключами (`test-keys`) | Нажмите `Install anyway` или отключите проверку подписи в настройках `Recovery` |
| `install_drivers.cmd` зацикливался с запросом прав | На ПК отключена служба `LanmanServer` (`net session` всегда даёт сбой) | Используйте обновлённый `drivers\install_drivers.cmd` (проверка через `fltmc`) |
| `< waiting for any device >` в `Fastboot` | Несовместимость контроллера USB 3.0 на AMD Ryzen или не установлен драйвер | Подключите в чёрный порт USB 2.0 сзади ПК и запустите `drivers\install_drivers.cmd` |
| В старом ядре пропал `ZRAM` (`Swap: 0`) после ребута | В Toybox `swapon` флаг `-p` должен стоять **перед** `/dev/block/zram0` | Обновите `/data/adb/service.d/99-performance-tuning.sh` через `optimize_android17.ps1` |

---

## 📁 Навигация и структура проекта

- **Готовый гайд по порту уровня `v7` + патчи:** [🛠 Инструкция по порту для новичков (`v7`)](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md) • [🏗 Для сборщиков ROM (исходники)](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md) • [📁 Шаблоны и фиксы `v7/v8`](patches/tulip-v7-baseline/README.md) • [📦 ZIP-патч `v2.2.0`](tulip-post-rom-fix-patch.zip)
- **Все русскоязычные гайды (`14` документов):** [📚 Оглавление документации](docs/ru/README.md) • [📖 Единый гайд по Tulip A17](docs/ru/FULL_TULIP_A17_GUIDE.md) • [🔧 Порт Whyred -> Tulip и патч](docs/ru/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) • [⚡ Справочник Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md)
- **Отчёты по A17 (EN):** [`VoltageOS v4`](docs/reference/voltageos-v4/DEVELOPER_REPORT.md) • [`VoltageOS v11 vs Infinity X v4.3`](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) • [`tulip-a17-v11-fixes`](patches/tulip-a17-v11-fixes/README.md) • [`tulip-v9-reference`](patches/tulip-v9-reference/README.md)
- **Скрипты, ядро, патч и драйверы:** [`kernels/`](kernels/README.md) • [`scripts/`](scripts/) • [`patches/tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md) • [`patch_src/`](patch_src/META-INF/com/google/android/update-binary) • [`drivers/`](drivers/README.md) • [`tests/`](tests/) • [`diagnostics/`](diagnostics/)
- **Telegram-канал проекта — NexCore PC:** [**https://t.me/nexcorepc**](https://t.me/nexcorepc)

---

⬅️ [English Version](README.md) | [📚 Оглавление гайдов](docs/ru/README.md) | [Полный гайд по Tulip A17](docs/ru/FULL_TULIP_A17_GUIDE.md) ➡️
