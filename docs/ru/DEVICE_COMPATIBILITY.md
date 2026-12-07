[🏠 Главная](../../README.ru.md) › **[Документация](README.md)** › **Таблица совместимости**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/DEVICE_COMPATIBILITY.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](DEVICE_COMPATIBILITY.md)

# 📱 Совместимость устройств и прошивок (`tulip` vs `whyred`, Android 15–17)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Поддерживаемая модель** | Xiaomi Redmi Note 6 Pro (`tulip`, `twolip`) |
| **Платформа / GPU** | Qualcomm Snapdragon `636` (`SDM636`), Adreno `509`, `3/4/6` ГБ ОЗУ |
| **Схема разделов** | `A-only` (без слотов A/B), `ARB 4`, `cust` = `871 366 656` байт (`830.8 MiB`) |
| **Аппаратно проверены** | **VoltageOS `6.0`** (`v4`, `v7`, `v11`), **Project Infinity-X** (`v4.2`, `v4.3` от 7 дек., Vanilla) |
| **Проверенные ядра** | **`SanKernel 1.2.1`** (`4.19`), **`SouthWest-NG-0.23.0`** (аудит `IKCONFIG`) |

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

Мы честно разделяем **прошивки и ядра, проверенные на физическом `tulip`** с полной телеметрией в репозитории, от **совместимых по паттерну** общих сборок `SDM636` / `bouquet`, а также сравниваем железо `tulip` и `whyred`, чтобы вы не поставили чужой образ.

---

<a id="why"></a>
## 💡 Зачем это нужно простыми словами

У **Redmi Note 6 Pro (`tulip`)** и **Redmi Note 5 Pro (`whyred`)** одинаковый процессор Snapdragon `636`, поэтому авторы часто собирают единый архив **`bouquet`**:

| Характеристика | Redmi Note 6 Pro (`tulip`) | Redmi Note 5 Pro (`whyred`) |
| :--- | :--- | :--- |
| **Кодовое имя** | `tulip`, `twolip` | `whyred` |
| **Платформа / GPU** | Snapdragon `636` / Adreno `509` | Snapdragon `636` / Adreno `509` |
| **Слоты / Защита** | `A-only` • `ARB 4` | `A-only` • `ARB 4` |
| **Физический `cust`** | **`871 366 656` Б** (`0x33F00000`, `830.8 MiB`) | **`872 415 232` Б** (`0x34000000`, `832.0 MiB`) |
| **Разница** | **Меньше на `1 048 576` Б (`1` МиБ)** | Стандарт для большинства сборок `bouquet` |

Если в `unsparse_super_empty.img` / `super_dummy.img` зашито `872 415 232` Б от `whyred`, прошивка на `tulip` обрывается с `Error 1`. Даже если сборка сразу влезает в `6 236 930 048` Б (`Infinity-X v4.3`), перевод `/data` и `/cache` в **`F2FS`** для `fscrypt v2` всё равно обязателен.

### Матрица совместимости (`Tested` vs `Partially Tested` vs `Untested`)

| Цель / Сборка | Android | Ядро теста | Уровень проверки | Нужен патч? | Нужен F2FS? |
| :--- | :---: | :--- | :--- | :---: | :---: |
| **VoltageOS `6.0` (`v4`, `v7`, `v11`) на `tulip`** | `17` | `4.19` (`SanKernel 1.2.1` и `SouthWest-NG`) | ✅ **Tested (проверено на устройстве)** (`4/64` ГБ, UI, термотест, аудит ИК-порта) | Проверить, если `bouquet` | **Да** |
| **Project Infinity-X `v4.2` на `tulip`** | `17` | `4.19` (`SouthWest-NG`) | ✅ **Tested (проверено на устройстве)** (полный аудит разметки, `F2FS`, UI и ZRAM) | Да (если `872415232`) | **Да** |
| **Project Infinity-X `v4.3` (7 дек., Vanilla) на `tulip`** | `17` | `4.19.325` (`SouthWest-NG 0.23.0`) | ✅ **Tested (проверено на устройстве)** (плавность `1.0x`/`0.5x`, 7 программ в ОЗУ, термо `60s`, камеры) | Нет (`6 236 930 048` Б влезает) | **Да** |
| **Другие ROM `bouquet`/`whyred` для `tulip`** (`EvolutionX`, `LineageOS`, `crDroid`) | `15–17` | `4.19` | 🟡 **Partially Tested (совместимы по паттерну)** *(на физическом `tulip` здесь не гонялись)* | Если вылетает `Error 1` | **Да** (`fscrypt v2`) |
| **Redmi Note 5 Pro (`whyred`)** | `15–17` | `4.19` | ⚪ **Untested на физическом `whyred`** *(НЕ запускайте `tulip`-патчер `Error 1` и `tulip-post-rom-fix-patch.zip` на `whyred`)* | **Нет** (`832.0 MiB` с завода) | **По требованиям ROM** |
| **Старые не-динамические ROM** (`MIUI` / AOSP `9–13`) | `9–13` | `4.4` | 🟡 **Старая не-динамическая схема** | Нет | Работает на `ext4` |

