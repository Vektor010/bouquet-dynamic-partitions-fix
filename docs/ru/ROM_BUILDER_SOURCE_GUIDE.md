[🏠 Главная](../../README_RU.md) › [📚 Документация](README.md) › **Руководство для сборщиков ROM (Device Tree)**

# 🏗 Руководство для разработчиков и сборщиков ROM (`tulip`): чистая сборка из исходников

Эта инструкция предназначена для тех, кто **собирает прошивку для Xiaomi Redmi Note 6 Pro (`tulip`) из исходного кода** (VoltageOS, LineageOS, Infinity-X, PixelOS и др.) и хочет, чтобы уже **в первом же релизном ZIP**:
- полностью отсутствовал мусор от `whyred` в `/vendor` и `/product`,
- сразу работали все оптимизации и исправления уровня **VoltageOS v7/v8**,
- разработчику или пользователям не приходилось перепаковывать образы и накатывать патчи вручную после сборки.

> [!TIP]
> Все готовые конфиги для копирования в ваше дерево `device/xiaomi/tulip/` лежат в папке **[`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/README.md)**.

---

## 1. Удаление мусора от `whyred` ещё до начала сборки

Многие объединённые деревья `sdm660` / `bouquet` по инерции тянут десятки мегабайт файлов от Redmi Note 5 Pro (`whyred`).

### А. Библиотеки камеры в `vendor/xiaomi/tulip` (`proprietary-files.txt` / `Android.bp`)
Удалите (или исключите для `TARGET_DEVICE == tulip`) все чужие модули сенсоров и актуаторов:
```text
vendor/lib/libactuator_whyred_*.so
vendor/lib/libmmcamera_whyred_*.so
vendor/lib/libchromatix_whyred_*.so
```
> В чистой сборке `tulip` команда `find /vendor -iname "*whyred*"` должна возвращать **0 файлов**.

### Б. Оверлеи RRO в `/product/overlay/`
Если ваше дерево наследует конфигурацию или prebuilt-пакеты от `voltage_whyred` / `whyred`, исключите автогенерируемые и статические пакеты `*__voltage_whyred__auto_generated_rro_product.apk` (особенно `DeviceDiagnostics`, `IntentResolver`, `ManagedProvisioning`, `Seedvault`, `Launcher3QuickStep`, `framework-res`, `Settings`, `SystemUI`, `SettingsProvider`) и используйте **собственные оверлеи `tulip`**.

### В. Что НЕ нужно удалять вслепую
- Не удаляйте `/vendor/etc/init/bouquet/tulip.rc`, если он напрямую импортируется из `init.qcom.rc`.
- Не удаляйте пары `keymaster`/`gatekeeper` (`.bouquet` / `-qti`), пока не проверите в `.rc`-файлах, какой сервис реально прописан в VINTF и запускается при старте.

---

## 2. Интеграция готовых конфигов `tulip` в дерево устройства (`device/xiaomi/tulip`)

Скопируйте файлы из [`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/README.md) в дерево устройства и подключите их в `device.mk` (`tulip.mk`):

```makefile
# 1. PowerHAL для SDM636 (без падающего core_ctl, с GPU 160–630 MHz)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/powerhint_636.json:$(TARGET_COPY_OUT_VENDOR)/etc/powerhint_636.json

# 2. Реальный термоконфиг tulip (НЕ оставляйте пустую 84-байтную заглушку!)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/thermal-engine-tulip.conf:$(TARGET_COPY_OUT_VENDOR)/etc/thermal-engine.conf

# 3. Оптимизированный init.qcom.power.rc (schedutil 0/20000 + eMMC mq-deadline/64/512)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/etc/init.qcom.power.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.qcom.power.rc
```

> [!IMPORTANT]
> В `init.qcom.power.rc` обязательно возьмите блок из [`init.qcom.power.tulip.snippet.rc`](../../patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc):
> - `schedutil`: `up_rate_limit_us 0` и `down_rate_limit_us 20000` на `cpu0` и `cpu4`,
> - eMMC (`mmcblk0`): `scheduler mq-deadline` (или `kyber`), `nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0` — уберите устаревшие `bfq`/`cfq` и `nr_requests 256`.

---

## 3. Свойства `vendor.prop`, `system.prop` и оверлей настроек (`0.5x`)

Добавьте свойства из [`tulip_tree_properties.prop`](../../patches/tulip-v7-baseline/tulip_tree_properties.prop):

