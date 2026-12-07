# ⚡ Автоматический патчер прошивок (исправление Error 1 на Tulip)

[🇬🇧 English Version](../en/AUTOMATIC_PATCH_GUIDE.md) | [📚 К оглавлению](README.md) | [🏠 Главная](../../README_RU.md)

---

## 1. Что это?

Инструмент за 5–20 секунд исправляет ошибку **`Error 1: Block device cust size is too small`** внутри `.zip`-архива прошивки для **Redmi Note 6 Pro (`tulip`)** и сохраняет готовую копию `*-tulip-fixed.zip`.

---

## 2. Зачем это нужно?

Многие кастомные ROM Android 15, 16 и 17 выходят единым архивом **`bouquet`** сразу для **Redmi Note 5 Pro (`whyred`)** и **Redmi Note 6 Pro (`tulip`)**.
* На `whyred` физический раздел `cust` равен `832` МиБ (`872 415 232` байт).
* На `tulip` раздел `cust` равен `830.8` МиБ (`871 366 656` байт) — ровно на `1` МиБ (`1 048 576` байт) меньше.

Из-за этого библиотека `liblp` в OrangeFox/TWRP прерывает установку с **Error 1**. Патчер меняет размер в `unsparse_super_empty.img` и `super_dummy.img` и пересчитывает контрольные суммы **SHA-256** заголовка `LpMetadataHeader`.

---

## 3. Требования

| Режим | ОС | Нужен ли Python / 7-Zip? | Скрипт |
| :--- | :--- | :--- | :--- |
| **Встроенный режим `.NET` на Windows (рекомендуется)** | Windows 10 / 11 (64-bit) | **Нет** (работает на штатном PowerShell 5.1+, без Python и 7-Zip) | [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) |
| **Кроссплатформенный режим Python** | Windows / Linux / macOS | Python `3.8+` (`7z` опционально для ускорения) | [`scripts/patch_tulip_dynamic_rom.py`](../../scripts/patch_tulip_dynamic_rom.py) |

---

## 4. Перед началом

* **Не патчите прошивку зря, если она уже шьётся:** если в `dynamic_partitions_op_list` уже прописан размер `tulip` (`6 236 930 048` байт для группы, а не `872 415 232`), ошибка Error 1 не возникает. Если патчер пишет `No Whyred cust size (872415232) found`, прошивку можно шить без патча.
* **Исходный файл сохраняется:** оригинал `.zip` не перезаписывается без флага `-Force` / `--force`.

---

## 5. Пошаговая инструкция

### Способ 1: Перетаскивание мышью (самый простой на Windows)
1. Откройте папку `scripts\` в Проводнике.
2. Перетащите скачанный `.zip` прошивки прямо на файл **`patch_tulip_dynamic_rom.ps1`**.
3. Подождите 5–20 секунд, пока скрипт пересчитает SHA-256 и проверит целостность **CRC32**.

### Способ 2: Команда в PowerShell (Windows)
Выполните из корня репозитория:
```powershell
# Создаёт исправленную копию <ROM>-tulip-fixed.zip, не трогая исходный архив
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip"
```
* **Что делает:** достаёт только `unsparse_super_empty.img` и `super_dummy.img`, заменяет `872415232` на `871366656`, обновляет хеши SHA-256 заголовка `0PLA`, собирает `*-tulip-fixed.zip` и проверяет целостность.
* **Безопасный тестовый прогон без создания файла (`-WhatIf`):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip" -WhatIf
  ```

### Способ 3: Linux / macOS (Python)
```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/my-bouquet-rom.zip"
```

---

## 6. Ожидаемый результат

```text
[INFO   ] [unsparse_super_empty.img] Replaced 1 instance(s) of Whyred cust size (872415232 -> 871366656)
[INFO   ] [unsparse_super_empty.img] Re-checksummed 1 LpMetadata header(s)
[INFO   ] [super_dummy.img] Replaced 4 instance(s) of Whyred cust size (872415232 -> 871366656)
[SUCCESS] Output CRC32/stream verification passed: C:\ROMs\my-bouquet-rom-tulip-fixed.zip
```

Прошейте `*-tulip-fixed.zip` в OrangeFox/TWRP, переведите **Data** и **Cache** в **F2FS** и выполните **Format Data** (`yes`) до перезагрузки.

---

## 7. Частые ошибки

* ❌ По привычке прошить исходный `.zip` вместо нового `*-tulip-fixed.zip`.
* ❌ Перезагрузиться сразу после прошивки без перевода `/data` в **F2FS** и `Format Data` (даст бутлуп в рекавери).
* ❌ Править `.img` в Hex-редакторе без пересчёта SHA-256.

---

## 8. Решение проблем

| Сообщение / Ошибка | Причина и решение |
| :--- | :--- |
| `No Whyred cust size (872415232) found` | Архив уже рассчитан под `tulip` (`871 366 656`) либо использует другую таблицу — попробуйте прошить оригинал. |
| `Выполнение сценариев отключено в этой системе` | Обязательно запускайте с флагом `-ExecutionPolicy Bypass`, как в Способе 2. |
| `File not found` | Берите путь к архиву в кавычки `"..."`, если в папках есть пробелы. |

---

## 9. Откат и восстановление

Исходный архив `.zip` на ПК остаётся нетронутым, а сам телефон во время работы патчера не меняется. Для отката достаточно удалить `*-tulip-fixed.zip` или воспользоваться [Инструкцией по бэкапу и откату](BACKUP_AND_RESTORE.md).
