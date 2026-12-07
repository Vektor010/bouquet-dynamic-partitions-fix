[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Частые вопросы (FAQ)**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/FAQ.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](FAQ.md)

# ❓ Частые вопросы (FAQ) — Xiaomi Redmi Note 6 Pro (`tulip`)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Целевое устройство** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`) |
| **Основные темы** | Безопасность патча, обновления ROM, работа Windows без Python, `/sdcard` в `R11.1`, зависание `R12`, Magisk/KernelSU, сброс данных |
| **Проверенные сборки** | **VoltageOS `6.0`** (`v4/v7/v11`), **Project Infinity-X** (`v4.2 / v4.3`), **`SanKernel 1.2.1`**, **`SouthWest-NG 0.23.0`** |

---

<a id="toc"></a>
## 📑 Содержание

- [Что делаем](#what)
- [Зачем это нужно простыми словами](#why)
- [Что понадобится](#need)
- [Пошаговая настройка (Топ вопросов)](#steps)
- [Команды с объяснением](#commands)
- [Ожидаемый результат](#result)
- [Как проверить](#verify)
- [Как безопасно откатить](#rollback)
- [Частые ошибки](#errors)

---

<a id="what"></a>
## 🎯 Что делаем

Мы даём чёткие ответы на самые популярные вопросы владельцев **Redmi Note 6 Pro (`tulip`)** из Индии, XDA, GitHub и Telegram-каналов перед переходом на Android `15`, `16` или `17`.

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Понимание разницы между `whyred` (`872 415 232` Б `cust`) и `tulip` (`871 366 656` Б `cust`), причины шифрованных папок в OrangeFox `R11.1` и необходимости `F2FS` защищает новичков от опасного вайпа `Cust` или `Persist`.

---

<a id="need"></a>
## 📋 Что понадобится

* Разблокированный Xiaomi Redmi Note 6 Pro (`tulip`).
* ПК с Windows `10/11` (встроенный PowerShell/`.NET`) или Linux/macOS (`Python 3.8+`).
* Рекавери **OrangeFox `R11.1` (`fox_R11.1`)** + MicroSD/USB-OTG или кабель USB `2.0` для `adb sideload`.

---

<a id="steps"></a>
## 🛠 Пошаговая настройка (Топ вопросов)

### В1: Безопасно ли патчить ZIP-архив? Затронет ли это IMEI или загрузчик?
Да, полностью безопасно. Создаётся отдельная копия `*-tulip-fixed.zip`, где меняется только размер `cust` внутри `unsparse_super_empty.img` / `super_dummy.img` (`872 415 232` ➔ `871 366 656` Б) и `SHA-256` заголовка `0PLA`. Таблица GPT, загрузчик, `EFS`, `Persist` и `Modem` не трогаются.

### В2: Нужен ли Python на Windows?
**Нет!** Скрипт [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) работает на встроенном в Windows PowerShell и `.NET`. Python `3.8+` (`patch_tulip_dynamic_rom.py`) нужен только на Linux/macOS или для ручной HEX-правки.

### В3: В OrangeFox `R11.1` на Android `17` во внутренней памяти `/sdcard` странные случайные буквы!
Это нормально: `R11.1` не умеет автоматически расшифровывать `/data` от Android `17` (`FBE`). Кладите `*-tulip-fixed.zip` на **MicroSD**, **USB-OTG** или прошивайте с ПК через **`adb sideload`**.

### В4: Что ставить на `tulip` — OrangeFox `R12` или `R11.1`?
На части устройств `tulip` неофициальная сборка **OrangeFox `R12`** зависает на заставке. Если `R12` висит, ставьте проверенный **`OrangeFox R11.1` (`fox_R11.1`)**.

### В5: Какие прошивки и ядра реально проверены на физическом `tulip` в проекте?
В отчётах и логах репозитория аппаратно подтверждены: **VoltageOS `6.0` (`v4/v7/v11`)**, **Project Infinity-X `v4.2`**, **Project Infinity-X `v4.3` (7 дек., Vanilla)**, ядра **`SanKernel 1.2.1` (`4.19`, `2.2 GHz`)** и **`SouthWest-NG-0.23.0`** (аудит `IKCONFIG`). Подробности в [Таблице совместимости](DEVICE_COMPATIBILITY.md) и [Ядрах](../../kernels/README.md).

### В6: Можно ли поставить Magisk, KernelSU или APatch?
Да, после первого запуска системы:
* **Magisk:** переименуйте `Magisk-*.apk` в `.zip` и прошейте с MicroSD или через `adb sideload`, либо пропатчите `boot.img` в приложении и залейте через Fastboot.
* **KernelSU / APatch / BakaSU:** работают при наличии совместимого ядра/`boot.img` *(всегда храните копию оригинального `boot.img`!)*.

### В7: Удалятся ли фото и чаты WhatsApp при переводе в F2FS?
Да. Конвертация `/data` в **F2FS** и **`Format Data` (`yes`)** стирают всю внутреннюю память. Обязательно скопируйте всё ценное на ПК заранее!

### В8: Нужно ли патчить ежемесячные обновления ROM?
Только если автор сборки ещё не добавил `871 366 656`-байтный `cust` (или общую группу `6 236 930 048` Б) для `tulip`. Предварительная проверка с ключом `-WhatIf` безопасна и занимает секунды.

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Быстрая проверка обновления прошивки без изменения файлов (`-WhatIf`):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\update.zip" -WhatIf
```

*Установка ZIP с Magisk по кабелю, если внутренняя память в OrangeFox `R11.1` зашифрована:*

```powershell
adb sideload "C:\Tools\Magisk-v28.zip"
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

Вы точно знаете ограничения шифрования `/data`, выбираете стабильную пару `R11.1` + `F2FS` и гарантированно сохраняете `EFS`, `Persist` и `Cust`.

---

<a id="verify"></a>
## ✅ Как проверить

После загрузки Android проверьте работу root-доступа (если ставили) либо кодовое имя устройства по ADB:

```powershell
adb shell getprop ro.product.device
```

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

Зажмите **Громкость Вверх + Питание** ➔ **OrangeFox `R11.1`** ➔ **Restore** (`Boot` / `EFS` с MicroSD), либо вернитесь на стоковую MIUI через MiFlash в режиме **`clean all`** ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Частые ошибки

* Очищать **`Cust`** в меню Wipe -> никак не исправляет `Error 1`.
* Пользоваться `Fox Addons` в `R11.1` -> вызывает `File doesn't exist`; ставьте `Magisk*.zip` через **Install** / `adb sideload`.

---

⬅️ **Назад:** [Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md) | [🏠 Главная](../../README.ru.md) | [Документация](README.md)
