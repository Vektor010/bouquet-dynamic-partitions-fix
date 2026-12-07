# Оглавление документации (Русский) — `tulip-dynamic-partitions-fix`

[English Documentation](../en/README.md) | [Главный README](../../README_RU.md)

Полный набор инструкций для новичков и разработчиков по исправлению **`Error 1: Block device cust size is too small`** и **F2FS-бутлупа в рекавери** на **Xiaomi Redmi Note 6 Pro (`tulip`)**.

---

## Рекомендуемый порядок действий для новичка

| Шаг | Руководство | Что вы сделаете |
| :--- | :--- | :--- |
| **1** | **[Руководство для новичка](GETTING_STARTED.md)** | Разберётесь в терминах ADB, Fastboot, GPT, Retrofit Dynamic Partitions, F2FS и общем плане прошивки |
| **2** | **[Бэкап и восстановление](BACKUP_AND_RESTORE.md)** | Сделаете бэкап `EFS`, `Persist`, `Modem`, `Boot` на MicroSD/OTG + изучите безопасный откат на MIUI |
| **3** | **[Автоматический патчер](AUTOMATIC_PATCH_GUIDE.md)** | Исправите `Error 1` в архиве Android 15/16/17 через встроенный PowerShell (`.NET`) или Python |
| **4** | **[Установка Recovery и F2FS](RECOVERY_INSTALLATION.md)** | Поставите OrangeFox `R11.1` / TWRP, прошьёте ZIP, переведёте `Data`/`Cache` в **F2FS** и сделаете `Format Data` |

---

## Справочники, совместимость и диагностика проблем

| Документ | Назначение |
| :--- | :--- |
| **[Таблица совместимости](DEVICE_COMPATIBILITY.md)** | Аппаратно проверенные ROM (`VoltageOS 6.0`, `Infinity X v4.2/v4.3`) и совместимые SDM636 сборки |
| **[Ошибки и решения](ERRORS_AND_SOLUTIONS.md)** | Разбор ошибок 1–6 (размер `cust`, SHA-256, F2FS-бутлуп, зависание R12, права `.bat` драйверов) |
| **[Устройство разделов и GPT](PARTITIONS_EXPLAINED.md)** | Почему `tulip` (`871 366 656` Б) против `whyred` (`872 415 232` Б) даёт `Error 1` и почему Wipe `Cust` не помогает |
| **[Ручной бинарный патч](MANUAL_PATCH_GUIDE.md)** | Правка байт `00 00 00 34 00 00 00 00` -> `00 00 F0 33 00 00 00 00` в HxD + пересчёт `0PLA` SHA-256 |
| **[Справочник Fastboot](FASTBOOT_CHEAT_SHEET.md)** | Команды Fastboot, проверка `ARB 4`, режим EDL и решение проблем USB 3.0 на AMD Ryzen |
| **[Частые вопросы (FAQ)](FAQ.md)** | Ответы про потерю данных, обновления ROM, шифрование `/data` в R11.1, Magisk/KernelSU |
| **[Полный гайд по Android 17 для `tulip`](FULL_TULIP_A17_GUIDE.md)** | Подробная пошаговая инструкция по развёртыванию Android 17 + `optimize_android17.ps1` |

---

## Отчёты для разработчиков, патчи и ядра

| Документ | Содержание |
| :--- | :--- |
| **[Отчёт VoltageOS v11 против Infinity X v4.3](../reference/a17-voltage-v11-vs-infinity-43/DEVELOPER_REPORT.md)** | Сравнение живой телеметрии, `IKCONFIG`, частот CPU/GPU, ZRAM и системных логов |
| **[Патчи `tulip-a17-v11-fixes`](../../patches/tulip-a17-v11-fixes/README.md)** | Исправления ИК-порта (`ConsumerIR`) и профилей `init.uclamp.tulip.rc` |
| **[Ядра (`SanKernel 1.2.1` vs `SouthWest-NG-0.23.0`)](../../kernels/README.md)** | Сравнение ядер `4.19`, частотных сеток и параметров `IKCONFIG` |
| **[Рекомендации разработчикам ядер](../../kernels/KERNEL_IMPROVEMENTS_FOR_DEV.md)** | Технические доработки дерева и конфигурации ядра для мейнтейнеров SDM636 |
| **[Патчи для разработчиков ROM (`v9`)](../../patches/tulip-v9-reference/README.md)** | Готовые файлы для дерева (`powerhint_636.json`, `thermal-engine.conf`, props) |
| **[Базовый референс (`v7`)](../../patches/tulip-v7-baseline/README.md)** | Базовые патчи устройства SDM636 |
| **[Отчёт об оптимизации A17](../reference/optimization_report.md)** | Результаты прогона скрипта `optimize_android17.ps1` |
| **[Установка драйверов (`drivers/README.md`)](../../drivers/README.md)** | Установка драйверов Qualcomm / Xiaomi для Windows (`install_drivers.cmd`) |