> [!IMPORTANT]
> **НЕ ПУТАЙТЕ ИНСТРУМЕНТЫ `tulip` И ПОДДЕРЖКУ `whyred`:**
> * **`patch_tulip_dynamic_rom.*`:** нужен только для **`tulip`**, на `whyred` ошибки `Error 1` не бывает.
> * **`tulip-post-rom-fix-patch.zip` и `clean_whyred_bloat.sh`:** удаляют оверлеи и библиотеки камер `whyred` ради порта на `tulip` — **никогда не применяйте их на `whyred`**.
> * **`tulip_diag.ps1`:** в Fastboot по умолчанию отклоняет устройства, отличные от `tulip` (`ExpectedProduct = "tulip"`).

> [!CAUTION]
> **НИКОГДА НЕ ПРОШИВАЙТЕ ЧУЖИЕ МОДЕЛИ НА `tulip`:**
> Не устанавливайте образы от **Redmi Note 7 (`lavender`)**, **Redmi Note 7 Pro (`violet`)**, **Redmi Note 5A (`ugglite`/`ugg`)** или устройств MediaTek.

---

<a id="need"></a>
## 📋 Что понадобится

* Подтверждённое устройство `tulip` или `twolip`.
* Архив ROM от доверенного мейнтейнера `tulip` или `bouquet` (`SDM636`).
* ПК с `adb`/`fastboot` или наш скрипт патча `.ps1` / `.py`.

---

<a id="steps"></a>
## 🛠 Пошаговая настройка

1. Перед скачиванием и прошивкой проверьте кодовое имя своего телефона через Fastboot или ADB.
2. Проверьте архив `.zip` с ключом `-WhatIf` (без изменения файлов).
3. Если внутри обнаружен размер `whyred` (`872415232`), обработайте архив через `patch_tulip_dynamic_rom.ps1` ([Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md)).
4. Прошейте в **OrangeFox `R11.1`**, переведите `Data` и `Cache` ➔ **F2FS** и выполните `Format Data` (`yes`).

---

<a id="commands"></a>
## 💻 Команды с объяснением

*Проверка кодового имени устройства в режиме Fastboot (`tulip` или `twolip`):*

```powershell
fastboot getvar product
```

*Проверка кодового имени модели в запущенной системе или Recovery:*

```powershell
adb shell getprop ro.product.device
```

*Безопасная проверка архива ROM на необходимость патча `cust` (ничего не записывает на диск):*

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROMs\YourROM.zip" -WhatIf
```

---

<a id="result"></a>
## 📸 Ожидаемый результат

* Команда `getvar product` выводит `tulip` или `twolip`.
* Предварительный тест сразу подсказывает, требуется ли пересборка в `*-tulip-fixed.zip` до начала очистки памяти.

---

<a id="verify"></a>
## ✅ Как проверить

Подробные замеры и логи по проверенным сборкам Android `17` и ядрам находятся в **[Сравнительном отчёте VoltageOS v11 vs Infinity X v4.3](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** и в **[Сравнении ядер](../../kernels/README.md)**.

---

<a id="rollback"></a>
## ↩️ Как безопасно откатить

Если сторонняя сборка не запустилась, зажмите **Громкость Вверх + Питание** для входа в OrangeFox `R11.1`, восстановите бэкап, поставьте проверенную **VoltageOS `6.0`** / **Project Infinity-X `v4.3`** или откатитесь на стоковую MIUI через **`clean all`** ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

<a id="errors"></a>
## ❓ Частые ошибки

* **Считать, что все сборки `bouquet` устроены одинаково:** от релиза к релизу мейнтейнеры меняют размер разметки (`872 415 232` или `871 366 656` Б) — всегда проверяйте ключом `-WhatIf`.
* **Путать `tulip` (`SDM636`) с `lavender` (`SDM660`) или `violet` (`SDM675`):** разные камеры, модемы и таблицы разделов.

---

⬅️ **Назад:** [Устройство разделов GPT](PARTITIONS_EXPLAINED.md) | [🏠 Главная](../../README.ru.md) | ➡️ **Вперёд:** [Ошибки и решения](ERRORS_AND_SOLUTIONS.md)