### В `vendor.prop`:
```prop
# Старт PowerHAL с нужным конфигом до on late-fs
vendor.powerhal.config=powerhint_636.json

# Точная идентификация SoC и устройства
ro.soc.model=SDM636
ro.product.vendor.device=tulip
```

### В `system.prop` / `product.prop`:
```prop
# Выключаем тяжёлый блюр на Adreno 509 прямо с завода
ro.surface_flinger.supports_background_blur=0
ro.surface_flinger.blur_disabled_by_default=true
ro.custom.blur.enable=false
persist.sysui.disableBlur=true

# Включаем USAP pool и ART speed-profile
dalvik.vm.usap_pool_enabled=true
dalvik.vm.usap_refill_threshold=1
dalvik.vm.usap_pool_size_max=3
dalvik.vm.usap_pool_size_min=1
dalvik.vm.usap_pool_refill_delay_ms=3000
dalvik.vm.enable_pr_dexopt=true
```

### В `TulipSettingsProviderOverlay` (`res/values/defaults.xml`):
Укажите **все три** шкалы анимаций по `50%` (`0.5x`), чтобы переходы и шторка работали быстро сразу после SetupWizard:
```xml
<resources>
    <fraction name="def_window_animation_scale">50%</fraction>
    <fraction name="def_window_transition_scale">50%</fraction>
    <fraction name="def_animator_duration_scale">50%</fraction>
</resources>
```

---

## 4. `BoardConfig.mk`: разметка `tulip_cust`, ядро, `dexpreopt` и `Thermal HAL`

1. **Правильный размер `cust` для динамических разделов (`tulip_cust`, без `ERROR: 1`):**
   - Размер физического блока `cust` на `tulip` — строго **`871366656` байт** (`831 MiB` - служебные сектора, НЕ `872415232` от `whyred`!). При генерации `super_dummy.img` / `BoardConfig.mk` задавайте геометрию именно под `tulip`.
2. **Прекомпиляция системных приложений и камеры (`WITH_DEXPREOPT`):**
   ```makefile
   WITH_DEXPREOPT := true
   DONT_DEXPREOPT_PREBUILTS := false
   ```
   Обязательно проверьте после сборки, что **`Aperture` (`org.lineageos.aperture`)**, `SystemUI`, `Settings`, `Launcher3QuickStep`, `ANGLE` и `FaceUnlock` получили `speed` / `speed-profile` (а не `run-from-apk`).
3. **Чистая строка запуска ядра (`BOARD_KERNEL_CMDLINE`):**
   - Для ядра **`SanKernel 1.2.1 Perf-noroot`** рекомендуется суточный профиль:
     ```text
     overclock.cpu=1 overclock.gpu=1 zram.resize=2
     ```
   - Убедитесь, что `androidboot.super_partition=system` указан **один раз** (без дубликата) и удалите мёртвый флаг `lpm_levels.sleep_disabled=1`.
4. **`android.hardware.thermal` HAL + VINTF:**
   - Включите в сборку сервис `android.hardware.thermal` (AIDL или HIDL 2.0 + VINTF XML + JSON-конфиг термал-зон под `tulip`). Без него `PowerHAL` пишет `Thermal HAL service not declared`, а при нагрузке `2.2 GHz` процессор доходит до `80.6°C` без троттлинга.
5. **Оверрайд безопасности и прав:**
   - Проверьте, что `ro.build.version.security_patch` во всех `build.prop` совпадает с `BOOT_SECURITY_PATCH` ядра (`keymaster -38` check).
   - Права всех 5 `build.prop` в образе должны быть **`0644`**.

---

## 5. Быстрый финальный контроль собранного ZIP перед релизом

После тестовой чистой прошивки проверьте через `adb shell`:
1. `find /vendor /product -iname "*whyred*"` ➔ **пусто (`0` файлов)**.
2. `ls -l /system/build.prop /product/etc/build.prop /system_ext/etc/build.prop /vendor/build.prop /odm/etc/build.prop` ➔ все **`-rw-r--r--` (`0644`)**.
3. `dumpsys package org.lineageos.aperture | grep status=` ➔ **не** `run-from-apk`.
4. `lshal | grep thermal` / `dumpsys android.hardware.thermal.IThermal/default` ➔ **`Thermal HAL` активен**.
5. `logcat -d | grep -E "idmap2d|libperfmgr|ThermalEngine"` ➔ `0` ошибок JSON/node/`whyred` overlay.
6. `dumpsys gfxinfo com.android.settings` ➔ прокрутка `0%` jank, и дополнительно снимите Perfetto-трейс переходов в подменю Настроек, чтобы убедиться в отсутствии долгих GPU/UI-фризовых стадий.
