[🏠 Главная](../../README_RU.md) › [📚 Русские гайды](README.md) › **Порт Whyred -> Tulip и патч исправлений**

# Руководство по порту `whyred -> tulip` и патчу исправлений (`Redmi Note 6 Pro`)

[🇬🇧 English Version](../en/WHYRED_TO_TULIP_PORTING_AND_PATCH.md) | **🇷🇺 Русский** | [📊 Отчёт по VoltageOS v4 (EN)](../reference/voltageos-v4/DEVELOPER_REPORT.md)

Техническое руководство, разбор подтверждённых причин багов и шаблон recovery-патча для портирования и запуска динамических прошивок (Android 14–17) с **Redmi Note 5 Pro (`whyred`)** на **Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636)**.

> [!NOTE]
> Все замеры, ошибки логов, размеры разделов и проверки скрипта `update-binary` сняты на реальном смартфоне **`tulip`** (`Global`, 4 ГБ / 64 ГБ, ядро `4.19.325`) на прошивке **VoltageOS 6.0 (Android 17 / SDK 37)** в **OrangeFox R11.1**.

---

## 1. Можно ли одним универсальным патчем запускать *любую* прошивку от `whyred` на `tulip`?

**Короткий ответ: нет — если в прошивке нет ядра (`boot.img`), `vendor` и разметки `tulip_cust` под `tulip`.**

Recovery-патч, который шьётся *поверх* прошивки, **способен** автоматически исправить свойства (`build.prop`), гонку запуска `PowerHAL`, лаги из-за блюра, пути eMMC в `init.*.rc`, несовпадение `security_patch` и права доступа `build.prop`. Но он **не может заменить скомпилированное ядро, DTB и аппаратные HAL-библиотеки** внутри произвольного архива от `whyred`.

### Отличия железа и разделов (`whyred` vs `tulip`)

| Подсистема | Redmi Note 5 Pro (`whyred`) | Redmi Note 6 Pro (`tulip`) | Что ломается без адаптации |
|---|---|---|---|
| **Динамический `super` (`cust`)** | `whyred_cust` (`872,415,232` Б) | `tulip_cust` (`871,366,656` Б) | Ошибка `Error 1` на `super_dummy.img` / `unsparse_super_empty.img`. |
| **Экран и чёлка** | `1080x2160` (`18:9`), без чёлки | `1080x2280` (`19:9`), чёлка `88px` (`nt36672a` и др.) | Сбитые отступы, неработающий экран/тач без DTB и оверлеев `tulip`. |
| **GPU (`kgsl-3d0`)** | Часто тянет SDM660 `powerhint.json` (`647/465 MHz`) | Adreno 509 (`430 / 370 / 266 / 160 MHz`) | `EXPENSIVE_RENDERING` шлёт неверные частоты; минимум GPU застревает на `266 MHz`. |
| **Память** | eMMC (`mmcblk0`) | eMMC (`mmcblk0`, `c0c4000.sdhci`) | Общий `init.qcom.power.rc` пишет в `/sys/block/sda` (UFS) — впустую. |
| **Камера и звук PA** | Сенсоры и PA от `whyred` | Сенсоры `tulip` (`s5k2l7`/`s5k3T1` и др.) + `tas2557` | Падение камеры или `~31 МБ` мусора `libchromatix_whyred_*` в `/vendor/lib`. |
| **Нужное Recovery** | Динамическое recovery для `whyred` | **Динамический OrangeFox / TWRP для `tulip`** | Старое recovery не умеет работать с `system`, `product`, `system_ext`, `vendor`, `odm`. |

---

## 2. Главные причины незапуска и лагов (и как их чинить)

### Баг 1: Прошивка не устанавливается (`whyred_cust` вместо `tulip_cust`)
- **Причина:** В архиве лежат `super_dummy.img` и `unsparse_super_empty.img`, собранные под `whyred_cust`.
- **Решение:** Прогнать оригинальный ZIP через [`scripts/patch_tulip_dynamic_rom.ps1`](../../scripts/patch_tulip_dynamic_rom.ps1) или пересобрать `super` под `tulip_cust` (`871366656` байт).

### Баг 2: Бутлуп в `keymaster@3.0` (`Configure failed -38`)
- **Причина:** `ro.build.version.security_patch` в `/system/build.prop` и `/product/etc/build.prop` не совпадает с `OS_PATCH_LEVEL` в заголовке `boot.img` (смещение `44..47`, например `2026-11`).
- **Решение:** Выровнять `ro.build.version.security_patch=YYYY-MM-01` в обоих файлах ровно под дату в `boot.img`.

### Баг 3: Сильные лаги UI — гонка `PowerHAL` (`late-fs` против `on boot`)
- **Замеры (`dumpsys gfxinfo`, анимации `0`):**
  - **SystemUI (шторка):** **`57.1%` пропущенных кадров** (`50th: 40 мс`, `95th: 105 мс` при норме `< 16.6 мс` для 60 Гц).
  - **Настройки (прокрутка):** **`55.1%` устаревших лагов**, `99th percentile: 350 мс`.
