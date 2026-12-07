# Kernels & Verified Benchmark Comparison (`tulip` / SDM636)

**Русский:** [Файлы, сравнение и как прошить](#-ядра-и-таблица-сравнения-сток-vs-245-ггц-vs-22-ггц-ru) • **English:** [Files, Comparison Table & Flashing](#-kernels--comparison-table-stock-vs-245-ghz-vs-22-ghz-en)

---

## 📦 Files in `kernels/`

| File | Type & Purpose | Built-in Config / Notes |
|---|---|---|
| [`boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img`](boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img) ✅ | Ready **`boot.img`** (`18,632,704` B) extracted from **VoltageOS 6.0 `v7`** (`SanKernel 1.2.1 Perf-noroot`, Dec 1 2026) | `overclock.cpu=1` (**`2.208 / 1.843 GHz`**), `overclock.gpu=1` (`630 MHz`), `zram.resize=2` (`2.00 GB`), no root/debug log overhead (`+6 MB` RAM). *Intended for VoltageOS 6.0 / compatible Android 17 dynamic ramdisks.* |
| [`SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`](SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip) | Universal **AnyKernel3 + AROMA** installer (`24,228,112` B, `SanKernel 1.2.1 Perf-log`, Dec 2 2026, `BakaSU + SUSFS`) | Preserves target ROM's own `ramdisk`. Lets you pick `Stock`, `2.2 GHz` (`overclock.cpu=1`), or `2.45 GHz` (`overclock.cpu=2`) + GPU OC + ZRAM + root in recovery. |
| [`KERNEL_IMPROVEMENTS_FOR_DEV.md`](KERNEL_IMPROVEMENTS_FOR_DEV.md) | **Next Kernel Build Engineering Spec (`v8`)** | Actionable checklist for the kernel developer: non-log + root, `memlat` > `1804 MHz`, `mq-deadline` eMMC, `lz4` ZRAM, `LMh DCVS`, `KGSL`/`TEO`/`WALT` latency patches. |

- **Credits:** `INFIYOP` / `@user_why_red` (`San-Kernel`), `Panda Kernel`, `amarullz` (AROMA), `osm0sis` (AnyKernel3).

---

## 🇷🇺 Ядра и таблица сравнения: Сток vs `2.45 ГГц` vs `2.2 ГГц` (RU)

Все цифры ниже сняты напрямую на физическом **Redmi Note 6 Pro (`tulip`)** под **VoltageOS 6.0 (Android 17)** без синтетических приукрашиваний:

| Параметр / Тест | **Сток (`SouthWest-NG 0.23.0`)** *(в v6)* | **`2.45 ГГц` (`SanKernel Perf-log` AROMA)** *(на базе v6)* | **`2.2 ГГц` (`SanKernel Perf-noroot` v7)** ✅ *(лучший баланс)* |
|---|---|---|---|
| **Max CPU Big / Little** | `1804.8` / `1612.8 MHz` (`4` / `6` OPPs) | **`2457.6`** / `1843.2 MHz` (`overclock.cpu=2`) | **`2208.0`** / `1843.2 MHz` (`overclock.cpu=1`) |
| **Max GPU (Adreno 509)** | `430 MHz` | `430 MHz` *(зажимался старым PowerHAL v6)* | **`630 MHz`** *(раскрыт в PowerHAL v7)* |
| **Свободная RAM (`MemTotal`)** | `3,748,060 kB` | `3,751,416 kB` (`-log` буферы) | **`3,757,524 kB`** (`+9.5 MB` к стоку / `+6 MB` к log) |
| **ZRAM (`SwapTotal`)** | `1,855,592 kB` (`1.77 GB`) | `2,097,148 kB` (`2.00 GB`) | **`2,097,148 kB` (`2.00 GB`)** |
| **Датчик батареи (`Charge counter`)** | ❌ Сломан (`0` / `Max: 0`) | ✅ Работает (`3,486,039` / `3,953,000`) | ✅ Работает (**`3,492,764` / `3,953,000`**) |
| **Тёплая загрузка (Boot #2)** | `+47.82 s` (`adb +35.40 s`) | `+41.36 s` (`adb +29.30 s`) | **`+41.34 s` (`adb +28.81 s`)** |
| **Скролл `Settings` (`anim=0`, `blur_off`)** | `2.20%` джанк / `13 ms` 50th / `19 ms` 95th / `57 ms` 99th | `4.35%` джанк / `9 ms` 50th / `21 ms` 95th / `250 ms` 99th | **`0.00%` джанк / `8 ms` 50th / `13 ms` 95th / `15 ms` 99th** |
| **Шторка `SystemUI` (`anim=0.5`, `blur_off`)** | `30.23%` джанк / `29 ms` 50th / `3` Missed Vsync | `15.91%` джанк / `21 ms` 50th / `0` Missed Vsync | **`14.29%` джанк / `18 ms` 50th / `0` Missed Vsync** |
| **eMMC `256 MB` Seq Write (`fsync`)** | `127 MB/s` | `142 MB/s` (`1.802 s`) | **`145 MB/s` (`1.768 s`)** |
| **Стресс CPU 100% — Температура (`cpu-1-3-usr`)** | `50.4°C` *(короткий тест ~8–15с на `1.8 GHz`)* | **`81.3°C`** (`60 s`, `gpu-usr 79.3°C`, `0` троттлинга) | **`80.6°C`** (`60 s`, `gpu-usr 78.4°C`, `0` троттлинга) |
| **Расход АКБ за 60 с стресса (на USB) и вольтаж** | — | **`-16.6 mAh`** (`4.325 -> 3.998 V`, тяжёлый жор) | **`-9.0 mAh`** (`4.273 -> 4.044 V`, **на `46%` экономичнее**) |
| **Root и отладка** | Нет | ✅ `BakaSU + SUSFS` + `-log` | ❌ Без root (`-noroot`) |

### Вывод: что выбрать
1. **`2.2 ГГц Perf-noroot` (`boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img`) — лучший выбор на каждый день:** быстрее всех по интерфейсу (`0%` джанка при скролле), больше RAM (`noroot`), **почти вдвое меньше жор батареи под нагрузкой** (`-9.0` против `-16.6 mAh`), живой fuel gauge.
2. **`2.45 ГГц` (через `SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`)** — нужен только тем, кому требуется root (`BakaSU + SUSFS`), либо для коротких тестов/игр (и даже в AROMA на повседнев лучше выбирать `2.2 GHz`!).
3. **⚠️ Важно про нагрев:** при любом разгоне `2.2` / `2.45 GHz` убедитесь, что `/vendor/etc/thermal-engine.conf` не пустой `84`-байтный файл — иначе под долгой нагрузкой нет сброса частот и чип доходит до `80–81°C` (см. [`patches/tulip-v7-baseline/thermal-engine-tulip.conf`](../patches/tulip-v7-baseline/thermal-engine-tulip.conf)).

### Как прошить
- **Готовый `boot.img` (`2.2 GHz Perf-noroot` для VoltageOS 6.0 / совместимых A17 образов):**
  ```powershell
  fastboot flash boot kernels\boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img
  ```
  *(или в OrangeFox: Install -> Install Image -> выбрать раздел `Boot`).*
- **Универсальный AROMA ZIP (для любых SDM636 ROM или если нужен root):**
  Прошейте `kernels\SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip` в OrangeFox / TWRP, выберите **Standard OC (`2.2 GHz`)**, **GPU OC**, **ZRAM `2 GB`**, сделайте `Wipe Dalvik / Cache` (**`Cust` не трогать!**).

---

## 🇺🇸 Kernels & Comparison Table: Stock vs `2.45 GHz` vs `2.2 GHz` (EN)

All metrics below were measured directly on a physical **Redmi Note 6 Pro (`tulip`)** running **VoltageOS 6.0 (Android 17)**:

| Metric | **Stock (`SouthWest-NG 0.23.0`)** *(v6)* | **`2.45 GHz` (`SanKernel Perf-log` AROMA)** | **`2.2 GHz` (`SanKernel Perf-noroot` v7)** ✅ |
|---|---|---|---|
| **Max CPU Big / Little** | `1804.8` / `1612.8 MHz` | **`2457.6`** / `1843.2 MHz` (`overclock.cpu=2`) | **`2208.0`** / `1843.2 MHz` (`overclock.cpu=1`) |
| **Max GPU (Adreno 509)** | `430 MHz` | `430 MHz` *(clamped by v6 PowerHAL)* | **`630 MHz`** *(unlocked in v7 PowerHAL)* |
| **`MemTotal` / ZRAM** | `3,748,060 kB` / `1.77 GB` | `3,751,416 kB` / `2.00 GB` | **`3,757,524 kB` / `2.00 GB`** |
| **Fuel Gauge (`Charge counter`)** | ❌ Broken (`0` / `Max: 0`) | ✅ Working (`3,486,039 / 3,953,000`) | ✅ Working (**`3,492,764 / 3,953,000`**) |
| **Warm Boot (`Boot #2`)** | `+47.82 s` (`ADB +35.40 s`) | `+41.36 s` (`ADB +29.30 s`) | **`+41.34 s` (`ADB +28.81 s`)** |
| **`Settings` Scroll (`anim=0`)** | `2.20%` jank / `13 ms` p50 / `57 ms` p99 | `4.35%` jank / `9 ms` p50 / `250 ms` p99 | **`0.00%` jank / `8 ms` p50 / `15 ms` p99** |
| **`SystemUI` Shade (`anim=0.5`)** | `30.23%` jank / `29 ms` p50 | `15.91%` jank / `21 ms` p50 | **`14.29%` jank / `18 ms` p50** (`0` Missed Vsync) |
| **eMMC `256 MB` Seq Write (`fsync`)** | `127 MB/s` | `142 MB/s` (`1.802 s`) | **`145 MB/s` (`1.768 s`)** |
| **CPU Peak Stress Temp** | `50.4°C` *(~10s @ `1.8 GHz`)* | `81.3°C` (`60 s`, `0` throttling) | `80.6°C` (`60 s`, `0` throttling) |
| **60s Stress Battery Delta (USB)** | — | `-16.6 mAh` (`4.325 -> 3.998 V`) | **`-9.0 mAh` (`4.273 -> 4.044 V`, `-46%` drain)** |
| **Root (`BakaSU + SUSFS`)** | No | ✅ Yes | ❌ No (`-noroot`) |

- **Recommendation:** Use **`2.2 GHz Perf-noroot`** ([`boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img`](boot-sankernel-1.2.1-perf-noroot-2.2GHz-voltage-v7.img) for VoltageOS 6.0, or select `overclock.cpu=1` `2.2 GHz` inside the universal AROMA ZIP [`SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`](SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip)) for daily smoothness without excessive `2.45 GHz` battery draw, and ensure `/vendor/etc/thermal-engine.conf` is populated.

---

## 🔍 `SouthWest-NG-0.23.0` (Dec 6, 2026) `IKCONFIG` & Behavior Audit (`A17`)

Extracted directly from the `Infinity X v4.3 (07/12)` `boot.img` (`6,040` kernel `.config` lines) and verified on physical `tulip`:

| Feature / Flag | Verified Value | Practical Impact |
|---|---|---|
| **Compiler & LTO** | `Clang 22.0.2` (`+pgo +bolt +lto +mlgo`), `CONFIG_THINLTO=y`, `CC_OPTIMIZE_FOR_PERFORMANCE=y`, `PREEMPT=y` | Fast codegen, smooth `ShadeOverAperture` (**`14.36%`** jank vs `69.32%` on `SanKernel 1.2.1`). |
| **`uclamp` & `PSI`** | `CONFIG_UCLAMP_TASK=y`, `CONFIG_UCLAMP_TASK_GROUP=y` (`20` buckets), `CONFIG_PSI=y` | Kernel supports `uclamp` + PSI (`lmkd` had **`0`** kills across 7 apps); ROM must tune `init.uclamp.rc` + `surfaceflinger`. |
| **ZRAM & I/O / SPI** | `CONFIG_ZRAM_DEF_COMP="lzo-rle"`, `ZRAM_WRITEBACK=y`, `SPI_QUP=y`, `52` DTBs (`nt36672a`) | Low CPU ZRAM compression; `/dev/spidev7.1` exposed for IR blaster. |
| **UFFD GC (`MMAP_TRYLOCK`)** | `CONFIG_USERFAULTFD=y`, **`MMAP_TRYLOCK` absent** (`artd` logs unsupported) | Keep `ro.dalvik.vm.enable_uffd_gc=false` until `4.19` kernel backports `MMAP_TRYLOCK`. |
| **Root / `DEBUG_FS` / `HZ`** | No built-in KernelSU, `# CONFIG_DEBUG_FS is not set`, `CONFIG_HZ=100`, `policy4` floor `1,113.6 MHz` | `/sys/kernel/debug/wakeup_sources` & `rpm_stats` unavailable; 60s CPU stress max **`58.8 °C` (`0%` throttling)**. |
