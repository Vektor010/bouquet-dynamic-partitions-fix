<div align="center">

<img src="assets/branding/cyber_60fps_bouquet_banner_ru.svg" alt="Bouquet Dynamic Partitions Fix — Redmi Note 6 Pro (tulip) и Redmi Note 5 Pro (whyred)" width="100%"/>

# Bouquet Dynamic Partitions Fix — Redmi Note 6 Pro (`tulip`) и Redmi Note 5 Pro (`whyred`)

**Единый инструментарий `bouquet` (`SDM636`) Dynamic Partitions, патчер ошибки `Error 1` (размер `cust`) и решение бутлупа F2FS для Android 15, 16 и 17 — проверено на Redmi Note 6 Pro (`tulip`) с чёткими границами совместимости для Redmi Note 5 Pro (`whyred`).**

[![Релиз](https://img.shields.io/badge/Релиз-v2.5.0-10B981?style=flat-square&logo=github&logoColor=050814)](CHANGELOG.md)
[![Tulip](https://img.shields.io/badge/Проверено-Redmi_Note_6_Pro_(tulip)-10B981?style=flat-square&logo=xiaomi&logoColor=050814)](#tulip-section)
[![Whyred](https://img.shields.io/badge/Не_тестировалось-Redmi_Note_5_Pro_(whyred)-F59E0B?style=flat-square&logo=xiaomi&logoColor=050814)](#whyred-section)
[![Bouquet](https://img.shields.io/badge/Платформа-Bouquet_SDM636_(A15--17)-8B5CF6?style=flat-square&logo=android&logoColor=050814)](#bouquet-section)

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](README.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](README.ru.md)

<br/>

![Разделитель](assets/branding/cyber_60fps_divider.svg)

</div>

---

<a id="toc"></a>
## 📑 Содержание

- [1. В чём суть и зачем это нужно](#overview)
- [2. Xiaomi Redmi Note 6 Pro (`tulip`) — проверенная основная цель](#tulip-section)
- [3. Xiaomi Redmi Note 5 Pro (`whyred`) — совместимость и ограничения](#whyred-section)
- [4. Единая архитектура `bouquet` (`tulip` + `whyred` / `SDM636`)](#bouquet-section)
- [5. Быстрый старт для новичка](#quick-start)
- [6. Навигация по руководствам](#guides)
- [7. Как всё устроено под капотом (60fps SVG)](#architecture)
- [8. Решение ошибок, Recovery и откат](#troubleshooting)
- [9. Ядра, портирование и отчёты разработчикам](#developers)
- [10. Структура проекта и GitHub-теги](#topics)

---

<a id="overview"></a>
## 💡 В чём суть и зачем это нужно

При установке кастомной прошивки Android 15, 16 или 17 на **Xiaomi Redmi Note 6 Pro (`tulip`)** через **OrangeFox** или **TWRP Recovery** почти каждый владелец сталкивается с двумя препятствиями:

1. **Ошибка `update_dynamic_partitions` (`Error 1: Block device cust size is too small`):**  
   Общие архивы **`bouquet`** для Snapdragon 636 собираются с разметкой от **Redmi Note 5 Pro (`whyred`)**, где раздел `cust` занимает **`832.0 MiB` (`872 415 232` байт)**. У **`tulip`** заводской размер `cust` составляет **`830.8 MiB` (`871 366 656` байт)** — ровно на `1` МиБ меньше! Установщик запрашивает реальный объём блока через `ioctl(BLKGETSIZE64)` и прерывает установку с **`ERROR: 1`**.
2. **Бутлуп в рекавери (`Redmi Note 6 Pro F2FS Bootloop`):**  
   Современные прошивки на ядре Linux `4.19` используют шифрование **`fscrypt v2`** поверх файловой системы **`F2FS`**. Если раздел `/data` остался в старой `ext4` (например, после MIUI или Android 10–13), системный сервис `vold` падает при запуске и возвращает смартфон обратно в Recovery.

### Совместимость устройств и версий Android (строго по доказательствам)

| Категория | Статус проверки | Точные границы |
| :--- | :--- | :--- |
| **Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`)** | ✅ **Tested (проверено на устройстве)** | `SDM636`, Adreno `509`, `A-only`, `ARB 4`, `cust` = `871 366 656` Б (`830.8 MiB`). Проверено на физическом аппарате `4/64` ГБ со сборками **VoltageOS `6.0` (`v4/v7/v11`)** и **Project Infinity-X (`v4.2 / v4.3`)** |
| **Xiaomi Redmi Note 5 Pro (`whyred`)** | ⚪ **Untested (на живом `whyred` не проверялось)** | `SDM636`, `A-only`, `ARB 4`, `cust` = `872 415 232` Б (`832.0 MiB`). На `whyred` **нет** ошибки `Error 1` от `tulip`; **НЕ запускайте `tulip`-патчер и `tulip`-патчи на `whyred`** |
| **Общие сборки `bouquet` (`Android 15–17`)** | 🟡 **Partially Tested (совместимы по паттерну)** | Патчер `Error 1` исправляет любой `whyred`/`bouquet` `unsparse_super_empty.img` с `cust = 872 415 232` Б; работа самой системы на железе подтверждена **только на `tulip`** |
| **Несовместимые модели** | ❌ **Не использовать** | Redmi Note `7` (`lavender`), Redmi Note `7` Pro (`violet`), `ugglite`/`ugg`, MediaTek, устройства с заводским разделом `super` |

---

<a id="tulip-section"></a>
## 📱 Xiaomi Redmi Note 6 Pro (`tulip`) — проверенная основная цель

Репозиторий изначально разработан и протестирован на физическом **Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`)**:
* **Причина `Error 1` на `tulip`:** физический раздел `cust` (`/dev/block/mmcblk0p63`) равен **`871 366 656` байт (`0x33F00000`, `830.8 MiB`)**, из-за чего установка общих сборок `whyred`/`bouquet` (`872 415 232` Б) обрывается на `update_dynamic_partitions`.
* **Проверенные инструменты для `tulip`:**
  * ✅ [`scripts/patch_tulip_dynamic_rom.ps1`](scripts/patch_tulip_dynamic_rom.ps1) / [`.py`](scripts/patch_tulip_dynamic_rom.py) (`Tested`: `17 run, 0 failed` в наборе PowerShell + реальная установка на устройстве)
  * ✅ Перевод `Data` и `Cache` в **F2FS** + `Format Data (yes)` в **OrangeFox `R11.1`**
  * ✅ [`patches/tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md) (ИК-порт `/dev/spidev7.1`, `init.uclamp.tulip.rc`) и [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip) (`v2.2.0`)
  * ✅ [`scripts/tulip_diag.ps1`](scripts/tulip_diag.ps1) (`$ExpectedProduct = "tulip"`), [`scripts/tulip_regression_suite.ps1`](scripts/tulip_regression_suite.ps1), [`scripts/optimize_android17.ps1`](scripts/optimize_android17.ps1)

---

<a id="whyred-section"></a>
## ⚠️ Xiaomi Redmi Note 5 Pro (`whyred`) — совместимость и ограничения

Владельцы **Xiaomi Redmi Note 5 Pro (`whyred`)** нередко попадают сюда в поиске прошивок **`bouquet` (`Android 15–17`)**, **Retrofit Dynamic Partitions** и решения **F2FS-бутлупа в рекавери**. Чтобы исключить ошибки, **подчеркиваем: реальные тесты на физическом `whyred` в проекте НЕ проводились** — ниже честный аудит кода и скриптов:

| Компонент проекта | Статус для `whyred` | Инженерная оценка (по аудиту кода) |
| :--- | :---: | :--- |
| **`patch_tulip_dynamic_rom.ps1` / `.py`** | ⛔ **Не применять на `whyred`** | У `whyred` раздел `cust` уже равен `872 415 232` Б (`832.0 MiB`) — ошибка `Error 1` там не возникает, а патч лишь зря уменьшит метаданные `cust` на `1` МиБ |
| **`tulip-post-rom-fix-patch.zip` (`v2.2.0`)** | ❌ **Не прошивать на `whyred`** | Его скрипт [`update-binary`](patch_src/META-INF/com/google/android/update-binary) целенаправленно удаляет оверлеи `whyred` (`*__voltage_whyred*`), мешающие при портировании на `tulip` |
| **`clean_whyred_bloat.sh`** | ❌ **Не запускать на `whyred`** | Удаляет библиотеки камер `lib*_whyred_*.so` (инструмент очистки только при порте на `tulip`) |
| **`tulip_diag.ps1` и `kernels/` (`SanKernel` `tulip`)** | ❌ **Несовместимо / `Untested`** | `tulip_diag.ps1` требует в Fastboot строго `ExpectedProduct = "tulip"`; образы ядра собраны под экран и камеры `tulip` |
| **Драйверы Windows (`drivers/install_drivers.cmd`)** | 🟡 **Partially Tested (эквивалент железа)** | Подписанные драйверы Xiaomi + Google WinUSB подходят для `SDM636`, но на физическом `whyred` здесь не проверялись |
| **Гайды по F2FS и `fscrypt v2`** | 🟡 **Теоретически применимо (`Untested`)** | Оба аппарата на `SDM636` + Linux `4.19` используют общую логику `vold`, **но на `whyred` необходимо ставить `recovery.img` строго для `whyred`** |
| **`optimize_android17.ps1` / `restore_android17.ps1`** | ⚪ **Untested на `whyred`** | Опирается на общие узлы `zram0`/`mmcblk0`/`schedutil`, но на живом `whyred` не проверялся |

---

<a id="bouquet-section"></a>
## 🔗 Единая архитектура `bouquet` (`tulip` + `whyred` / `SDM636`)

Единые деревья **`bouquet`** собирают Android `15–17` сразу для обеих моделей Snapdragon `636` (`whyred` + `tulip`) на общей схеме **Retrofit Dynamic Partitions** (`qti_dynamic_partitions` из `system` + `cust`):

* **Общая часть (`bouquet`):** платформа `SDM636`, Adreno `509`, схема разделов `A-only`, защита от отката `ARB 4`, память `eMMC 5.1` (`mmcblk0`), требование `F2FS` + `fscrypt v2` на `/data` и `/cache`.
* **Точка расхождения (`1` МиБ разницы в `cust`):** если `bouquet`-архив хранит в `unsparse_super_empty.img` / `super_dummy.img` эталон `whyred` (`872 415 232` Б), на `whyred` он прошивается штатно, а на `tulip` падает с **`Error 1`**, пока архив не пройдёт патч под `871 366 656` Б. Аналогично общие `.rc`-файлы с условием `ro.boot.bouquet_device=whyred` отключают ИК-порт на `tulip` (исправлено в [`patches/tulip-a17-v11-fixes/`](patches/tulip-a17-v11-fixes/README.md), проверено на `tulip`, не тестировалось на `whyred`).
* **Поддерживаемые версии Android:** подтверждённая совместимость охватывает **Android `15`, `16` и `17`** в указанных выше границах; будущие релизы вроде `Android 18+` не проверялись и как поддерживаемые не заявляются.

### Что проект исправляет и чего он НЕ делает

| ✅ Что проект исправляет безопасно | ❌ Чего проект НЕ делает |
| :--- | :--- |
| **Офлайн-патч `Error 1`:** обновляет размер `cust` (`872 415 232` ➔ `871 366 656` Б) и пересчитывает хеши `0PLA` **SHA-256** в новом ZIP `*-tulip-fixed.zip` | **Не** разблокирует загрузчик Xiaomi (загрузчик уже должен быть `unlocked`) |
| **Защита от F2FS-бутлупа:** точный порядок перевода `Data` и `Cache` в `F2FS` и `Format Data` | **Не** переразмечает физическую таблицу GPT на чипе eMMC |
| **Драйверы и Fastboot на Windows:** подписанные драйверы Xiaomi + Google (`drivers/install_drivers.cmd`) и обход зависаний USB 3.0 на **AMD Ryzen** | **Не** затрагивает загрузчик (`xbl`, `tz`, `rpm`, `aboot`) и не обходит блокировки FRP / Mi Account |
| **Оптимизация 4 ГБ ОЗУ и фиксы A17:** обратимый скрипт после запуска (`2.5` ГБ ZRAM, отключение блюра, `schedutil`/`mq-deadline`) и патчи **ИК-порта (`/dev/spidev7.1`)** | Никогда не изменяет ваш исходный ZIP-архив |

> [!CAUTION]
> **ОБЯЗАТЕЛЬНЫЕ ПРАВИЛА БЕЗОПАСНОСТИ ПЕРЕД ПРОШИВКОЙ:**
> 1. Перевод в **F2FS** и `Format Data` (`yes`) **полностью стирают внутреннюю память** (фото, чаты, приложения). Заранее скопируйте всё ценное на ПК или карту MicroSD!
> 2. **НИКОГДА не очищайте разделы `Cust` (`/dev/block/mmcblk0p63`), `Persist` и `Modem` (`EFS`)!** Очистка `Cust` не меняет его размер в GPT, но способна нарушить группу `qti_dynamic_partitions`, а удаление `EFS`/`Persist` лишает телефон IMEI, LTE, Wi-Fi и сканера отпечатков.

---

<a id="quick-start"></a>
## ⚡ Быстрый старт для новичка

1. **Сделайте резервную копию:** перенесите личные файлы на компьютер и сохраните в OrangeFox разделы **`EFS`**, **`Persist`**, **`Modem`** и **`Boot`** на карту **MicroSD / USB-OTG** ([Бэкап и восстановление](docs/ru/BACKUP_AND_RESTORE.md)).
2. **Установите драйверы и Recovery:** запустите [`drivers/install_drivers.cmd`](drivers/README.md) от имени администратора и установите **OrangeFox R11.1 (`fox_R11.1`)** ([Установка Recovery](docs/ru/RECOVERY_INSTALLATION.md)).
3. **Пропатчите архив на Windows (без Python и 7-Zip):**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*(Вариант для Linux / macOS с Python `3.8+`:)*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/YourROM.zip"
```

4. **Установите прошивку в OrangeFox:** скопируйте `YourROM-tulip-fixed.zip` на MicroSD/OTG или откройте `Меню -> ADB Sideload` и отправьте с ПК:

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

5. **Защититесь от F2FS-бутлупа (НЕ перезагружайтесь сразу!):** `Меню -> Manage Partitions -> Data -> Change FS -> F2FS -> Свайп`, то же самое для `Cache -> F2FS`, затем `Wipe -> Format Data -> введите yes`.
6. **Перезагрузите систему (`Reboot System`):** первый запуск Android `15–17` занимает `3–7` минут.

---

<a id="guides"></a>
## 🧭 Навигация по руководствам

| Ваша задача сейчас | Русское руководство | Английская версия |
| :--- | :--- | :--- |
| Пройти путь с нуля (ADB, Fastboot, GPT, F2FS простыми словами) | [Руководство для новичка](docs/ru/GETTING_STARTED.md) | [Getting Started](docs/en/GETTING_STARTED.md) |
| Убрать ошибку `Error 1: Block device cust size is too small` автоматически | [Автоматический патчер](docs/ru/AUTOMATIC_PATCH_GUIDE.md) | [Automated Patcher](docs/en/AUTOMATIC_PATCH_GUIDE.md) |
| Отредактировать байты вручную через HxD + SHA-256 | [Ручной бинарный патч](docs/ru/MANUAL_PATCH_GUIDE.md) | [Manual Binary Patch](docs/en/MANUAL_PATCH_GUIDE.md) |
| Установить OrangeFox `R11.1` / TWRP и настроить F2FS | [Установка Recovery и F2FS](docs/ru/RECOVERY_INSTALLATION.md) | [Recovery & F2FS Guide](docs/en/RECOVERY_INSTALLATION.md) |
| Установить GSI `.img` (OrangeFox или `fastbootd` + драйвер) | [Установка GSI](docs/ru/GSI_INSTALLATION.md) | [GSI Installation Guide](docs/en/GSI_INSTALLATION.md) |
| Безопасные команды Fastboot, проверка `ARB 4` и порты AMD Ryzen | [Справочник Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md) | [Fastboot Cheat Sheet](docs/en/FASTBOOT_CHEAT_SHEET.md) |
| Разобрать ошибки 1–6 (хеш, бутлуп F2FS, зависание R12, права `.bat`) | [Ошибки и решения](docs/ru/ERRORS_AND_SOLUTIONS.md) | [Errors & Solutions](docs/en/ERRORS_AND_SOLUTIONS.md) |
| Почему `tulip` (`871 366 656` Б) отличается от `whyred` (`872 415 232` Б) | [Устройство разделов GPT](docs/ru/PARTITIONS_EXPLAINED.md) | [Partitions Explained](docs/en/PARTITIONS_EXPLAINED.md) |
| Список аппаратно проверенных и совместимых прошивок | [Таблица совместимости](docs/ru/DEVICE_COMPATIBILITY.md) | [Device Compatibility](docs/en/DEVICE_COMPATIBILITY.md) |
| Сделать бэкап `EFS`/`Persist` и откатиться на заводскую MIUI через MiFlash | [Бэкап и восстановление](docs/ru/BACKUP_AND_RESTORE.md) | [Backup & Restore](docs/en/BACKUP_AND_RESTORE.md) |
| Ответы на частые вопросы (шифрование R11, обновления, Magisk/KernelSU) | [Частые вопросы (FAQ)](docs/ru/FAQ.md) | [FAQ](docs/en/FAQ.md) |

---

<a id="architecture"></a>
## ⚙️ Как всё устроено под капотом (60fps SVG)

<div align="center">
  <img src="assets/branding/cyber_60fps_flow_ru.svg" alt="Схема устранения ошибки Error 1 и F2FS Bootloop на Redmi Note 6 Pro" width="100%"/>
</div>

### Принцип работы `Retrofit Dynamic Partitions` на `tulip`

На смартфоне 2018 года **нет заводского раздела `super`**. Механизм Retrofit через драйвер ядра `dm-linear` виртуально объединяет старый раздел `system` и свободный раздел `cust` (`/dev/block/mmcblk0p63`) в единую группу `qti_dynamic_partitions`.

<div align="center">
  <img src="assets/branding/cyber_60fps_partitions.svg" alt="Архитектура Retrofit Dynamic Partitions и исправление cust на Tulip" width="100%"/>
</div>

### Базовые команды Fastboot (`A-only`, `ARB 4`)

Подключайте смартфон к **чёрному разъёму USB 2.0** (особенно на компьютерах с процессорами AMD Ryzen) в режиме загрузчика (`Громкость Вниз + Питание`):

```powershell
fastboot devices
fastboot getvar product
fastboot oem device-info
fastboot getvar anti
```

Прошивка и немедленный запуск кастомного рекавери (чтобы заводская MIUI его не перезаписала):

```powershell
fastboot flash recovery recovery.img
fastboot boot recovery.img
```

> [!TIP]
> Перед прошивкой стоковых образов проверяйте `fastboot getvar anti` (`anti: 4`) — **никогда** не устанавливайте старые прошивки с `ARB 3`. Полный список команд приведён в [Справочнике Fastboot](docs/ru/FASTBOOT_CHEAT_SHEET.md).

---

<a id="troubleshooting"></a>
## 🚨 Решение ошибок, Recovery и откат

<div align="center">
  <img src="assets/branding/cyber_60fps_recovery_ru.svg" alt="Матрица диагностики ошибок прошивки в OrangeFox и TWRP" width="100%"/>
</div>

| Симптом | Причина | Решение |
| :--- | :--- | :--- |
| `Block device cust size is too small (expected 872415232, got 871366656)` | Разметка `bouquet` требует на `1` МиБ больше реального `cust` на `tulip` | Обработайте ZIP через `patch_tulip_dynamic_rom.ps1` |
| `Logical partition metadata has invalid checksum` | Ручная правка HEX без пересчёта `0PLA` **SHA-256** | Перепатчите исходный ZIP автоматическим скриптом |
| Телефон уходит обратно в OrangeFox после первой загрузки | Раздел `/data` остался в `ext4`, `vold` падает на `fscrypt v2` | Переключите `Data` и `Cache` -> **F2FS** + `Format Data` (`yes`) |
| **OrangeFox R12** зависает на лого или **R11** показывает странные папки в `/sdcard` | Зависание сборок R12; R11 не расшифровывает `/data` от Android 17 `FBE` | Используйте **OrangeFox R11.1** + **MicroSD** или **`adb sideload`** |
| `install_drivers.cmd` выдаёт `Access is denied` | Установщик запущен без прав администратора | Кликните правой кнопкой по `drivers\install_drivers.cmd` -> **Запуск от имени администратора** |

### Безопасный откат системы

* **Сбор диагностических логов и откат `boot.img` с Windows:** запустите `.\scripts\tulip_diag.ps1 -Action CollectLogs` или `-Action Rollback`.
* **Отмена пост-установочных оптимизаций Android 17:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\restore_android17.ps1
```

* **Полный возврат на официальную MIUI:** в программе MiFlash всегда выбирайте строго **`clean all`** (`flash_all.bat`) и **НИКОГДА не выбирайте `clean all and lock`!** Подробности в [Бэкапе и восстановлении](docs/ru/BACKUP_AND_RESTORE.md).

---

<a id="developers"></a>
## 🔧 Ядра, портирование и отчёты разработчикам

| Материал | Содержимое |
| :--- | :--- |
| **[Набор проверенных фиксов A17 (`v11` / InfX `v4.3`)](patches/tulip-a17-v11-fixes/README.md)** | Проверенные на живом устройстве шаблоны **ИК-порта (`/dev/spidev7.1`)**, [`init.uclamp.tulip.rc`](patches/tulip-a17-v11-fixes/init.uclamp.tulip.rc), правила ядер для `surfaceflinger`, `UFFD GC` / `MMAP_TRYLOCK`, `dexpreopt` (`speed`). |
| **[Сравнительный аудит VoltageOS v11 vs Infinity X v4.3](docs/reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** | Замеры плавности UI (`1.0x` vs `0.5x`), тест многозадачности на 7 приложениях (`0` вылетов `lmkd`), 60-секундный термотест (`58.8 °C`), тест камер и сравнение `IKCONFIG`. |
| **[Ядра (`SanKernel 1.2.1` vs `SouthWest-NG-0.23.0`)](kernels/README.md)** | Ежедневный образ `2.2 GHz Perf-noroot`, установщик `AROMA`, разбор `.config` (`6 040` строк) и [Рекомендации разработчикам ядер](kernels/KERNEL_IMPROVEMENTS_FOR_DEV.md). |
| **[Гайды по порту и дереву (`v7` / `v8` / `v9`)](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md)** | [Порт для новичков](docs/ru/PORTING_TO_V7_BEGINNER_GUIDE.md), [Сборка из исходников](docs/ru/ROM_BUILDER_SOURCE_GUIDE.md), [`tulip-v7-baseline/`](patches/tulip-v7-baseline/README.md), [`tulip-v9-reference/`](patches/tulip-v9-reference/README.md), [`tulip-post-rom-fix-patch.zip`](tulip-post-rom-fix-patch.zip). |

---

<a id="topics"></a>
## 📁 Структура проекта и GitHub-теги

Подробное дерево файлов проекта представлено в [README.md](README.md#topics).

**Ключевые GitHub Topics:** `bouquet`, `tulip`, `whyred`, `redmi-note-6-pro`, `redmi-note-5-pro`, `xiaomi`, `sdm636`, `dynamic-partitions`, `dynamic-partitions-fix`, `retrofit-dynamic-partitions`, `android-rom`, `orangefox`, `twrp`, `f2fs`, `error-1`, `update-dynamic-partitions`, `bootloop-fix`, `android-15`, `android-16`, `android-17`.

---

<div align="center">

![Разделитель](assets/branding/cyber_60fps_divider.svg)

### 🌐 Наши группы, новости и соцсети · NexCore PC / Vektor010

> Подписывайтесь, чтобы не пропускать новые утилиты, гайды, конфиги и обновления:

[![Telegram](https://img.shields.io/badge/Telegram-%40nexcorepc-050814?style=for-the-badge&logo=telegram&logoColor=00F5FF)](https://t.me/nexcorepc/)
[![YouTube](https://img.shields.io/badge/YouTube-%40Skylake159-050814?style=for-the-badge&logo=youtube&logoColor=FF00E5)](https://www.youtube.com/@Skylake159/videos)
[![Steam](https://img.shields.io/badge/Steam-159rus-050814?style=for-the-badge&logo=steam&logoColor=BD00FF)](https://steamcommunity.com/id/159rus/)
[![GitHub](https://img.shields.io/badge/GitHub-Vektor010-050814?style=for-the-badge&logo=github&logoColor=00F0FF)](https://github.com/Vektor010)

<br>

<sub>Если репозиторий оказался полезен — поставьте ⭐ Star и присоединяйтесь к нашему Telegram-сообществу!</sub>

</div>
