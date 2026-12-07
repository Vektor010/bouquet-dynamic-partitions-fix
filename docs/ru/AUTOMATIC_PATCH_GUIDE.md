[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Автоматический патчер**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/AUTOMATIC_PATCH_GUIDE.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](AUTOMATIC_PATCH_GUIDE.md)

# ⚡ Автоматический патчер прошивки (исправление `Error 1`)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Поддерживаемые архивы** | Общие архивы `.zip` с Dynamic Partitions для `bouquet` / `whyred` (`Android 15–17`) |
| **Зависимости на Windows** | **Нет** — работает встроенный PowerShell `5.1+` и `.NET` ([`patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1)) |
| **Linux / macOS** | `Python 3.8+` (`7z` по желанию) ([`patch_tulip_dynamic_rom.py`](../../scripts/patch_tulip_dynamic_rom.py)) |
| **Байтовая правка** | `872 415 232` (`0x34000000`) ➔ `871 366 656` (`0x33F00000`) + пересчёт `0PLA` **SHA-256** |
| **Безопасность оригинала** | Исходный `.zip` не изменяется — создаётся новая копия `*-tulip-fixed.zip` |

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

Мы превращаем архив прошивки `whyred`/`bouquet` (который выдаёт на Redmi Note 6 Pro ошибку размера раздела) в готовую для `tulip` сборку `*-tulip-fixed.zip` за несколько секунд на компьютере, не затрагивая память самого телефона.

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Redmi Note 5 Pro (`whyred`) и Redmi Note 6 Pro (`tulip`) работают на одном процессоре Snapdragon 636, поэтому авторы собирают для них единый архив `bouquet`. Но раздел `cust` у `whyred` равен `832.0 MiB` (`872 415 232` байт), а у `tulip` — **`830.8 MiB` (`871 366 656` байт)**, на `1` МиБ меньше. Во время прошивки библиотека Android `liblp` проверяет служебные файлы `unsparse_super_empty.img` / `super_dummy.img` и останавливает процесс с **`Error 1: Block device cust size is too small`**.

Скрипт находит размер `whyred` в этих заголовках, заменяет его на точный размер `tulip` и заново рассчитывает контрольные суммы **SHA-256** формата `0PLA`.

---

<a id="need"></a>
## 📋 Что понадобится

* ПК на Windows `10/11` (никаких доп. программ устанавливать не нужно) либо Linux/macOS с `Python 3.8+`.
* Скачанный `.zip` архив кастомной прошивки Android `15/16/17`.
* Свободное место на диске под копию архива (~`1.5–2.5` ГБ).

> [!NOTE]
> Если прошивка уже адаптирована под `tulip` (содержит `871 366 656` Б или общую группу `6 236 930 048` Б), скрипт честно напишет `No Whyred cust size (872415232) found` и не будет ломать рабочий ZIP.

> [!WARNING]
> **Владельцам Redmi Note 5 Pro (`whyred`):** **НЕ применяйте** этот патчер для установки прошивки на `whyred`! У `whyred` с завода `cust` равен `872 415 232` Б (`832.0 MiB`), поэтому ошибка `Error 1` там не возникает (на живом `whyred` скрипт не проверялся). Шейте общую сборку `bouquet` напрямую без патча.

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

1. **Способ 1 — Перетаскивание мышкой (самый простой на Windows):** откройте папку `scripts\` в Проводнике, перетащите файл прошивки `.zip` прямо на **`patch_tulip_dynamic_rom.ps1`** и подождите `5–20` секунд. Рядом появится файл `*-tulip-fixed.zip`.
2. **Способ 2 — Через PowerShell:** выполните команду из корневой папки репозитория (см. ниже).
3. **Способ 3 — Linux / macOS:** используйте скрипт на Python (`patch_tulip_dynamic_rom.py`).
4. Перенесите **`*-tulip-fixed.zip`** на карту памяти MicroSD / USB-OTG или прошейте с ПК через **`adb sideload`**, затем выполните шаги `F2FS` из [Установки Recovery](RECOVERY_INSTALLATION.md).

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Windows PowerShell — создаёт готовую копию `<имя>-tulip-fixed.zip` без изменения исходного файла:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip"
```

*Windows PowerShell — безопасная проверка без записи файлов (`-WhatIf`), чтобы увидеть, нужен ли патч данному архиву:*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\my-bouquet-rom.zip" -WhatIf
```

*Linux / macOS (`Python 3.8+`):*

```bash
python3 scripts/patch_tulip_dynamic_rom.py "/path/to/my-bouquet-rom.zip"
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

В консоли появятся строки о замене байтов, пересчёте SHA-256 и проверке целостности потока ZIP:

```text
[INFO   ] [unsparse_super_empty.img] Replaced 1 instance(s) of Whyred cust size (872415232 -> 871366656)
[INFO   ] [unsparse_super_empty.img] Re-checksummed 1 LpMetadata header(s)
[INFO   ] [super_dummy.img] Replaced 4 instance(s) of Whyred cust size (872415232 -> 871366656)
[SUCCESS] Output CRC32/stream verification passed: C:\ROMs\my-bouquet-rom-tulip-fixed.zip
```

---

<a id="verify"></a>
## ✅ Как проверить

Вы можете запустить встроенную автоматическую проверку `.NET`-патчера прямо на своём ПК (тестирует реальную обработку тестового ROM ZIP):

```powershell
powershell -ExecutionPolicy Bypass -File .\tests\test_powershell_scripts.ps1
```

Ожидаемый итог: `17 run, 0 failed`.

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

Пока вы не начали прошивку в рекавери, смартфон вообще не затрагивается, а исходный `.zip` остаётся нетронутым. Для отмены достаточно удалить `*-tulip-fixed.zip`.

---

<a id="errors"></a>
## ❓ Частые ошибки

* **По ошибке прошили исходный `.zip`:** всегда проверяйте, чтобы в имени файла перед `.zip` было окончание **`-tulip-fixed`**.
* **Нажали перезагрузку без перевода в `F2FS`:** патчер убирает `Error 1`, но `Data` и `Cache` всё равно нужно перевести в **F2FS** и сделать `Format Data` (`yes`).
* **Забыли кавычки в пути с пробелами:** заключайте `"C:\Мои Прошивки\rom.zip"` в двойные кавычки.
* **Ошибка политики PowerShell (`Execution of scripts is disabled`):** обязательно запускайте с флагом `-ExecutionPolicy Bypass`.

---

⬅️ **Назад:** [Быстрый старт](GETTING_STARTED.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Установка Recovery и F2FS](RECOVERY_INSTALLATION.md)
