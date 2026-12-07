[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Устройство разделов GPT**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/PARTITIONS_EXPLAINED.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](PARTITIONS_EXPLAINED.md)

# 🧩 Разделы GPT, размер `cust` и Retrofit Dynamic Partitions простыми словами

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Сравнение платформ** | `tulip` vs `whyred` (`Snapdragon 636`, `eMMC 5.1`, `mmcblk0`) |
| **Размер `cust` на `tulip` (`/dev/block/mmcblk0p63`)** | **`871 366 656` байт** (`0x33F00000`, `830.8 MiB`) |
| **Размер `cust` на `whyred`** | **`872 415 232` байт** (`0x34000000`, `832.0 MiB`, больше на `1` МиБ) |
| **Виртуальная группа** | `qti_dynamic_partitions` (`system` + `cust` через драйвер `dm-linear`) |
| **Замеры разработчика** | [Отчёт VoltageOS v11 vs Infinity X v4.3](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md) |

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

Мы разбираем, как устроена внутренняя флеш-память **Xiaomi Redmi Note 6 Pro (`tulip`)**, почему схема **Retrofit Dynamic Partitions** прерывает прошивку с `Error 1` на метаданных от **Redmi Note 5 Pro (`whyred`)** и как безопасно посмотреть реальный объём блоков в режиме «только чтение».

![Схема архитектуры Retrofit Dynamic Partitions на Tulip](../../assets/branding/cyber_60fps_partitions.svg)

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

Даже если вы впервые слышите эти термины, вот суть простыми словами:

* **Таблица GPT:** постоянная разметка чипа `eMMC 5.1` на физические разделы (`boot`, `recovery`, `system`, `vendor`, `cust`, `userdata`).
* **Retrofit Dynamic Partitions (`qti_dynamic_partitions`):** с Android `10` система размещается внутри единого динамического контейнера `super`. Поскольку на аппаратах `2018` года его физически нет, драйвер ядра `dm-linear` объединяет старый `system` и свободный `cust` в общий виртуальный пул (`~6.2` ГБ).
* **`unsparse_super_empty.img` / `super_dummy.img`:** маленькие бинарные файлы (`liblp` / `0PLA`) внутри ZIP прошивки, где записан точный размер блоков `system` и `cust`.
* **`F2FS` (`fscrypt v2`):** быстрая файловая система для флеш-памяти, обязательная на `/data` и `/cache` в свежих сборках Android `15–17`.

Поскольку на `whyred` раздел `cust` больше ровно на **`1 048 576` байт (`1` МиБ)** — `872 415 232` Б против `871 366 656` Б на `tulip` — рекавери сразу выдаёт `Block device cust size (871366656) is too small` ещё до распаковки файлов.

---

<a id="need"></a>
## 📋 Что понадобится

* Смартфон в **OrangeFox** (или в Android с включённой отладкой USB), если вы хотите проверить размер блоков в режиме чтения.
* Утилита `adb` на ПК (`winget install Google.PlatformTools`).

> [!CAUTION]
> **НИКОГДА НЕ ФОРМАТИРУЙТЕ И НЕ УВЕЛИЧИВАЙТЕ `cust` (`/dev/block/mmcblk0p63`)!**
> Очистка стирает только файлы внутри раздела, но **не меняет** его физические границы в GPT. Ручная правка GPT через `parted`/`gdisk` опасна полным сбоем разметки `eMMC`.

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

1. При желании проверьте фактический объём блока `cust` на своём устройстве через команды чтения `blockdev` / `lpdump` ниже.
2. Перед прошивкой любого общего архива `whyred`/`bouquet` адаптируйте только файлы `unsparse_super_empty.img` / `super_dummy.img` на ПК через [Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md).

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Чтение физического размера блока `cust` (`mmcblk0p63`) в байтах напрямую из ядра Linux (без записи):*

```powershell
adb shell blockdev --getsize64 /dev/block/by-name/cust
```

*Просмотр активной разметки динамической группы `qti_dynamic_partitions` (при активной системе или рекавери):*

```powershell
adb shell lpdump
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

* Команда `blockdev --getsize64 /dev/block/by-name/cust` возвращает ровно **`871366656`** на любом `tulip`.
* Утилита `lpdump` отображает пул `qti_dynamic_partitions` (например, `6 236 930 048` байт максимального размера на Project Infinity-X `v4.3`), собранный из `system` + `cust`.

---

<a id="verify"></a>
## ✅ Как проверить

Проверьте любой архив прошивки на соответствие `871366656` без создания копии с флагом `-WhatIf`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip" -WhatIf
```

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

* **Сброс повреждённой динамической таблицы:** прошивка проверенного `*-tulip-fixed.zip` и `Format Data` (`yes`) в OrangeFox `R11.1` заново перестраивает `qti_dynamic_partitions`.
* **Возврат на оригинальную не-ретрофит разметку MIUI:** прошейте `.tgz` через MiFlash строго в режиме **`clean all`** ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Частые ошибки

* **Миф «Wipe Cust исправит Error 1»:** форматирование чистит файлы, а не границу GPT в `871 366 656` байт.
* **Миф «Оставлю ext4, как на Android 9»:** современные `fstab` в Android `15–17` требуют `F2FS` + `fscrypt v2`; на `ext4` телефон уходит в ребут обратно в рекавери.
* **Попытка сдвинуть разделы через Resize в TWRP / `parted`:** грозит поломкой таблицы `eMMC`; правьте только архив ROM.

---

⬅️ **Назад:** [Бэкап и восстановление](BACKUP_AND_RESTORE.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Таблица совместимости](DEVICE_COMPATIBILITY.md)
