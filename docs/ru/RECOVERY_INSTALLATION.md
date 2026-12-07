[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Установка Recovery и F2FS**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/RECOVERY_INSTALLATION.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](RECOVERY_INSTALLATION.md)

# 📲 Установка Recovery и прошивка (OrangeFox / TWRP + F2FS)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Целевое устройство** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`, `SDM636`, `A-only`, `ARB 4`) |
| **Рекомендуемое Recovery** | **OrangeFox `R11.1` (`fox_R11.1`)** *(используйте `R11.1`, если `R12` висит на заставке)* |
| **Требуемая ФС** | **`F2FS`** на разделах `/data` и `/cache` + **`Format Data` (`yes`)** |
| **Способ доставки ZIP** | Карта MicroSD, USB-OTG или **`adb sideload`** *(R11.1 не расшифровывает `/data` от A17)* |
| **Справочник Fastboot** | [Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md) |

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

Мы устанавливаем кастомное рекавери (**OrangeFox `R11.1`** или **TWRP**) с компьютера через режим **Fastboot**, прошиваем исправленный архив `*-tulip-fixed.zip` и переводим `/data` и `/cache` в файловую систему **F2FS**, чтобы Android `15–17` запустился чисто и не возвращался в рекавери.

![Матрица диагностики ошибок в Recovery](../../assets/branding/cyber_60fps_recovery_ru.svg)

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

* **Fastboot** (`Громкость Вниз + Питание`) — сервисный режим загрузчика для записи образа `recovery.img` с ПК до старта Android.
* **Кастомное Recovery (`OrangeFox` / `TWRP`)** — заменяет ограниченное заводское рекавери Xiaomi, позволяя делать бэкапы, переключать файловую систему (`ext4` <-> `F2FS`) и ставить сторонние `.zip`.
* **F2FS (`fscrypt v2`)** — файловая система для флеш-памяти, обязательная для `/data` и `/cache` на ядре Linux `4.19` в Android `15–17`. На старой `ext4` демон `vold` падает и отправляет телефон обратно в рекавери.

---

<a id="need"></a>
## 📋 Что понадобится

* Redmi Note 6 Pro (`tulip`) с разблокированным загрузчиком и зарядом `60%+`.
* Драйверы Windows ([`drivers/install_drivers.cmd`](../../drivers/README.md) от имени администратора) и Google Platform Tools (`adb`, `fastboot`).
* **OrangeFox `R11.1` (`fox_R11.1`)** для `tulip` (`recovery.img`, извлечённый из архива), либо актуальный `tulip` TWRP.
* Исправленный ZIP-архив (`*-tulip-fixed.zip` из [Автоматического патчера](AUTOMATIC_PATCH_GUIDE.md)).
* Карта MicroSD, USB-OTG или кабель USB `2.0` для `adb sideload`.

> [!CAUTION]
> **ОБЯЗАТЕЛЬНЫЕ ПРАВИЛА БЕЗОПАСНОСТИ:**
> 1. Перенесите фото на компьютер и заранее сделайте бэкап **`EFS`**, **`Persist`**, **`Modem`** и **`Boot`** на MicroSD/USB-OTG ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).
> 2. **НИКОГДА не очищайте разделы `Cust` (`/dev/block/mmcblk0p63`), `Persist` и `Modem`!**
> 3. На компьютерах **AMD Ryzen** подключайтесь строго в чёрный порт **USB 2.0** (или USB 2.0 хаб).

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

### Часть А — Установка кастомного Recovery через Fastboot
1. Выключите смартфон, затем зажмите **Громкость Вниз + Питание** на `5–7` секунд до надписи **FASTBOOT** и подключите кабель.
2. Проверьте обнаружение ПК, кодовое имя (`tulip`) и разблокировку (`Device unlocked: true`) командами ниже.
3. Прошейте `recovery.img` и **сразу выполните `fastboot boot recovery.img`** — не запускайте обычную MIUI, иначе она сотрёт кастомное рекавери обратно на стоковое.
4. *(Если ставили из архива `OrangeFox-*.zip`)* Зайдя в OrangeFox, прошейте полный архив `OrangeFox-*.zip` через **Файлы** или `adb sideload`, чтобы закрепить скрипты выживания.

