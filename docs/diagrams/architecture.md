[🏠 Home](../../README.md) • [🏠 Главная](../../README.ru.md) › **Architecture Diagrams (60fps SVG)**

[![English](https://img.shields.io/badge/Language-English-00F0FF.svg?style=flat-square)](../en/PARTITIONS_EXPLAINED.md)
[![Русский](https://img.shields.io/badge/Язык-Русский-8B5CF6.svg?style=flat-square)](../ru/PARTITIONS_EXPLAINED.md)

# 🧩 Архитектура разделов и диагностика / Partition Architecture (60fps SVG)

All diagrams in this project follow the **Vektor010 Dark Cyber-Obsidian (`60fps SVG`)** visual standard — natively animated vector diagrams matching GitHub Dark Mode without static text Mermaid blocks.

---

<a id="flow"></a>
## 1. Сквозной алгоритм исправления `Error 1` и `F2FS` / End-to-End Pipeline

<div align="center">
  <img src="../../assets/branding/cyber_60fps_flow_ru.svg" alt="Схема исправления Error 1 и F2FS на Tulip (RU)" width="100%"/>
  <br/>
  <img src="../../assets/branding/cyber_60fps_flow_en.svg" alt="Error 1 and F2FS Diagnostic Flow for Tulip (EN)" width="100%"/>
</div>

---

<a id="partitions"></a>
## 2. Физическая память eMMC и `qti_dynamic_partitions` / Physical eMMC & Retrofit Super

* `cust` (`/dev/block/mmcblk0p63`) на `tulip` равен **`871 366 656` байт (`830.8 MiB`)**, тогда как на `whyred` — **`872 415 232` байт (`832.0 MiB`)**.
* Драйвер `dm-linear` виртуально объединяет `system` и `cust` в пул `qti_dynamic_partitions` (`6 236 930 048` байт в референсной конфигурации Project Infinity-X `v4.3`).

<div align="center">
  <img src="../../assets/branding/cyber_60fps_partitions.svg" alt="Архитектура Retrofit Super и исправление cust на Tulip (RU)" width="100%"/>
  <br/>
  <img src="../../assets/branding/cyber_60fps_partitions_en.svg" alt="Retrofit Dynamic Partitions and Tulip Cust Layout (EN)" width="100%"/>
</div>

---

<a id="troubleshooting"></a>
## 3. Матрица устранения сбоев в Recovery / Recovery Troubleshooting Matrix

<div align="center">
  <img src="../../assets/branding/cyber_60fps_recovery_ru.svg" alt="Матрица диагностики ошибок Recovery на Tulip (RU)" width="100%"/>
  <br/>
  <img src="../../assets/branding/cyber_60fps_recovery_en.svg" alt="Recovery Diagnostic Matrix on Tulip (EN)" width="100%"/>
</div>

---

⬅️ [Partitions Explained (EN)](../en/PARTITIONS_EXPLAINED.md) | 🏠 [Home](../../README.md) | 🇷🇺 [Главная](../../README.ru.md)
