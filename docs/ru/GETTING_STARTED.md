[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Быстрый старт**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/GETTING_STARTED.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](GETTING_STARTED.md)

# 🚀 Руководство для новичка — Xiaomi Redmi Note 6 Pro (`tulip`)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Целевое устройство** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Подтверждённый Android** | Android `15`, `16`, `17` (аппаратно проверены: VoltageOS `6.0`, Infinity-X `v4.2` / `v4.3`) |
| **Рекомендованное Recovery** | OrangeFox `R11.1` (`fox_R11.1`) — сборка R12 на части аппаратов зависает на заставке |
| **Требования к ПК** | Windows `10/11` (чистый `.NET` — без Python) или Linux/macOS (`Python 3.8+`) |
| **Официальный репозиторий** | [Vektor010/bouquet-dynamic-partitions-fix](../../README.ru.md) |

---

<a id="toc"></a>
## 📑 Содержание

- [Что делаем](#what)
- [Зачем это нужно простыми словами](#why)
- [Что понадобится](#need)
- [Пошаговая настройка](#steps)
- [Команды с объяснением](#commands)
- [Ожидаемый результат](#result)
- [Как проверить](#verify)
- [Как безопасно откатить](#rollback)
- [Частые ошибки](#errors)

---

<a id="what"></a>
## 🎯 Что делаем

Мы пошагово готовим **Xiaomi Redmi Note 6 Pro (`tulip`)** и устанавливаем кастомную прошивку **Android 15, 16 или 17** с архитектурой **Retrofit Dynamic Partitions** так, чтобы гарантированно обойти ошибку `Error 1` и избежать бесконечного бутлупа в рекавери на `F2FS`.

![Схема устранения Error 1 и F2FS Bootloop на tulip](../../assets/branding/cyber_60fps_flow_ru.svg)

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Если вы видите эти слова впервые, вот их простой смысл:

* **ADB (Android Debug Bridge)** — консольная программа на компьютере для передачи файлов в рекавери (`adb sideload`) и снятия диагностических логов по кабелю.
* **Fastboot** — базовый режим загрузчика (`Громкость Вниз + Питание`), нужный для прошивки кастомного рекавери с ПК ещё до запуска Android.
* **Кастомное Recovery (`OrangeFox` / `TWRP`)** — мини-система обслуживания телефона (`Громкость Вверх + Питание`), где делают резервные копии, меняют файловую систему и ставят `.zip` прошивки.
* **Таблица разделов GPT** — постоянная карта памяти микросхемы `eMMC` (`boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`).
* **Retrofit Dynamic Partitions** — хитрая схема, которая программно объединяет старый физический раздел `system` и неиспользуемый `cust` в виртуальный пул **`qti_dynamic_partitions`**, чтобы новые Android `15–17` поместились на смартфоне 2018 года.
* **F2FS** — современная файловая система для флеш-памяти, которую ядро Linux `4.19` требует на разделах `/data` и `/cache` для шифрования `fscrypt v2`.

**Почему обычная прошивка падает:** общие архивы Snapdragon 636 часто настроены под размер раздела `cust` от Redmi Note 5 Pro (`whyred` — `872 415 232` байт = `832.0 MiB`), а у `tulip` он на `1` МиБ меньше (**`871 366 656` байт = `830.8 MiB`**). Из-за этого возникает **`Error 1: Block device cust size is too small`**, а старая файловая система `ext4` на `/data` вызывает возврат в рекавери.

---

<a id="need"></a>
## 📋 Что понадобится

* Смартфон Redmi Note 6 Pro (`tulip`) с **разблокированным загрузчиком** (надпись `unlocked` при старте) и зарядом **не ниже 60%**.
* ПК с Windows `10/11` (или Linux/macOS) и надёжный кабель Micro-USB (на материнских платах AMD Ryzen подключайтесь в чёрный разъём **USB 2.0**).
* Подписанные драйверы Windows ([`drivers/install_drivers.cmd`](../../drivers/README.md)) и Google Platform Tools (`adb` + `fastboot`).
* Рекавери **OrangeFox `R11.1` (`fox_R11.1`)** для `tulip` ([Установка Recovery](RECOVERY_INSTALLATION.md)).
* **Карта памяти MicroSD** или флешка **USB-OTG** (OrangeFox `R11.1` не расшифровывает `/data` от Android `17` `FBE` автоматически).

> [!CAUTION]
> **ОБЯЗАТЕЛЬНЫЕ ПРЕДУПРЕЖДЕНИЯ О ДАННЫХ И БЕЗОПАСНОСТИ:**
> 1. Перевод `/data` в **F2FS** и `Format Data` (`yes`) **полностью стирают внутреннюю память** (фотографии, переписки, приложения). Заранее перенесите всё на компьютер!
> 2. **НИКОГДА не очищайте разделы `Cust` (`/dev/block/mmcblk0p63`), `Persist` и `Modem` (`EFS`)**!
> 3. Сначала обязательно сделайте резервную копию `EFS`, `Persist`, `Modem` и `Boot` на MicroSD или USB-OTG ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

1. **Создайте резервную копию:** зайдите в OrangeFox (`Громкость Вверх + Питание`) ➔ **Backup** ➔ отметьте **`EFS`**, **`Persist`**, **`Modem`**, **`Boot`** ➔ сохраните на **MicroSD / USB-OTG**.
2. **Установите драйверы на ПК:** нажмите правой кнопкой по `drivers\install_drivers.cmd` ➔ **Запуск от имени администратора**.
3. **Поставьте OrangeFox `R11.1`:** выполните шаги из [Руководства по Recovery](RECOVERY_INSTALLATION.md) (если на вашем аппарате `R12` висит на заставке, используйте `R11.1`).
4. **Пропатчите архив ROM на ПК:** создайте исправленную копию `*-tulip-fixed.zip` по инструкции [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md).
5. **Установите прошивку в OrangeFox:** запустите установку `*-tulip-fixed.zip` с **MicroSD / USB-OTG** или через **`Меню ➔ ADB Sideload`**.
6. **Переведите разделы в F2FS (НЕ перезагружайтесь сразу!):** откройте `Меню ➔ Manage Partitions` ➔ **`Data`** ➔ `Change FS` ➔ **`F2FS`** ➔ Свайп. То же самое повторите для **`Cache`** ➔ **`F2FS`**.
7. **Сделайте Format Data и перезагрузитесь:** перейдите в `Wipe ➔ Format Data` ➔ введите `yes` ➔ подтвердите ➔ нажмите **`Reboot System`**.

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Установка утилит `adb` и `fastboot` на Windows 10/11 (выполняется в PowerShell):*

```powershell
winget install Google.PlatformTools
```

*Автоматический патч архива прошивки на Windows (работает на встроенном `.NET` без Python и 7-Zip, оригинал ZIP остаётся нетронутым):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*Патч архива на Linux / macOS (`Python 3.8+`):*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/YourROM.zip"
```

*Отправка пропатченного ZIP напрямую в телефон (когда на экране OrangeFox открыт режим `Меню ➔ ADB Sideload`):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

* Прошивка в OrangeFox завершается со статусом **`Success` / код `0`** без ошибки `Error 1`.
* После конвертации в `F2FS` и `Format Data` (`yes`) система загружается до экрана приветствия за **3–7 минут** с рабочим LTE, Wi-Fi, сканером отпечатков и камерой.

---

<a id="verify"></a>
## ✅ Как проверить

После запуска Android (при включённой отладке USB) можно проверить модель, версию системы и файловую систему `f2fs` (по одной команде в PowerShell):

```powershell
adb shell getprop ro.product.device
```

```powershell
adb shell getprop ro.build.version.release
```

```powershell
adb shell mount | findstr /I "userdata f2fs"
```

Ожидается: кодовое имя `tulip`, актуальная версия Android (`15`/`16`/`17`) и монтирование `userdata` в режиме `f2fs`.

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

* **При бутлупе или сбое новой сборки:** зажмите **Громкость Вверх + Питание**, войдите в OrangeFox, установите проверенную сборку (`VoltageOS 6.0` или `Project Infinity-X v4.3`), переведите `Data` + `Cache` ➔ **F2FS** и выполните `Format Data` (`yes`).
* **Сбор диагностических логов на Windows:**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action CollectLogs
```

* **Полный возврат на заводскую MIUI:** используйте официальный `.tgz` в программе MiFlash строго в режиме **`clean all`** (`flash_all.bat` — ни в коем случае не `clean all and lock`). Подробности в [Бэкапе и восстановлении](BACKUP_AND_RESTORE.md).

---

<a id="errors"></a>
## ❓ Частые ошибки

* **Нажать `Reboot System` сразу после прошивки без `F2FS` и `Format Data`:** телефон снова выбросит в OrangeFox. Всегда делайте оба шага до перезагрузки.
* **Делать «Wipe Cust» в рекавери:** очистка не меняет размер `871 366 656` байт в таблице GPT и лишь мешает виртуальному разделу `qti_dynamic_partitions`.
* **Искать архив во внутренней памяти `/sdcard` в OrangeFox `R11.1` на Android 17:** случайные имена папок из-за шифрования — норма; пользуйтесь **MicroSD/OTG** или **`adb sideload`**.
* **Подключение к порту USB 3.0 на ПК с AMD Ryzen:** используйте чёрный порт **USB 2.0**, если `fastboot` обрывает соединение.

---

[🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md)
