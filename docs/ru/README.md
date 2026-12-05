# 📚 Техническая документация (Русский)

[🇬🇧 English Documentation](../en/README.md) | [🏠 Главная](../../README.md)

Добро пожаловать в полное руководство по установке и настройке динамических прошивок на **Xiaomi Redmi Note 6 Pro (Tulip)**.

---

## 📑 Разделы руководства

| Раздел | Описание | Для кого |
| :--- | :--- | :--- |
| **[🛠 Гайд для новичков: порт уровня v7](PORTING_TO_V7_BEGINNER_GUIDE.md)** | Простая пошаговая инструкция как довести любой порт до уровня VoltageOS v7 (`0%` джанка, чистый vendor, eMMC, термал) + готовые патчи. | Новички и портеры |
| **[🏗 Инструкция для сборщиков ROM (исходники)](ROM_BUILDER_SOURCE_GUIDE.md)** | Как сразу вырезать мусор от `whyred`, прописать `tulip_cust`, `PowerHAL`, `dexpreopt`, `Thermal HAL` и конфиги `tulip` в `device.mk` / `BoardConfig.mk`. | Разработчики ROM |
| **[📁 Готовые патчи и шаблоны v7/v8](../../patches/tulip-v7-baseline/README.md)** | `powerhint_636.json`, `init.qcom.power.rc` (`schedutil` + `mq-deadline`), `thermal-engine-tulip.conf`, `tulip_tree_properties.prop`, `clean_whyred_bloat.sh`. | Портеры и сборщики |
| **[Полный гайд по Tulip A17](FULL_TULIP_A17_GUIDE.md)** | Всё в одном: драйверы, OrangeFox, F2FS без GUI, пересборка ZIP, ошибки. | Все |
| **[Быстрый старт](GETTING_STARTED.md)** | Пошаговый план действий от разблокировки до первого запуска. | Новички |
| **[Справочник команд Fastboot](FASTBOOT_CHEAT_SHEET.md)** | Все команды Fastboot, ARB 4, EDL, решение проблем с USB 3.0 на AMD. | Все |
| **[Совместимость устройств и прошивок](DEVICE_COMPATIBILITY.md)** | Поддерживаемые модели, различия Tulip и Whyred, проверенные ROM. | Все |
| **[Устройство разделов и Retrofit Super](PARTITIONS_EXPLAINED.md)** | Подробное объяснение GPT, физических и логических разделов, `liblp`. | Все |
| **[Каталог ошибок и их решение](ERRORS_AND_SOLUTIONS.md)** | Разбор Error 1, Error 21, bootloop в рекавери, сбоев F2FS и ADB. | Все |
| **[Ручное исправление архива](MANUAL_PATCH_GUIDE.md)** | Пошаговое изменение байтов cust и расчет хешей без скриптов. | Энтузиасты |
| **[Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md)** | Использование PowerShell и Python утилит для подготовки ZIP. | Все |
| **[Порт Whyred -> Tulip и патч исправлений](WHYRED_TO_TULIP_PORTING_AND_PATCH.md)** | Портирование ROM с Redmi Note 5 Pro, разбор гонки PowerHAL, блюра, `Keymaster -38` и recovery-патч. | Портеры и пользователи |
| **[Отчёт по VoltageOS v4 (EN)](../reference/voltageos-v4/DEVELOPER_REPORT.md)** | Полная инженерная диагностика Android 17 (`VoltageOS 6.0 v4`), баги и патчи для разработчиков. | Разработчики |
| **[Установка Recovery и прошивка](RECOVERY_INSTALLATION.md)** | Прошивка OrangeFox и TWRP, форматирование Data и F2FS. | Все |
| **[Резервное копирование и откат](BACKUP_AND_RESTORE.md)** | Создание бэкапов EFS/Modem, восстановление разделов и откат. | Все |
| **[Часто задаваемые вопросы (FAQ)](FAQ.md)** | Ответы на частые вопросы сообщества и развеивание мифов. | Все |

---

## ⚡ Краткая суть проекта

1. **Проблема 1 (Ошибка при установке — Error 1):**  
   Кастомные сборки Android 15–17 часто собираются общими для двух моделей (Whyred и Tulip). В файле разметки прописан размер раздела `cust` от Whyred (832 МБ), а на Tulip он аппаратно равен 830.8 МБ. Рекавери прерывает установку.  
   👉 **Решение:** Коррекция метаданных `unsparse_super_empty.img` под реальный размер Tulip.

2. **Проблема 2 (Перезагрузка в рекавери после прошивки):**  
   Ядро Linux 4.19 на новых версиях Android требует шифрование `fscrypt v2`. Стандартный раздел ext4 часто форматируется без поддержки необходимых флагов, из-за чего служба `vold` падает при первой загрузке.  
   👉 **Решение:** Перевод разделов `/data` и `/cache` в файловую систему **F2FS**.
