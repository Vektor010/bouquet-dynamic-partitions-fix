# 🚨 Каталог ошибок и проверенные решения (`Error 1`, `F2FS Bootloop`, `OrangeFox`, `Fastboot`)

[🇬🇧 English Version](../en/ERRORS_AND_SOLUTIONS.md) | [📚 К оглавлению](README.md) | [🏠 Главная](../../README_RU.md)

---

## 1. Что это?

Полный справочник реальных ошибок при установке **OrangeFox / TWRP**, работе **Fastboot** на Windows и прошивке **Android 15–17 Dynamic ROM** на **Redmi Note 6 Pro (`tulip`)**.

---

## 2. Зачем это нужно?

Точное понимание причины ошибки (`Error 1`, бутлуп `fscrypt v2`, зависание рекавери R12 или отказ драйвера в Windows) позволяет быстро решить проблему без опасных манипуляций с GPT и без потери IMEI.

---

## 3. Требования

* Текст ошибки из Recovery или PowerShell / `cmd`.
* Кабель Micro-USB (порт **USB 2.0**) и файлы этого репозитория.

---

## 4. Перед началом

> [!CAUTION]
> * **НИКОГДА** не меняйте таблицу GPT через `parted` или `gdisk`.
> * **НИКОГДА** не форматируйте **`Cust` (`/dev/block/mmcblk0p63`)**, **`Persist`** и **`Modem` (`EFS`)**.
> * **НИКОГДА** не выбирайте `clean all and lock` в MiFlash.

---

## 5. Пошаговый разбор ошибок и решений

### Ошибка 1: `Block device cust size is too small` (`update_dynamic_partitions` ERROR: 1)
```text
assert failed: update_dynamic_partitions(package_extract_file("dynamic_partitions_op_list"), package_extract_file("unsparse_super_empty.img"))
[liblp] Block device cust size is too small (expected 872415232, got 871366656)
Updater process ended with ERROR: 1
```
* **Причина:** сборка `bouquet` содержит размер `cust` от `whyred` (`872 415 232` байт), а у `tulip` физически `871 366 656` байт.
* **Решение:** прогоните ZIP через [`scripts\patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) ([Автопатчер](AUTOMATIC_PATCH_GUIDE.md)) или исправьте вручную ([Ручной патч](MANUAL_PATCH_GUIDE.md)).

### Ошибка 2: Вечная перезагрузка в Recovery (`F2FS Bootloop`)
* **Причина:** демон `vold` в Android 15–17 на ядре `4.19` требует шифрования **`fscrypt v2`**, для которого `/data` должен быть в **F2FS**, а не `ext4`.
* **Решение:**
  1. В OrangeFox: `Menu ➔ Manage Partitions` ➔ **Data** ➔ `Change FS` ➔ **F2FS** ➔ свайп.
  2. Повторить для **Cache** ➔ **F2FS**.
  3. Перейти в `Wipe ➔ Format Data` ➔ ввести `yes` ➔ `Reboot System`.

### Ошибка 3: `Logical partition metadata has invalid checksum`
```text
[liblp] Logical partition metadata has invalid checksum
Updater process ended with ERROR: 1
```
* **Причина:** при ручной правке не пересчитаны контрольные суммы **SHA-256** в `LpMetadataHeader`.
* **Решение:** перепатчить исходный ZIP автопатчером или выполнить скрипт пересчёта из [Ручного патча](MANUAL_PATCH_GUIDE.md).

### Ошибка 4: `Signature verification failed / error: 21`
* **Причина:** кастомная сборка подписана тестовыми ключами (`test-keys`).
* **Решение:** некритично — выберите **Yes / Install anyway** или отключите проверку подписи ZIP в настройках OrangeFox.

### Ошибка 5: `fastboot devices` пустой, `< waiting for any device >` или `.bat` пишет `Access is denied.`
* **Причина:** не установлены драйверы, `.bat`-файл запущен без прав администратора (`ERROR: Access is denied.`) либо сбой USB 3.0 на материнской плате AMD Ryzen.
* **Решение:**
  1. Подключите телефон в **чёрный порт USB 2.0** на задней панели ПК (или через USB 2.0-хаб).
  2. Нажмите правой кнопкой по [`drivers\install_drivers.cmd`](../../drivers/README.md) (или фикс-`.bat`) ➔ **Запуск от имени администратора**.
  3. Если телефон завис, зажмите **Громкость Вниз + Питание** на `10–15` секунд до входа в `Fastboot`.

### Ошибка 6: OrangeFox R12 висит на логотипе / в `/sdcard` «иероглифы» / `Fox Addons` пишет `File doesn't exist!`
* **Симптомы:**
  1. Неофициальный `OrangeFox R12.0` зависает на заставке.
  2. В `OrangeFox R11.1` папка `/sdcard` показывает случайные имена папок.
  3. Пункт `Fox Addons ➔ Install Magisk` выдаёт `File doesn't exist! Please reflash recovery using the installation zip.`
* **Причина:** часть неофициальных сборок R12 зависает на `tulip`; R11.1 не умеет авторасшифровывать `fscrypt v2` от Android 17; встроенные аддоны работают только при установке рекавери из полного ZIP (и там устаревший Magisk `24.3`).
* **Решение:**
  1. Используйте стабильный динамический **`OrangeFox R11.1+`**.
  2. Прошивайте файлы через **ADB Sideload** (`Menu ➔ ADB Sideload` -> `adb sideload file.zip`), карту MicroSD или USB-OTG.
  3. Для root прошивайте актуальный `Magisk*.zip` напрямую через **Install**, а не через `Fox Addons`.

---

## 6. Ожидаемый результат

Выбирая нужное решение по точному тексту ошибки, вы безопасно устраняете сбой без риска для GPT, IMEI и загрузчика.

---

## 7. Частые ошибки

* ❌ Повторно форматировать `Cust` (размер раздела от этого не изменится).
* ❌ Запускать `.bat`-фиксы драйверов двойным кликом без прав администратора.
* ❌ Пробовать шить устаревший `Magisk v20.4` на Android 15–17.

---

## 8. Решение проблем

Если телефон перестал грузиться, удерживайте **Громкость Вниз + Питание** `10–15` секунд до входа в `Fastboot`, проверьте `fastboot devices` и загрузите рекавери командой `fastboot boot recovery.img`.

---

## 9. Откат и восстановление

Полный откат на заводскую MIUI (только **`clean all`**) описан в [Резервном копировании и откате](BACKUP_AND_RESTORE.md).
