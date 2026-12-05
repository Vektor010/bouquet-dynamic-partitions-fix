# Custom Overclocked Kernel for `tulip` (`SanKernel v1.2.1`)

**Русский:** [О ядре и разгоне](#-о-ядре-и-выборе-частот-ru) • **English:** [About Kernel & Overclock Profiles](#-about-the-kernel--overclock-options-en)

---

## 📦 File Included
- [`SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`](SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip) (`24,228,112` bytes, AnyKernel3 + AROMA graphical installer)
  - **Base:** Linux `4.19.325` (`San-Kernel`, `BakaSU + SUSFS`, `Neutron clang`)
  - **Credits:** `INFIYOP` / `@user_why_red` (`San-Kernel`), `Panda Kernel`, `amarullz` (AROMA), `osm0sis` (AnyKernel3)

---

## 🇷🇺 О ядре и выборе частот (RU)

Этот архив работает по принципу **AnyKernel3** — он сохраняет `ramdisk` вашей текущей прошивки и обновляет только ядро (`Image.gz`), `kernel.dtb` и энергетические таблицы (`energy model`), позволяя прямо при прошивке в **OrangeFox / TWRP** выбрать частоту разгона CPU, GPU и размер ZRAM в меню **AROMA**:

| Профиль в AROMA | Little (`cpu0–3`) | Big (`cpu4–7`) | Рекомендация по итогам замеров на `tulip` |
|---|---|---|---|
| **Stock (`No OC`)** | `1612.8 MHz` | `1804.8 MHz` | Максимальная экономия и минимальный нагрев (`~50°C`). |
| **Standard OC (`overclock.cpu=1`)** ✅ | **`1843.2 MHz`** | **`2208.0 MHz`** | **Лучший баланс на каждый день:** стабилен 100%, на **46% меньше** просадка батареи под нагрузкой (`-9.0 mAh` за 60 с), скролл в Настройках `0%` джанка. |
| **Extreme OC (`overclock.cpu=2`)** ⚠️ | `1843.2 MHz` | **`2457.6 MHz`** | Только для тестов/бенчмарков: почти вдвое больший жор под 100% нагрузкой (`-16.6 mAh` / просадка до `3.998 V`) и разогрев до `81.3°C`. |

### Что также даёт это ядро
- **Разгон GPU Adreno 509 (`overclock.gpu=1`)** до `630 MHz` *(требует поддержки в `/vendor/etc/powerhint_636.json`, иначе PowerHAL зажмёт потолок обратно на `430 MHz`)*.
- **Исправленный датчик батареи `tulip` (`4000mAh`):** корректный `Charge counter` и `Maximum capacity` вместо `0` на многих стоковых ядрах.
- **ZRAM `2 GB` (`zram.resize=2`)** и `+3–6 MB` доступной RAM (`3751–3757 MB`).

> [!CAUTION]
> Перед ежедневным использованием CPU OC (`2.2` / `2.45 GHz`) убедитесь, что в вашей прошивке `/vendor/etc/thermal-engine.conf` **не** является пустой заглушкой на `84` байта! Без рабочего `thermal-engine.conf` / `Thermal HAL` под длительной 100% нагрузкой процессор греется до `80.6°C` без троттлинга.

### Как прошить
1. Перезагрузитесь в **OrangeFox R11.1 (Dynamic)** (или `TWRP`).
2. Прошейте `SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip` через **Files** или **`adb sideload`**.
3. В меню **AROMA Installer** выберите: **Standard OC (`2.2 GHz`)**, **GPU OC (`Enable`)**, **ZRAM `2 GB`**.
4. Сделайте `Wipe Dalvik / Cache` (не трогайте `Cust`!) и перезагрузитесь.

---

## 🇺🇸 About the Kernel & Overclock Options (EN)

This **AnyKernel3 + AROMA** package preserves your current ROM's ramdisk while updating `Image.gz`, `kernel.dtb`, and EAS energy-model DTB overlays:

- **Recommended Daily Choice in AROMA:** **`overclock.cpu=1` (`1843.2 / 2208.0 MHz`) + GPU OC (`overclock.gpu=1`) + `2 GB ZRAM` (`zram.resize=2`)**. Verified `-46%` lower 60s full-load power draw (`-9.0 mAh` vs `-16.6 mAh` at `2.457 GHz`) with working `4000mAh` fuel gauge (`Charge counter` active instead of `0`).
- **Extreme Choice (`overclock.cpu=2`, `2457.6 MHz`):** Proven silicon-stable over 60s stress testing (`81.3°C`), intended for short benchmarks only.
- **Important Requirement:** Make sure `/vendor/etc/powerhint_636.json` allows `GPUMaxFreq = 630000000` (so PowerHAL does not clamp GPU OC back down to `430 MHz`) and ensure `/vendor/etc/thermal-engine.conf` is populated (not an empty `84`-byte stub).
