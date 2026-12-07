[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Ручной бинарный патч**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/MANUAL_PATCH_GUIDE.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](MANUAL_PATCH_GUIDE.md)

# 🛠️ Ручное исправление прошивки (HxD + пересчёт `0PLA` SHA-256)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Для кого** | Мейнтейнеры и продвинутые пользователи, проверяющие каждый байт вручную |
| **Целевые файлы** | `unsparse_super_empty.img` и `super_dummy.img` в корне ZIP прошивки |
| **Инструменты** | **7-Zip** (или WinRAR), HEX-редактор **HxD** / **ImHex**, **Python `3.8+`** |
| **Байты Little-Endian** | `00 00 00 34 00 00 00 00` (`whyred`) ➔ `00 00 F0 33 00 00 00 00` (`tulip`) |
| **Быстрая альтернатива** | [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md) (без Python и HxD на Windows) |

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

Мы извлекаем маленькие служебные образы разметки (`unsparse_super_empty.img` и `super_dummy.img`) из архива `whyred`/`bouquet`, меняем 8 байт размера `cust` вручную в HEX-редакторе **HxD**, пересчитываем хеши **`0PLA` SHA-256** и возвращаем файлы в ZIP через **7-Zip**.

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Эти файлы весом `4–128` КБ не содержат кода Android — это лишь «паспорта разметки» формата `LpMetadata`. В архитектурах ARM/x86 числа записываются в порядке **Little-Endian** (младший байт идёт первым):

| Устройство | Десятичный размер (`cust`) | Hex-число | 8 байт (Little-Endian) |
| :--- | :--- | :--- | :--- |
| **`whyred` (Исходный)** | `872 415 232` байт | `0x34000000` | `00 00 00 34 00 00 00 00` |
| **`tulip` (Требуемый)** | `871 366 656` байт | `0x33F00000` | `00 00 F0 33 00 00 00 00` |

Библиотека Google `liblp` проверяет две контрольные суммы **SHA-256** в каждом заголовке `0PLA` (заголовок и таблицы). Если изменить байты в HxD и забыть пересчитать хеши, рекавери остановится с ошибкой `Logical partition metadata has invalid checksum`.

---

<a id="need"></a>
## 📋 Что понадобится

* Архиватор **7-Zip** (`7-zip.org`) для аккуратной замены файлов внутри ZIP без пересборки всего архива.
* Бесплатный HEX-редактор **HxD** (`mh-nexus.de/en/hxd/`) или **ImHex**.
* **Python `3.8+`** для локального скрипта пересчёта `SHA-256`.
* Рабочая **копия** исходного архива (`ROM-copy.zip`).

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

1. Сделайте копию прошивки (`ROM-copy.zip`) и откройте её в **7-Zip** (не распаковывайте всю прошивку).
2. Перетащите из корня архива в папку `C:\tulip_manual\` файлы `unsparse_super_empty.img` и `super_dummy.img` (если есть).
3. Откройте `unsparse_super_empty.img` в **HxD** ➔ нажмите **Ctrl + F** ➔ вкладка **Hex-values (Шестнадцатеричные значения)** ➔ найдите `00 00 00 34 00 00 00 00`.
4. Замените **каждое** совпадение (проходите все слоты кнопкой **F3**) на `00 00 F0 33 00 00 00 00`. Сохраните файл и повторите шаги для `super_dummy.img` (обычно `4` вхождения).
5. Запустите скрипт `fix_checksums.py` (код ниже) в папке `C:\tulip_manual\`.
6. Перетащите обновлённые `.img` обратно в открытое окно **7-Zip** с подтверждением замены, закройте архиватор и выполните **7-Zip ➔ Тестировать архив**.

> [!WARNING]
> **НЕ ШЕЙТЕ ФАЙЛЫ ДО ШАГА 5!** Сохранение правок в HxD без пересчёта `0PLA` SHA-256 приведёт к ошибке `Logical partition metadata has invalid checksum`.

---

<a id="commands"></a>
## 💻 Команды с объяснением

Сохраните прозрачный локальный скрипт (без сети) под именем `C:\tulip_manual\fix_checksums.py` для пересчёта SHA-256 всех заголовков `0PLA` (`0x414C5030`):

```python
import hashlib, os, struct

def recalculate_lpmeta_checksums(filepath):
    if not os.path.exists(filepath):
        return
    with open(filepath, "r+b") as f:
        raw = bytearray(f.read())

    updated = 0
    for pos in range(0, len(raw) - 80):
        if raw[pos:pos+4] == b"\x30\x50\x4c\x41":
            hdr_size = struct.unpack_from("<I", raw, pos + 8)[0]
            tbl_size = struct.unpack_from("<I", raw, pos + 44)[0]
            if pos + hdr_size + tbl_size > len(raw):
                continue
            tbl_hash = hashlib.sha256(raw[pos + hdr_size : pos + hdr_size + tbl_size]).digest()
            raw[pos + 48 : pos + 80] = tbl_hash
            raw[pos + 12 : pos + 44] = b"\x00" * 32
            hdr_hash = hashlib.sha256(raw[pos : pos + hdr_size]).digest()
            raw[pos + 12 : pos + 44] = hdr_hash
            updated += 1

    with open(filepath, "wb") as f:
        f.write(raw)
    print(f"[OK] Updated {updated} LpMetadata header(s) in {filepath}")

recalculate_lpmeta_checksums("unsparse_super_empty.img")
recalculate_lpmeta_checksums("super_dummy.img")
```

Запуск расчёта из папки `C:\tulip_manual\`:

```bash
python fix_checksums.py
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

* Скрипт `fix_checksums.py` выводит `[OK] Updated ... LpMetadata header(s)` для каждого файла.
* Проверка **7-Zip ➔ Тестировать архив** проходит без ошибок.
* Прошивка в OrangeFox/TWRP проходит этап `update_dynamic_partitions` без `Error 1` и сбоев хеша.

---

<a id="verify"></a>
## ✅ Как проверить

Проверьте готовый архив нашим скриптом в сухом режиме `-WhatIf` (если все слоты заменены верно, скрипт сообщит, что байтов `872415232` больше не осталось):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\tulip_manual\ROM-copy.zip" -WhatIf
```

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

Исходный архив остался целым, так как все правки делались на копии `ROM-copy.zip`. Если возникнет ошибка контрольной суммы, просто удалите копию и обработайте оригинал через [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md).

---

<a id="errors"></a>
## ❓ Частые ошибки

* **Заменили только первое вхождение в HxD:** в резервных слотах (особенно в `super_dummy.img` — 4 раза) остаётся `0x34000000`. Проверяйте кнопкой **F3** до конца файла.
* **Искали как текст вместо Hex:** в окне поиска HxD всегда выбирайте вкладку **Hex-values**.
* **Распаковали весь ROM и запаковали заново вручную:** ломает симлинки и скрипт установки `update-binary`. Всегда перетаскивайте только 1–2 исправленных `.img` внутрь существующего ZIP через **7-Zip**.

---

⬅️ **Назад:** [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Установка Recovery и F2FS](RECOVERY_INSTALLATION.md)
