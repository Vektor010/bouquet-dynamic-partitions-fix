[🏠 Главная](../../README.ru.md) › **[Оглавление документации](README.md)** › **Установка GSI**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/GSI_INSTALLATION.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](GSI_INSTALLATION.md)

# 🚀 Инструкция для новичков: как установить GSI на Redmi Note 6 Pro (`tulip`)

| Параметр | Паспорт совместимости |
| :--- | :--- |
| **Целевое устройство** | Xiaomi Redmi Note 6 Pro (`tulip` / `twolip`, `SDM636`, `ARB 4`) |
| **Рекомендуемое Recovery** | [**OrangeFox `R12.0` (`F2FS-FBEv2`, `R12.0-A17`)**](https://github.com/Vektor010/OrangeFox-tulip-R12/releases/tag/R12.0-A17) |
| **Группа динамических разделов** | `qti_dynamic_partitions` (`system` + `vendor` + `cust`) |
| **Нужный тип GSI** | **ARM64 `A/B` (`SAR` / System-as-Root)** — например `arm64_bvN` или `arm64_bgN` |
| **Статус проверки** | Цель `/system_image` и вход в `fastbootd` проверены на телефоне; живая `fastboot flash system` на GSI не тестировалась |

---

<a id="toc"></a>
## 📑 Содержание

- [1. Что такое GSI простыми словами](#what)
- [2. Как устроен размер `system` на `tulip`](#partitions)
- [3. Какой файл GSI нужно скачать](#download-gsi)
- [4. Какой способ установки выбрать](#choose-method)
- [5. Что понадобится и правила безопасности](#need)
- [6. Способ 1: Простая установка через OrangeFox (без ПК)](#method-1)
- [7. Способ 2: Установка большого GSI через `fastbootd` (с ПК)](#method-2)
- [8. Ожидаемый результат и проверка](#verify)
- [9. Безопасный откат и частые ошибки](#errors)

---

<a id="what"></a>
## 🎯 1. Что такое GSI простыми словами

**GSI (Generic System Image)** — это «универсальный» образ чистой системы Android (один файл `.img`), который запускается поверх уже установленных на телефоне **vendor** и **ядра**.

- Обычная **прошивка (`.zip`)** перезаписывает всё: `system`, `vendor`, `product` и `boot`.
- **GSI (`.img`)** заменяет **только `system`**, а драйверы оборудования, `vendor` и ядро берутся от динамической прошивки, которая уже стоит на вашем смартфоне.

> [!NOTE]
> Перед установкой GSI на телефоне **уже должна быть установлена динамическая прошивка** (например, `InfinityX` или `VoltageOS` для `tulip`, подготовленная через [`bouquet-dynamic-partitions-fix`](AUTOMATIC_PATCH_GUIDE.md)). Ставить динамический GSI поверх старой стоковой MIUI без `qti_dynamic_partitions` нельзя.

---

<a id="partitions"></a>
## 🧩 2. Как устроен размер `system` на `tulip`

На Redmi Note 6 Pro нет заводского раздела `super`. Динамические сборки объединяют физические `system`, `vendor` и `cust` (`871 366 656` Б на `tulip`) в общий виртуальный пул **`qti_dynamic_partitions`**.

<div align="center">
  <img src="../../assets/branding/cyber_60fps_partitions.svg" alt="Схема динамических разделов Retrofit на Redmi Note 6 Pro (tulip)" width="100%"/>
</div>

- Логический размер `system` **не является постоянным** — его задаёт установленная сейчас прошивка.
- Например, на замеренном `64 ГБ` устройстве с `InfinityX 3.12` под `system` было выделено **`~1.33 GiB`**, а **`~2.28 GiB`** оставалось свободным резервом в общем пуле.
- Если распакованный `.img` помещается в текущий `system`, прошивку можно сделать прямо с телефона (**Способ 1**). Если образ крупный (`1.5 – 3.5+ ГБ`), используйте **`fastbootd`** через компьютер — он сам расширит `system` за счёт свободного пула (**Способ 2**).

---

<a id="download-gsi"></a>
## 📦 3. Какой файл GSI нужно скачать

Хотя сам `tulip` относится к устройствам без второго слота (`A-only`), современные динамические / System-as-Root базы требуют сборки **`A/B` (`SAR`)**:

1. **Архитектура:** всегда выбирайте **`arm64`** (`64-bit`).
2. **Тип разметки:** всегда **`b`** / **`A/B`** / **`SAR`** (не старые `a` / `A-only`).
3. **Буквы в названии (стандарт Treble):**
   - `arm64_bgN` / `bgS` / `bgZ` — уже с сервисами Google (`GApps`)
   - `arm64_bvN` / `bvS` / `bvZ` — чистая система без Google (`Vanilla`)
4. **Обязательно распакуйте архив:** GSI обычно скачивается в формате `.img.xz` или `.zip`. Распакуйте файл на ПК или телефоне (через 7-Zip / ZArchiver), чтобы получился чистый **`.img`**.

---

<a id="choose-method"></a>
## 🧭 4. Какой способ установки выбрать

| Способ | Нужен ли ПК? | Когда выбирать | Реальный статус проверки |
| :--- | :---: | :--- | :--- |
| **Способ 1: OrangeFox `Install Image`** | **Нет** | Распакованный `.img` влезает в текущий `system` (например, `<= 1.33 GiB` на тестовой разметке) | 🟢 **Путь проверен:** `/system_image` в OrangeFox `R12.0` безопасно пишет в `/dev/block/mapper/system` |
| **Способ 2: Встроенный `fastbootd`** | **Да** | Крупные GSI (`1.5 – 3.5+ ГБ`, например с GApps), которым нужно расширить `system` | 🟡 **Частично проверен:** вход в `fastbootd` и драйвер `PID_4EE0` проверены на телефоне; живая `fastboot flash system` на GSI ещё не прогонялась |

---

<a id="need"></a>
## 📋 5. Что понадобится и правила безопасности

### Что подготовить заранее
- Разблокированный Xiaomi Redmi Note 6 Pro (`tulip`) с зарядом `60%+`.
- **Уже установленная динамическая прошивка** Android 15/16/17 для `tulip` (с рабочим `vendor` и ядром).
- Установленный [**OrangeFox `R12.0` (`R12.0-A17`)**](https://github.com/Vektor010/OrangeFox-tulip-R12/releases/tag/R12.0-A17) (безопасный таргет `/system_image` и встроенный `fastbootd`).
- *(Для Способа 2)* ПК с кабелем USB `2.0`, [Platform Tools (`fastboot`)](https://developer.android.com/tools/releases/platform-tools) и [драйверы Windows (`drivers/install_drivers.cmd`)](../../drivers/README.md).
- Распакованный файл GSI (`gsi.img`).

> [!CAUTION]
> **ОБЯЗАТЕЛЬНЫЕ ПРАВИЛА БЕЗОПАСНОСТИ:**
> 1. **Сначала сделайте бэкап:** перенесите фото на компьютер и сохраните **`EFS`**, **`Persist`**, **`Modem`** и **`Boot`** в OrangeFox на MicroSD или USB-OTG ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).
> 2. **`Format Data` удаляет всё:** переход на GSI требует `Format Data` (`yes`), что полностью стирает приложения, настройки и внутреннюю память (`/sdcard`).
> 3. **НИКОГДА не очищайте `Cust` (`/dev/block/mmcblk0p63`), `Persist` и `Modem` (`EFS`)!** В `Cust` лежат части активных динамических разделов.
> 4. **Для `Install Image` используйте OrangeFox `R12.0`:** старые сборки Recovery, где `/system_image` привязан к физическому `/dev/block/bootdevice/by-name/system`, затирают метаданные `super`!

---

<a id="method-1"></a>
## 📱 6. Способ 1: Простая установка через OrangeFox (без ПК)

Подходит, если ваш распакованный `.img` по размеру не больше текущего раздела `system`.

1. Скопируйте распакованный **`gsi.img`** на **MicroSD-карту** (или во внутреннюю память до очистки).
2. Выключите телефон и зажмите **Громкость Вверх + Питание** до запуска **OrangeFox `R12.0`**.
3. Откройте **Файлы** ➔ нажмите **`Установить образ` (`Install Image`)** справа внизу.
4. Выберите файл **`gsi.img`**.
5. В списке разделов отметьте **`System Image`** *(внимательно проверьте, что выбран именно `System Image`, а не `Boot` или `Recovery`)*.
6. Проведите слайдер **Свайп для прошивки** и дождитесь `Process ended with no errors`.
7. Вернитесь в меню ➔ **Очистка (`Wipe`) ➔ Форматировать Data (`Format Data`)** ➔ введите **`yes`** ➔ подтвердите. *(⚠️ Безвозвратно удаляет личные файлы во внутренней памяти.)*
8. Нажмите **Перезагрузка (`Reboot`) ➔ Система (`System`)**.

### Что делать при ошибке `Size of image is larger than target device`?
Это означает, что файл GSI больше вашего текущего `system`. Ничего не сломалось — просто перейдите к **Способу 2 (`fastbootd`)** ниже, чтобы `fastbootd` автоматически расширил раздел под нужный размер.

---

<a id="method-2"></a>
## 💻 7. Способ 2: Установка крупного GSI через `fastbootd` (с ПК)

> [!NOTE]
> Запуск `fastbootd` из меню OrangeFox (`VID_18D1&PID_4EE0`, `is-userspace: yes`) и установка драйвера Windows проверены на реальном `tulip`. Команда `fastboot flash system` соответствует стандарту AOSP `fastbootd`, но вживую на GSI в рамках этого проекта ещё не запускалась.

### Шаг А — Вход в `fastbootd` на телефоне
1. Загрузитесь в **OrangeFox `R12.0`** (**Громкость Вверх + Питание**).
2. Нажмите **Меню ➔ Перезагрузка (`Reboot`) ➔ Fastboot**.
   *(⚠️ Не используйте `adb reboot fastboot` — загрузчик `tulip` не запускает `fastbootd` этой командой!)*
3. Подключите телефон к **чёрному порту USB 2.0** на компьютере.

### Шаг Б — Проверка связи и драйвера Windows (если `< waiting for any device >`)
Откройте PowerShell или командную строку в папке с `fastboot.exe` и выполните:

```powershell
fastboot devices
fastboot getvar is-userspace
```

- **Ожидаемый ответ:** отображается ID устройства, а `is-userspace` выводит **`yes`**.
- **Если Windows пишет `< waiting for any device >`:** старый драйвер Xiaomi 2016 года не знает USB ID режима `fastbootd` (`VID_18D1&PID_4EE0`, Код 28).
  1. Убедитесь, что ранее запускали [`drivers/install_drivers.cmd`](../../drivers/README.md) от имени администратора.
  2. Откройте **Диспетчер устройств Windows** ➔ найдите **`Redmi Note 6 Pro`** с жёлтым значком ➔ **Обновить драйвер** ➔ **Найти драйверы на этом компьютере** ➔ **Выбрать драйвер из списка доступных драйверов** ➔ **Устройство Android (`Android Device`)** ➔ выберите **`Android Bootloader Interface`** и подтвердите установку.
  3. Снова выполните `fastboot getvar is-userspace` — теперь появится `yes`.

### Шаг В — Прошивка образа GSI
Положите распакованный `gsi.img` в папку к `fastboot.exe` (или укажите полный путь) и выполните:

```powershell
fastboot flash system gsi.img
```

Дождитесь завершения обоих этапов (изменение размера и запись) со статусом `OKAY`.

> [!WARNING]
> **НЕ выполняйте вслепую команду `fastboot delete-logical-partition product`!**
> В некоторых общих инструкциях советуют удалять `product`. На проверенных динамических прошивках `tulip` (`InfinityX`) раздел `/dev/block/mapper/product` (`~598 MiB`) хранит рабочие `app`, `priv-app`, `framework` и `overlay`, а свободных `~2.28 GiB` в пуле и так хватает на расширение `system` до `~3.61 GiB`. Удаление `product` также сломает возврат на обычные прошивки, пока заново не прошьёте полный ROM `.zip`.

### Шаг Г — Возврат в OrangeFox и `Format Data`
1. **Прямо на экране телефона в режиме `fastbootd`** нажмите **`Reboot to Recovery`**.
   *(⚠️ Не используйте `fastboot reboot recovery` из обычного загрузчика — на `tulip` телефон загрузится в Android вместо рекавери!)*
2. Внутри **OrangeFox** перейдите в **Очистка (`Wipe`) ➔ Форматировать Data (`Format Data`)** ➔ введите **`yes`** ➔ подтвердите.
3. Нажмите **Перезагрузка ➔ Система (`Reboot System`)** и подождите `3–7` минут первого запуска.

<details>
<summary>🧪 Дополнительно / Экспериментально (без ПК): проверка места через <code>lptools</code></summary>

В OrangeFox `R12.0` встроен бинарник `/system/bin/lptools` (`Usage: lptools resize <partition name> <newsize>`), однако ручное изменение размера с последующей прошивкой GSI без ПК у нас **не проверялось**:

```bash
lptools free
```

*(Выполняйте ресайз только при достаточном остатке в `lptools free`, затем обязательно перезагрузите Recovery перед прошивкой `System Image`.)*

</details>

---

<a id="verify"></a>
## ✅ 8. Ожидаемый результат и проверка

- Первый запуск занимает **`3–7` минут** и открывает мастер первоначальной настройки Android.
- Связь, Wi-Fi, Bluetooth, звук и экран подхватываются от установленного `vendor`.
- Проверить, что `/data` остался в **F2FS** (при включённой отладке по USB):

```powershell
adb shell df -T /data
```

---

<a id="errors"></a>
## ↩️ 9. Безопасный откат и частые ошибки

### Быстрая таблица решений

| Симптом | Причина | Что сделать |
| :--- | :--- | :--- |
| `Size of image is larger than target device` | Образ GSI больше текущего размера `system` | Прошейте через **Способ 2 (`fastbootd`)** — размер увеличится автоматически |
| `< waiting for any device >` в `fastbootd` | Windows не привязала драйвер для `PID_4EE0` | В Диспетчере устройств для `Redmi Note 6 Pro` (Код 28) выберите **`Android Bootloader Interface`** |
| Телефон перезагружается обратно в OrangeFox | Забыли сделать `Format Data` (`yes`), скачали не тот тип GSI (`A-only` вместо `A/B` `arm64`) или `/data` не в `F2FS` | Проверьте сборку `arm64` `A/B` (`SAR`), переведите `Data`/`Cache` в **F2FS** и сделайте `Format Data` (`yes`) |
| `fastboot reboot recovery` запустил Android | Загрузчик `tulip` игнорирует флаг `recovery` | Зажмите **Громкость Вверх + Питание** или нажмите **`Reboot to Recovery`** на экране `fastbootd` |

### Безопасный откат на обычную прошивку
1. Зажмите **Громкость Вверх + Питание** для входа в **OrangeFox**.
2. Прошейте полный ZIP динамической прошивки для `tulip` (при необходимости пропатченный скриптом [`patch_tulip_dynamic_rom.ps1`](AUTOMATIC_PATCH_GUIDE.md)).
3. При необходимости переключите `Data`/`Cache` в **F2FS**, выполните **Очистка ➔ Форматировать Data (`yes`)** и перезагрузитесь.
4. Для возврата к заводской MIUI используйте MiFlash строго в режиме **`clean all`** ([Бэкап и восстановление](BACKUP_AND_RESTORE.md)).

---

[🏠 Главная](../../README.ru.md) | ⬅️ [Установка Recovery и F2FS](RECOVERY_INSTALLATION.md) | ➡️ [Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md)