- **Доказанная причина:**
  1. `vendor.power-hal-aidl` стартует на стадии **`on late-fs`** (~9.2 с от начала загрузки).
  2. `/vendor/etc/init/hw/init.device.rc` задаёт `vendor.powerhal.config "powerhint_636.json"` только на стадии **`on boot`** (~15 с).
  3. На момент старта `PowerHAL` свойство пустое, поэтому загружается SDM660 `/vendor/etc/powerhint.json`: бусты `UClampTopAppBoost`, `SchedBoost`, `BigCoreCtlMinCpus`, `CPUBWMinFreq` и `GPUMinClockMhz` **не работают**, а минимум GPU зажат на `266 MHz`.
  4. Включённый блюр `KawaseDualFilterV2` (`ro.custom.blur.enable=true`, `persist.sysui.disableBlur=false`) перегружает Adreno 509 (отключение одного лишь блюра снижает задержку 95-го перцентиля в SystemUI на **`41.9%`** — со `105 мс` до `61 мс`).

**Исправление в дереве устройства:**
```makefile
# device/xiaomi/tulip/vendor.prop (PRODUCT_VENDOR_PROPERTIES)
vendor.powerhal.config=powerhint_636.json
```
```prop
# device/xiaomi/tulip/system.prop (PRODUCT_SYSTEM_PROPERTIES)
ro.surface_flinger.supports_background_blur=0
ro.surface_flinger.blur_disabled_by_default=true
ro.custom.blur.enable=false
persist.sysui.disableBlur=true
```

### Баг 4: `init.qcom.power.rc` пишет в несуществующий `/sys/block/sda`
- **Решение:** Заменить `/sys/block/sda/queue/*` на `/sys/block/mmcblk0/queue/*` и `cfq` на `bfq`.

### Баг 5: Права `0600` (`-rw-------`) на `build.prop` после перепаковки
- **Решение:** Всегда ставить `chmod 0644` и сохранять SELinux-метки (`u:object_r:system_file:s0` / `u:object_r:vendor_file:s0`).

---

## 3. Recovery-патч после прошивки (`tulip-post-rom-fix-patch.zip`)

Скачай готовый `tulip-post-rom-fix-patch.zip` из **[Релизов](https://github.com/Vektor010/bouquet-dynamic-partitions-fix/releases/latest)** или собери его сам из исходника [`patch_src/`](../../patch_src/META-INF/com/google/android/update-binary):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_tulip_post_rom_patch.ps1
```

**Что делает скрипт [`patch_src/META-INF/com/google/android/update-binary`](../../patch_src/META-INF/com/google/android/update-binary):**
- Считывает `OS_PATCH_LEVEL` напрямую из заголовка `/dev/block/bootdevice/by-name/boot` (байты `44..47`) и выравнивает `ro.build.version.security_patch` в `/system/build.prop` и `/product/etc/build.prop`.
- Прописывает `vendor.powerhal.config=powerhint_636.json` в `/vendor/build.prop` и добавляет ранний триггер `on init` в `init.device.rc`.
- Меняет `/sys/block/sda` -> `/sys/block/mmcblk0` (`bfq`) в `init.qcom.power.rc`.
- Отключает тяжёлый блюр для Adreno 509 в `/system/build.prop`.
- Исправляет права `0600` -> `0644` на всех `build.prop`.

> [!IMPORTANT]
> **Статус проверки:** Чтение `OS_PATCH_LEVEL` по заголовку `boot.img` (`2026-11`) и формат Unix `LF` проверены на реальном образе; сам архив `tulip-post-rom-fix-patch.zip` помечен как экспериментальный, пока не пройден тест прошивки в recovery. Всегда делай бэкап `boot`, `persist` и EFS перед установкой.

---

## 4. Что НЕльзя починить ZIP-патчем (нужно править в исходниках ROM и ядра)

Подробный инженерный разбор лежит в **[отчётах VoltageOS v4](../reference/voltageos-v4/DEVELOPER_REPORT.md)**:
- Отсутствующие **`Thermal HAL`** (`android.hardware.thermal`) и **`IUsbGadget` HAL**.
- Отсутствующий **APK Камеры** (оверлей `Aperture` есть, самого приложения нет).
- Ошибка профиля АКБ в DTS ядра (`of_batterydata_get_best_profile` выбирает `3000mah` для батареи `4000mAh`, `bms/charge_full=0`).
- Ядро `4.19`: отсутствие бэкпорта атомарных инструкций ARM64 eBPF (`opcode f1`) и ошибки `thermal_zone20/26/27` (`-22`).
- Лишние `~31 МБ` библиотек `libchromatix_whyred_*`, забивающие `/vendor` на `100%`.
