[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Ошибки и решения**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/ERRORS_AND_SOLUTIONS.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](ERRORS_AND_SOLUTIONS.md)

# 🚨 Каталог ошибок и решений (`Error 1`, `F2FS` бутлуп, `Recovery`, `Fastboot`)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Разбираемые ошибки** | **Error 1** (`cust`), **Error 2** (`F2FS` бутлуп), **Error 3** (`SHA-256`), **Error 4** (`Signature`), **Error 5** (`Fastboot` / `.bat`), **Error 6** (зависание `R12` / `/sdcard` / `Fox Addons`) |
| **Целевое устройство** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Ключевые инструменты** | [`patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1), **OrangeFox `R11.1`**, [`drivers/install_drivers.cmd`](../../drivers/README.md) |

---

<a id="toc"></a>
## 📑 Содержание

- [Что делаем](#what)
- [Зачем это нужно простыми словами](#why)
- [Что понадобится](#need)
- [Пошаговая настройка (Ошибки 1–6)](#steps)
- [Команды с объяснением](#commands)
- [Ожидаемый результат](#result)
- [Как проверить](#verify)
- [Как безопасно откатить](#rollback)
- [Частые ошибки](#errors)

---

<a id="what"></a>
## 🎯 Что делаем

Мы сопоставляем каждую реальную ошибку при прошивке **Xiaomi Redmi Note 6 Pro (`tulip`)** с её точной технической причиной и безопасным исправлением — без опасного редактирования таблицы GPT и без потери калибровок.

![Матрица диагностики ошибок в Recovery](../../assets/branding/cyber_60fps_recovery_ru.svg)

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Даже одна мелкая деталь — старая `ext4` вместо `F2FS`, нехватка `1` МиБ у `cust` (`872 415 232` vs `871 366 656` Б), отвал USB `3.0` на AMD Ryzen или зависание неофициального OrangeFox `R12` — полностью останавливает установку. Знание точной причины экономит часы поисков.

---

<a id="need"></a>
## 📋 Что понадобится

* Точный текст ошибки из лога **OrangeFox / TWRP** или **PowerShell**.
* Кабель Micro-USB в **чёрном разъёме USB `2.0`** на компьютере и файлы данного репозитория.

> [!CAUTION]
> * **НИКОГДА** не запускайте `parted` или `gdisk` для изменения размеров GPT на `tulip`.
> * **НИКОГДА** не очищайте **`Cust` (`/dev/block/mmcblk0p63`)**, **`Persist`** и **`Modem` (`EFS`)** в попытке исправить ошибку!
> * **НИКОГДА** не выбирайте `clean all and lock` в MiFlash.

---

<a id="steps"></a>
## 🛠 Пошаговая настройка (Ошибки 1–6)

### Ошибка 1: `Block device cust size is too small` (`update_dynamic_partitions` ERROR: 1)
```text
[liblp] Block device cust size is too small (expected 872415232, got 871366656)
Updater process ended with ERROR: 1
```
* **Решение:** запустите [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) ([Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md)) либо поменяйте байты и пересчитайте `SHA-256` вручную ([Ручной патч](MANUAL_PATCH_GUIDE.md)).

### Ошибка 2: Бутлуп в Recovery (1–2 минуты на логотипе ➔ возврат в Recovery)
* **Причина:** демон `vold` на ядре `4.19` требует **`F2FS` + `fscrypt v2`** на `/data`; старая `ext4` не монтируется.
* **Решение:** в OrangeFox откройте **`Меню ➔ Manage Partitions`** ➔ **`Data`** ➔ `Change FS` ➔ **`F2FS`** ➔ Свайп. Повторите для **`Cache`** ➔ **`F2FS`**, затем **`Wipe ➔ Format Data`** ➔ введите `yes` ➔ **`Reboot System`**.

### Ошибка 3: `Logical partition metadata has invalid checksum`
* **Причина:** файлы `unsparse_super_empty.img` / `super_dummy.img` были изменены в HEX-редакторе без пересчёта `SHA-256` заголовка `0PLA`.
* **Решение:** перепатчите исходный нетронутый `.zip` через `patch_tulip_dynamic_rom.ps1` или выполните Шаг 3 из [Ручного патча](MANUAL_PATCH_GUIDE.md).

### Ошибка 4: `Signature verification failed / error: 21`
* **Причина:** кастомные прошивки подписываются публичными `test-keys` вместо приватных ключей Google.
* **Решение:** нажмите **Install anyway** (`Yes`) в AOSP-рекавери или снимите галочку *Zip signature verification* в настройках OrangeFox.

### Ошибка 5: Пустой вывод `fastboot devices`, `< waiting for any device >` или `Access is denied.` в `.bat`
* **Причина:** скрипт драйверов запущен без прав администратора, не установлен драйвер WinUSB либо сбоит USB `3.0` на платформе AMD Ryzen.
* **Решение:** переткните кабель в **чёрный порт USB `2.0`** сзади ПК, нажмите правой кнопкой по [`drivers/install_drivers.cmd`](../../drivers/README.md) ➔ **Запуск от имени администратора** и зажмите **Громкость Вниз + Питание** на `10–15` секунд.

### Ошибка 6: OrangeFox `R12` висит на заставке / кракозябры в `/sdcard` / `Fox Addons` `File doesn't exist!`
* **Причина:** часть неофициальных сборок `R12` зависает на заставке на `tulip`; `R11.1` не расшифровывает `/data` от Android `17` `fscrypt v2`; меню `Fox Addons` требует полного ZIP с `/FFiles` (и содержит старый Magisk `24.3`).
* **Решение:** поставьте **`OrangeFox R11.1` (`fox_R11.1`)**, передавайте архивы через **MicroSD / USB-OTG / `adb sideload`**, а свежий `Magisk*.zip` ставьте напрямую через **Install** (без `Fox Addons`).

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Устранение Ошибки 1 / Ошибки 3 из нетронутого исходного архива ROM на Windows:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip"
```

*Прошивка по USB, если внутренняя память `/sdcard` зашифрована в OrangeFox `R11.1` (откройте на телефоне `Меню ➔ ADB Sideload`):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

*Проверка обнаружения смартфона компьютером после установки драйверов от имени администратора:*

```powershell
fastboot devices
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

Установка проходит этап `update_dynamic_partitions` со статусом `Success` / `0`, `fastboot devices` стабильно видит телефон, а Android `15–17` загружается до экрана настройки за `3–7` минут.

---

<a id="verify"></a>
## ✅ Как проверить

Если после старта системы возникают сбои, соберите полные диагностические логи для разбора:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\tulip_diag.ps1 -Action CollectLogs
```

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

Зажмите **Громкость Вверх + Питание** для входа в OrangeFox `R11.1`, восстановите бэкап с MicroSD или прошейте заведомо рабочую сборку (`VoltageOS 6.0` / `Infinity-X v4.3`) с **F2FS** + `Format Data`. Для возврата на сток MIUI используйте MiFlash строго в режиме **`clean all`** ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Частые ошибки

* Делать «Wipe Cust» раз за разом при `Error 1` (очистка не увеличивает физический размер раздела).
* Запускать драйверные `.bat` двойным кликом без прав администратора.
* Ставить древние архивы `Magisk v20.4` на Android `15–17`.

---

⬅️ **Назад:** [Таблица совместимости](DEVICE_COMPATIBILITY.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md)
