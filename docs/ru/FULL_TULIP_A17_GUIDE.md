# 📖 Полное руководство по прошивке Redmi Note 6 Pro (`tulip`) на Android 15–17

[📚 К оглавлению](README.md) | [⚡ Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md) | [🚨 Каталог ошибок](ERRORS_AND_SOLUTIONS.md)

Единая практическая инструкция: от установки драйверов и динамического Recovery до форматирования `F2FS` (даже если в рекавери от прошивки нет графического меню), распаковки/сборки ZIP прошивки и устранения всех типовых ошибок.

---

## 1. Подготовка ПК: драйверы и папка ADB

1. **Драйверы (`drivers\install_drivers.cmd`):**
   - Запустите `drivers\install_drivers.cmd` (проверка прав работает через `fltmc` даже при отключённой службе `LanmanServer`).
   - Пакет **Xiaomi USB Driver** (`VID_2717`, `VID_18D1`) ставится автоматически.
   - При шаге установки **Google USB Driver** Windows может показать окно безопасности для издателя `Google LLC` — нажмите **«Установить»**.
   - **Владельцам ПК на AMD Ryzen:** подключайте телефон кабелем **только в чёрный порт USB 2.0** на задней панели материнской платы (через USB 3.0/3.1 контроллеры AMD команда `fastboot` часто зависает на `< waiting for any device >`).

2. **Утилиты ADB / Fastboot:**
   - Скрипты в папке `scripts/` автоматически ищут `adb.exe` либо в системном `PATH`, либо в соседней папке `adb\adb.exe`.

---

## 2. Бэкап перед любыми действиями

> [!CAUTION]
> Переход на динамические прошивки или смена файловой системы `Data` на `F2FS` полностью стирает внутреннюю память! Сохраните фото и файлы на ПК заранее.

1. **В рекавери (OrangeFox / TWRP):** сделайте бэкап **EFS** (`modemst1`, `modemst2`, `fsc`, `fsg`), **Modem** и **Persist** на карту MicroSD или скопируйте на ПК.
2. **Бэкап текущего ядра (`boot` и `vbmeta`) через ADB (при наличии root):**
   ```powershell
   adb shell "dd if=/dev/block/bootdevice/by-name/boot of=/data/local/tmp/boot_backup.img bs=4096"
   adb shell "dd if=/dev/block/bootdevice/by-name/vbmeta of=/data/local/tmp/vbmeta_backup.img bs=4096"
   adb pull /data/local/tmp/boot_backup.img .
   adb pull /data/local/tmp/vbmeta_backup.img .
   adb shell "rm -f /data/local/tmp/boot_backup.img /data/local/tmp/vbmeta_backup.img"
   ```
   Откат в случае неудачной прошивки ядра через Fastboot:
   ```powershell
   fastboot flash boot boot_backup.img
   fastboot reboot
   ```

---

## 3. Установка динамического Recovery (OrangeFox / TWRP)

1. Переведите телефон в **Fastboot** (`Громкость Вниз + Питание` на выключенном телефоне, либо `adb reboot bootloader`).
2. Проверьте устройство и статус:
   ```powershell
   fastboot devices
   fastboot getvar product      # Должно быть: tulip (или twolip)
   fastboot getvar anti         # На Tulip обычно: anti: 4 (не откатывайтесь на MIUI с anti <= 3)
   fastboot oem device-info     # Обязательно: Device unlocked: true
   ```
3. Прошейте и **сразу же** запустите рекавери (чтобы стоковая MIUI не затёрла его при обычной загрузке):
   ```powershell
   fastboot flash recovery recovery.img
   fastboot boot recovery.img
   ```
4. Если OrangeFox поставлялся как ZIP-архив: в самом OrangeFox перейдите во вкладку **Files** и прошейте `OrangeFox-*.zip` для закрепления служебных скриптов.

> [!NOTE]
> **Если в OrangeFox папка `/sdcard` отображается случайными буквами и цифрами:**
> Это не поломка и не потеря данных — многие сборки OrangeFox (на базе Android 12 с `OF_SKIP_FBE_DECRYPTION=1`) не умеют расшифровывать `fscrypt v2` от Android 15–17. Ваши данные в системе целы. Прошивайте ZIP-архивы через **`ADB Sideload`**, карту **MicroSD** или **USB-OTG** флешку.

---

## 4. Подготовка архива прошивки (устранение Error 1 и пересборка ZIP)

### Способ А: Автоматический патч в 1 клик (Python и 7-Zip не требуются)

Если прошивка собрана как unified `bouquet` под Whyred (`cust` = `872 415 232` Б) вместо Tulip (`cust` = `871 366 656` Б), при установке возникает **Error 1 (`Block device cust size is too small`)**.

