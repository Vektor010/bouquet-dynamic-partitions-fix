<p align="right">
  <b>🇷🇺 Русский</b> &bull; <a href="README.md"><b>🇺🇸 English</b></a>
</p>

# tulip-dynamic-partitions-fix

[![Release](https://img.shields.io/badge/Release-v1.0.0-10B981?style=for-the-badge&logo=github&logoColor=white)](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest)
[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)
[![Device](https://img.shields.io/badge/Device-Redmi%20Note%206%20Pro%20(Tulip)-blue.svg)](#)
[![Android](https://img.shields.io/badge/Android-15%20%7C%2016%20%7C%2017-green.svg)](#)

Открытый набор инструментов и техническая база для решения **Error 1 (`update_dynamic_partitions`)** и **бутлупа в рекавери (F2FS / fscrypt v2)** на **Xiaomi Redmi Note 6 Pro (Tulip / Snapdragon 636)** при установке кастомных прошивок Android 15, 16 и 17.

[📚 Русская документация (11 гайдов)](docs/ru/README.md) • [📖 English Docs](docs/en/README.md)

---

## 🎯 Что исправляет проект

1. **Error 1 (`Block device cust size is too small`):** исправляет `unsparse_super_empty.img` для ROM от `bouquet`, ожидающих 832 МБ `cust` (Whyred) вместо заводских 830.8 МБ у Tulip.
2. **Recovery Bootloop при первом запуске:** настраивает F2FS для ядра Linux 4.19 CIP.
3. **Фризы на 4 ГБ ОЗУ:** обратимые ADB-скрипты (`optimize_android17.ps1` / `restore_android17.ps1`) для 2.5 ГБ ZRAM LZ4 и планировщика eMMC.

> [!CAUTION]
> Перед прошивкой и форматированием в F2FS обязательно сделайте резервную копию личных данных и разделов EFS/Modem.

---

## ⚡ Быстрый старт

1. Скачайте готовый архив [**`Tulip-Dynamic-Partitions-Fix-v1.0.0.zip`**](https://github.com/Vektor010/tulip-dynamic-partitions-fix/releases/latest).
2. Пропатчите ROM-архив: `.\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\path\to\ROM.zip"` (работает даже без установленного Python и 7-Zip).
3. Подробное руководство по прошивке, F2FS (включая AOSP Recovery без меню), пересборке ZIP и ошибкам: [`docs/ru/FULL_TULIP_A17_GUIDE.md`](docs/ru/FULL_TULIP_A17_GUIDE.md) • [`docs/ru/README.md`](docs/ru/README.md).

---

<div align="center">

### 📣 Telegram-канал — **NexCore PC**

[![Telegram](https://img.shields.io/badge/Telegram-NexCore_PC_%7C_@nexcorepc-26A5E4?style=for-the-badge&logo=telegram&logoColor=white)](https://t.me/nexcorepc)

Оптимизация Android и ПК, разборы ошибок и релизы утилит: **[https://t.me/nexcorepc](https://t.me/nexcorepc)**

</div>

---

## 🏷️ Теги для поиска

`redmi-note-6-pro` `tulip` `dynamic-partitions` `update_dynamic_partitions` `error-1` `f2fs-bootloop` `android-17` `fastboot` `nexcorepc` `vektor010`