### Часть Б — Прошивка ROM и настройка F2FS
5. Передайте `YourROM-tulip-fixed.zip` с MicroSD/OTG либо откройте **`Меню ➔ ADB Sideload ➔ Свайп`** и отправьте архив с ПК командой `adb sideload`.
6. Дождитесь завершения с надписью **`Success` / `Process ended with signal: 0`**.
7. **СТОП — НЕ НАЖИМАЙТЕ `Reboot System` СРАЗУ!**
8. В **OrangeFox**: перейдите в **`Меню ➔ Manage Partitions`** ➔ **`Data`** ➔ **`Change FS`** ➔ **`F2FS`** ➔ Свайп. Повторите то же самое для **`Cache`** ➔ **`F2FS`**.
   *(В **TWRP**: `Wipe ➔ Advanced Wipe` ➔ отметьте ТОЛЬКО `Data` ➔ `Repair or Change File System` ➔ `Change File System` ➔ `F2FS` ➔ Свайп. Повторите для `Cache`.)*
9. Откройте **`Wipe ➔ Format Data`** ➔ введите **`yes`** ➔ подтвердите ➔ нажмите **`Reboot System`**.

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Проверка соединения по USB в режиме Fastboot (выводит ID и `fastboot`):*

```powershell
fastboot devices
```

*Проверка кодового имени модели (`tulip` или `twolip`, защита от чужого образа):*

```powershell
fastboot getvar product
```

*Проверка разблокировки загрузчика (`Device unlocked: true`):*

```powershell
fastboot oem device-info
```

*Запись образа рекавери (файл `recovery.img` должен лежать в текущей папке):*

```powershell
fastboot flash recovery recovery.img
```

*Мгновенный запуск рекавери из памяти, чтобы MIUI не перезаписала его:*

```powershell
fastboot boot recovery.img
```

*Передача пропатченного ZIP по USB (при активном окне `Меню ➔ ADB Sideload` в OrangeFox):*

```powershell
adb sideload "C:\ROMs\YourROM-tulip-fixed.zip"
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

* Команда `fastboot flash recovery recovery.img` завершается со статусом `OKAY`, и смартфон загружается в **OrangeFox `R11.1`**.
* Прошивка устанавливается с результатом **`Success` / код `0`** и без `Error 1`.
* Первая загрузка Android завершается за **`3–7` минут** после перевода `Data`/`Cache` в **F2FS** и `Format Data`.

---

<a id="verify"></a>
## ✅ Как проверить

В запущенном Android (при включённой отладке USB) или из ADB-оболочки OrangeFox убедитесь, что `/data` работает на `f2fs`:

```powershell
adb shell df -T /data
```

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

* **Если новая сборка не грузится:** зажмите **Громкость Вверх + Питание** для входа в OrangeFox, установите проверенную сборку (`VoltageOS 6.0` или `Project Infinity-X v4.3`), переведите `Data`/`Cache` ➔ **F2FS** и выполните `Format Data` (`yes`).
* **Полный возврат на заводскую MIUI:** прошейте `.tgz` в MiFlash строго в режиме **`clean all`** (`flash_all.bat`) согласно [Бэкапу и восстановлению](BACKUP_AND_RESTORE.md).

---

<a id="errors"></a>
## ❓ Частые ошибки

* **Нет кнопки `F2FS` / ошибка `mkfs.f2fs not found`:** рекавери устарело — установите **OrangeFox `R11.1`** для `tulip`.
* **OrangeFox `R12` зависает на логотипе:** прошейте **OrangeFox `R11.1` (`fox_R11.1`)**.
* **Пункт `Fox Addons` пишет `File doesn't exist`:** в R11 зашифрована внутренняя память `/sdcard` на Android `17` или нет `/FFiles`; устанавливайте `Magisk*.zip` напрямую через **Install** / `adb sideload`.

---

⬅️ **Назад:** [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Бэкап и восстановление](BACKUP_AND_RESTORE.md)