Запустите в PowerShell:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\путь\к\ROM.zip"
```
Скрипт работает даже на чистой Windows (использует Python/7-Zip, если они есть, или встроенный .NET-патчер), сам правит `unsparse_super_empty.img` и `super_dummy.img`, пересчитывает контрольные суммы `SHA-256` заголовка и таблиц `LpMetadata` и сохраняет готовый файл `ROM-tulip-fixed.zip`.

### Способ Б: Как распаковать, поправить вручную и правильно собрать ZIP обратно

Когда это нужно (например, если в `META-INF/com/google/android/updater-script` зашита проверка только под `whyred` или нужно вручную заменить файлы):

1. **Распакуйте архив** в отдельную чистую папку (например `C:\rom_work\`).
   Внутри динамического ROM для `tulip` обычно находятся:
   - `META-INF/com/google/android/updater-script` и `update-binary`
   - `boot.img`, `vbmeta.img` (иногда `recovery.img`)
   - `unsparse_super_empty.img`, `super_dummy.img`, `dynamic_partitions_op_list`
   - `system.new.dat.br`, `system.transfer.list` (аналогично для `vendor`, `product`, `system_ext`, `odm`)
2. **Что можно исправить вручную:**
   - **Проверка устройства в `updater-script`:** откройте `META-INF\com\google\android\updater-script` в редакторе с поддержкой **LF** (VS Code, Notepad++) и проверьте строки `assert(getprop("ro.product.device") == ...)` — при необходимости добавьте `"tulip"` / `"twolip"` / `"bouquet"` (или аккуратно удалите лишнюю проверку модели, **не меняя** окончания строк с `LF` на `CRLF`).
   - **Размер `cust` (`Error 1`):** подробный hex-метод и пересчёт SHA-256 описаны в [MANUAL_PATCH_GUIDE.md](MANUAL_PATCH_GUIDE.md), но быстрее выполнить `patch_tulip_dynamic_rom.ps1`.
3. **Как правильно собрать ZIP обратно (частая ошибка новичков!):**
   - **Нельзя** сжимать саму папку `C:\rom_work\` целиком — иначе внутри архива всё окажется в подпапке `rom_work\META-INF\...`, и рекавери выдаст ошибку `Invalid zip file format`!
   - Откройте папку `C:\rom_work\`, выделите **все файлы и папки внутри неё** (`META-INF`, `boot.img`, `system.*`, `unsparse_super_empty.img` и т.д.) → ПКМ → **7-Zip → Добавить к архиву...**.
   - Формат архива: строго **`zip`** (не `7z` и не `rar`).
   - Уровень сжатия: **`Без сжатия` (`Store`)** или **`Быстрый` (`Fast`)** (поскольку `.dat.br` уже сжаты алгоритмом Brotli, повторное сжатие только тратит время и может замедлить распаковку в рекавери).
   - После сборки проверьте целостность: `7z t ROM-repacked.zip`.

---

## 5. Установка прошивки и форматирование в `F2FS`

> [!IMPORTANT]
> Прошивки Android 15–17 на ядре `4.19` используют шифрование `fscrypt v2` и требуют файловую систему **`F2FS`** для `/data` и `/cache`. Если оставить `ext4`, после прошивки телефон уйдёт в бесконечную перезагрузку обратно в рекавери.

### Шаг 1. Установка архива ROM
- **Через файл в рекавери (MicroSD / USB-OTG):** *Files / Install* → выбрать `ROM-tulip-fixed.zip` → *Swipe to Install*.
- **Через ПК (`ADB Sideload`):** в рекавери выберите *ADB Sideload* (или *Apply update → Apply from ADB*), затем на ПК выполните:
  ```powershell
  adb sideload "C:\путь\к\ROM-tulip-fixed.zip"
  ```
*(Если рекавери ругается на проверку подписи `Signature verification failed / Error 21` — нажмите **Install anyway / Yes** или отключите проверку подписи в настройках рекавери).*

### Шаг 2. Как перевести `Data` и `Cache` в `F2FS`

#### Вариант 1: В OrangeFox / TWRP (есть графическая оболочка)
1. **Не перезагружайтесь в систему сразу после прошивки ROM!**
2. Перейдите в **Menu → Manage Partitions**:
   - Выберите **Data** → **Change FS** → **F2FS** → подтвердите свайпом.
   - Выберите **Cache** → **Change FS** → **F2FS** → подтвердите свайпом.
3. Перейдите в **Wipe → Format Data** → введите `yes` → подтвердите.
4. Нажмите **Reboot System**.

#### Вариант 2: Если поставилось рекавери от самой прошивки (AOSP / Lineage Recovery), где НЕТ меню `Change FS`!
Многие ROM перезаписывают рекавери на минималистичное AOSP Recovery, в котором есть только *Factory reset / Format data* (который может форматировать по `fstab` без явного переключения в F2FS). Есть **два надёжных решения**:

- **Способ 2А (Рекомендуемый — временная загрузка OrangeFox без затирания рекавери прошивки):**
  1. В AOSP Recovery выберите **Reboot to bootloader** (или зажмите `Громкость Вниз + Питание`).
  2. На ПК выполните **без `flash`** (только временный запуск в ОЗУ!):
     ```powershell
     fastboot boot recovery.img
     ```
  3. Телефон загрузится в OrangeFox с графической оболочкой. Сделайте смену **Data** и **Cache** на **F2FS** и **Format Data → `yes`** по Варианту 1, затем **Reboot System**.
  *(Либо прошейте OrangeFox постоянно командой `fastboot flash recovery recovery.img`, если хотите всегда оставлять его.)*

- **Способ 2Б (Через консоль `adb shell` прямо из рекавери с ADB):**
  Если в AOSP Recovery включён ADB (или в терминале рекавери), выполните команды:
  ```powershell
  adb shell "umount /data 2>/dev/null || true; umount /cache 2>/dev/null || true"
  adb shell "which make_f2fs mkfs.f2fs"
  ```
  Затем отформатируйте `userdata` и `cache` в `F2FS` (используя `make_f2fs` или `mkfs.f2fs`, в зависимости от того, какой бинарник показала команда выше):
  ```powershell
  adb shell "make_f2fs -g android -f -O encrypt,extra_attr,inode_checksum,sb_checksum /dev/block/bootdevice/by-name/userdata"
  adb shell "make_f2fs -g android -f -O extra_attr,inode_checksum,sb_checksum /dev/block/bootdevice/by-name/cache"
  ```
  Проверьте, что файловая система действительно изменилась на `f2fs`:
  ```powershell
  adb shell "blkid /dev/block/bootdevice/by-name/userdata /dev/block/bootdevice/by-name/cache"
  ```
  Обе строки должны содержать `TYPE="f2fs"`. После этого перезагружайтесь в систему (`adb reboot`).

---

## 6. Быстрая шпаргалка по ошибкам

| Ошибка | Причина | Решение |
|---|---|---|
| `Error 1: Block device cust size is too small (expected 872415232, got 871366656)` | Прошивка собрана под `whyred` (`832 МБ cust`), на `tulip` физически `830.8 МБ` | Пропатчить ZIP через `patch_tulip_dynamic_rom.ps1` |
| `Logical partition metadata has invalid checksum` | Правка `unsparse_super_empty.img` без пересчёта SHA-256 | Использовать `patch_tulip_dynamic_rom.ps1` / `.py` (автоматический SHA-256) |
| `Error 21 / Signature verification failed` | Архив подписан тестовыми ключами | Нажать *Install anyway* или отключить Zip signature verification |
| После прошивки телефон сразу уходит обратно в рекавери | Разделы `/data` или `/cache` остались в `ext4` | Перевести `Data` и `Cache` в `F2FS` + `Format Data (yes)` (раздел 5) |
| `Invalid zip file format` после пересборки | Архив упакован как `rar`/`7z` или файлы лежат внутри лишней подпапки | Запаковать **внутреннее содержимое** папки в `.zip` с корнем `META-INF/` |
| `< waiting for any device >` в Fastboot | Нет драйверов или порт USB 3.0 на AMD Ryzen | Установить драйверы через `drivers\install_drivers.cmd`, подключить в чёрный порт USB 2.0 |
| После первого запуска система фризит на 4 ГБ ОЗУ | Отключён или не поднялся ZRAM, включён блюр/анимации, высокий `sched_upmigrate` | При наличии KernelSU/ADB Root запустить `.\scripts\optimize_android17.ps1` |

---

## 7. Оптимизация Android 17 после первого запуска (при наличии Root)

После загрузки в Android 17 и включения **Отладки по USB + ADB Root** (в менеджере KernelSU / BakaSU):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\optimize_android17.ps1
```
Скрипт:
- отключает анимации (`0`) и блюр/прозрачность окон,
- включает `2.5 ГБ ZRAM (LZ4)` с правильным синтаксисом `swapon -p 32758 /dev/block/zram0`,
- настраивает `mq-deadline` + `512 КБ` read-ahead для eMMC 5.1 и пороги `sched_downmigrate=55` / `sched_upmigrate=75` (если поддерживаются ядром),
- компилирует ключевые системные приложения через `cmd package compile -m speed` и убирает лишние фоновые пакеты для `user 0`.

Полный откат всех изменений скрипта:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\restore_android17.ps1
```
