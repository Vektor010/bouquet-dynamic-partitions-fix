[🏠 Главная](../../README_RU.md) › [📚 Документация](README.md) › **Порт прошивки уровня VoltageOS v7 (для новичков)**

# 🛠 Пошаговое руководство для новичков: как портировать прошивку с `whyred` и довести до уровня **VoltageOS v7** на Redmi Note 6 Pro (`tulip`)

Этот гайд написан простым языком — даже если вы впервые собираете или перепаковываете прошивку. В основе лежат реальные исправления и замеры с живого **Redmi Note 6 Pro (`tulip`)**, которые превратили сырой порт с лагами в быструю прошивку уровня **VoltageOS 6.0 v7** (`0.00%` джанка при скролле Настроек, загрузка за `41.3 с`, `0` ошибок `whyred` в `/vendor`).

> [!TIP]
> **Все готовые патчи и шаблоны уже лежат в репозитории:**
> - 📁 **[`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/README.md)** — готовые конфиги, свойства, скрипт чистки мусора и термоконфиг.
> - 📦 **[`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip)** (исходник [`patch_src/`](../../patch_src/META-INF/com/google/android/update-binary)) — универсальный recovery-патч `v2.2.0` (шьётся в OrangeFox сразу после любой совместимой прошивки).

---

## 💡 Сначала просто: из чего состоит прошивка (`ROM.zip`)?

Если открыть скачанный ZIP-архив динамической прошивки, внутри вы увидите несколько главных частей:

| Файл в архиве | За что отвечает простыми словами | Почему важно для `tulip` |
|---|---|---|
| **`boot.img`** | **Ядро Linux** + загрузчик системы. Управляет CPU, GPU, батареей, ZRAM и драйверами. | Без ядра под `tulip` не работают датчики/батарея или тормозит интерфейс. |
| **`vendor.new.dat.br`** | **Драйверы железа (`/vendor`)**: камера, звук, Wi-Fi, PowerHAL, конфиги термоконтроля. | В плохих портах здесь лежит мусор от `whyred` и кривые настройки `PowerHAL`/eMMC. |
| **`product.new.dat.br`** | **Системные приложения и оверлеи (`/product`)**: настройки экрана/выреза (чёлки), оверлеи RRO. | Чужие `*__voltage_whyred*` оверлеи вызывают ошибки `idmap2d` при загрузке. |
| **`system` / `system_ext`** | **Сама ОС Android**, SystemUI (шторка), Настройки, системные свойства (`build.prop`). | Здесь отключается тяжёлый блюр для Adreno 509 и включается ускорение `USAP`/`dexopt`. |
| **`super_dummy.img` и `unsparse_super_empty.img`** | **Паспорт разметки `cust` / `super`**. | Если собран под `whyred` (`832` МБ) вместо `tulip` (`830.8` МБ) — при установке вылетает **`ERROR: 1`**. |

---

## 🚦 Два способа улучшить прошивку (выберите свой)

- **Способ А — Для обычного пользователя (без сборки с нуля):**
  1. Прогоните чужой `bouquet`/`whyred` архив через `scripts\patch_tulip_dynamic_rom.ps1` (если при установке вылетает `ERROR: 1`).
  2. Прошейте прошивку в OrangeFox через `adb sideload`.
  3. Сразу прошейте готовый патч **[`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip)** (`v2.2.0`) — он автоматически поправит блюр, PowerHAL, eMMC (`mq-deadline`), `schedutil`, права `0644`, `ro.soc.model=SDM636` и `security_patch`.
- **Способ Б — Для сборщика / портера (сделать идеальный порт уровня v7/v8):**
  Выполните шаги 1–7 ниже в исходниках дерева устройства (`device/xiaomi/tulip`) или при перепаковке образов, используя готовые файлы из **[`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/)**.

---

## 🛠 Пошаговый чеклист доведения порта до уровня v7 (и выше)

### Шаг 1. Исправляем разметку `cust` (чтобы архив вообще прошился)
Если донор от `whyred` не ставится в OrangeFox с ошибкой `Block device cust size is too small`:
- Пропустите ZIP через наш скрипт на ПК:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROM\YourPort.zip"
  ```
- На выходе получите файл `*-tulip-fixed.zip` с точным размером `tulip_cust` (`871,366,656` байт).

---

### Шаг 2. Ставим правильное ядро (`boot.img`) и параметры запуска (`cmdline`)
На Snapdragon 636 со штатным ядром часто не работает датчик заряда (`Charge counter: 0`), мало ZRAM и урезаны частоты.
1. В эталоне **VoltageOS v7** используется чистое ядро **`SanKernel 1.2.1 Perf-noroot`** со стабильным суточным разгоном (`overclock.cpu=1`, `2.208 / 1.843 GHz` — в стресс-тесте потребляет на **46% меньше** батареи, чем экстремальные `2.45 GHz`, и не даёт сбоев!).
2. В параметрах командной строки ядра (`BOARD_KERNEL_CMDLINE` в `BoardConfig.mk`):
   - Добавьте рабочие флаги для `SanKernel`:
     ```text
     overclock.cpu=1 overclock.gpu=1 zram.resize=2
     ```
   - **Проверьте `cmdline` на дубликаты и мусор:** в старых сборках дважды писалось `androidboot.super_partition=system` (уберите повтор!) и висел мёртвый флаг `lpm_levels.sleep_disabled=1` (удалите для чистоты Deep Sleep).
   - Убедитесь, что `ro.build.version.security_patch` в `/system/build.prop` и `/product/etc/build.prop` **строго совпадает** с датой `OS_PATCH_LEVEL` внутри `boot.img` (иначе получите бутлуп с ошибкой `keymaster -38`).

---

### Шаг 3. Чистим мусор от `whyred` (главный шаг по экономии места и ошибок)
В портах с Redmi Note 5 Pro почти всегда остаются десятки лишних библиотек камеры и RRO-оверлеев от чужой модели.
1. **Что можно и нужно удалять (`~21+ МБ` мусора):**
   - В `/vendor/lib/`: все файлы `libactuator_whyred_*.so`, `libmmcamera_whyred_*.so`, `libchromatix_whyred_*.so`. *(В `VoltageOS v7` число таких файлов доведено до **0**!)*
   - В `/product/overlay/`: все пакеты `*__voltage_whyred__auto_generated_rro_product.apk` (особенно `DeviceDiagnostics`, `IntentResolver`, `ManagedProvisioning`, `Seedvault` — они гарантированно валят `idmap2d` при чистой загрузке; в идеале заменить своими оверлеями под `tulip` и удалить все 21+ чужих APK).
2. **Готовый скрипт очистки для распакованного порта:**
   Используйте [`patches/tulip-v7-baseline/clean_whyred_bloat.sh`](../../patches/tulip-v7-baseline/clean_whyred_bloat.sh):
   ```sh
   chmod +x patches/tulip-v7-baseline/clean_whyred_bloat.sh
   ./patches/tulip-v7-baseline/clean_whyred_bloat.sh /path/to/vendor /path/to/product
   ```
3. **ЧТО ТРОГАТЬ НЕЛЬЗЯ (иначе сломаете загрузку!):**
   - **НИКОГДА** не удаляйте `/vendor/etc/init/bouquet/tulip.rc` — его подключает `init.qcom.rc` при старте!
   - **НИКОГДА** не удаляйте и не форматируйте раздел `Cust` (`/dev/block/mmcblk0p63`) в OrangeFox, когда активны динамические разделы.
   - Не трогайте пары `keymaster`/`gatekeeper` (`.bouquet` / `-qti`), если не проверили в исходниках, кто из них запускается в `.rc`.

---

### Шаг 4. Убираем тормоза интерфейса (`0%` джанка как в v7)
Вот ровно то, что сделало прокрутку и шторку в v7 максимально плавными на слабом GPU Adreno 509:
1. **Отключите тяжёлый блюр (размытие) с завода (`system.prop`):**
   ```prop
   ro.surface_flinger.supports_background_blur=0
   ro.surface_flinger.blur_disabled_by_default=true
   ro.custom.blur.enable=false
   persist.sysui.disableBlur=true
   ```
2. **Включите `USAP pool` и предкомпиляцию ART (`dexpreopt`):**
   - В `system.prop`: `dalvik.vm.usap_pool_enabled=true` + остальные строки из [`tulip_tree_properties.prop`](../../patches/tulip-v7-baseline/tulip_tree_properties.prop).
   - В `BoardConfig.mk`: **`WITH_DEXPREOPT := true`** и обязательно проверьте, чтобы скомпилировалась не только `SystemUI`/`Settings`/`Launcher3QuickStep`, но и камера **`Aperture`** (`org.lineageos.aperture` — иначе холодный старт камеры занимает почти 1 секунду вместо ~630 мс).
3. **Анимации `0.5x` с завода (`TulipSettingsProviderOverlay`):**
   - Пропишите в оверлей `SettingsProvider` **все три** значения `50%` (`0.5x`), а не два:
     `def_window_animation_scale`, `def_window_transition_scale` **и** `def_animator_duration_scale`.
4. **Почините `PowerHAL` (`powerhint_636.json` + старт до `late-fs`):**
   - В `vendor.prop` пропишите: `vendor.powerhal.config=powerhint_636.json` и `ro.soc.model=SDM636` (или запускайте `setprop` в `init.device.rc` на стадии `on early-init`, а не `on boot`!).
   - Возьмите готовый очищенный **[`patches/tulip-v7-baseline/powerhint_636.json`](../../patches/tulip-v7-baseline/powerhint_636.json)**:
     - используется современный формат `"Paths": [...]` (`0` ошибок JSON в `libperfmgr`),
     - добавлена минимальная частота GPU `160000000` (не греет Adreno на `266 MHz` в простое),
     - потолок `GPUMaxFreq` поднят до `630000000` (раскрывает GPU-разгон `overclock.gpu=1`),
     - убран сломанный узел `BigCoreCtlMinCpus` (`core_ctl/min_cpus`), который спамит ошибками `fd: -1` на `SanKernel`.
5. **Настройте частоты `schedutil` в `init.qcom.power.rc`:**
   Возьмите фрагмент из **[`patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc`](../../patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc)** (`up_rate_limit_us 0` и `down_rate_limit_us 20000` на `cpu0` и `cpu4`) — частота мгновенно прыгает вверх при касании и не сбрасывается посреди одного 60 Гц кадра.

---

### Шаг 5. Ускоряем внутреннюю память eMMC (`mmcblk0`)
В стоковых деревьях SDM636 часто либо перепутано имя диска (`/sys/block/sda` от UFS вместо `/sys/block/mmcblk0`), либо принудительно включён медленный планировщик `bfq` с огромной очередью `nr_requests 256` (как обнаружено даже в VoltageOS v7!).

Исправьте это в `/vendor/etc/init/hw/init.qcom.power.rc` (готовый код есть в [`init.qcom.power.tulip.snippet.rc`](../../patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc)):
```rc
write /sys/block/mmcblk0/queue/iostats 0
write /sys/block/mmcblk0/queue/scheduler mq-deadline
write /sys/block/mmcblk0/queue/nr_requests 64
write /sys/block/mmcblk0/queue/read_ahead_kb 512
write /sys/block/mmcblk0/queue/rq_affinity 2
```
- **`mq-deadline`** даёт минимальную задержку на мелких 4K-операциях БД (`~64–68 мс`) и быстрый запуск приложений.
- Если в тестах нужен максимальный пик линейного чтения (`~174 MB/s`, как в экспериментах с ядром Кирилла), используйте **`kyber`** (но убедитесь, что он включён в ядре `CONFIG_MQ_IOSCHED_KYBER=y`).

---

### Шаг 6. Обязательно включите термоконтроль (чтобы не грелось до `80°C`)
> [!CAUTION]
> Во многих портах `/vendor/etc/thermal-engine.conf` остаётся **пустым файлом на 84 байта**, а служба **`android.hardware.thermal` HAL** вообще отсутствует! При разгоне до `2.2 GHz` телефон за 60 секунд нагрузки разогревается до **`80.6°C` без единого сброса частот**.

1. Замените пустой 84-байтный `/vendor/etc/thermal-engine.conf` реальным конфигом для `tulip` — готовый файл лежит здесь: **[`patches/tulip-v7-baseline/thermal-engine-tulip.conf`](../../patches/tulip-v7-baseline/thermal-engine-tulip.conf)** (проверен на сенсорах `tsens_tz_sensor1..12` и `quiet_therm`).
2. Добавьте в сборку `android.hardware.thermal` HAL + VINTF XML, чтобы `PowerHAL` и Android Framework видели температуру и вовремя сбрасывали частоты при перегреве.

---

### Шаг 7. Права на `build.prop` перед упаковкой образов
Если вы перепаковывали файлы вручную в Linux/Windows:
- На **всех 5** файлах `build.prop` (`/system/system/build.prop`, `/product/etc/build.prop`, `/system_ext/etc/build.prop`, `/vendor/build.prop`, `/odm/etc/build.prop`) должны стоять права **`0644`** (`-rw-r--r-- root root`), а не `0600`!

---

## 📲 Как правильно прошить и проверить готовый порт

1. Перезагрузите телефон в **OrangeFox R11.1 (Dynamic)** для `tulip`.
2. **Если `adb sideload` зависает или не видится на Windows (конфликт с MTP):** откройте терминал в OrangeFox (или с ПК до запуска sideload) и отключите MTP:
   ```sh
   twrp set tw_mtp_enabled 0
   setprop sys.usb.config adb
   twrp sideload
   ```
3. Прошейте прошивку (и при необходимости поверх наш [`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip)):
   ```powershell
   adb sideload YourPort-tulip.zip
   adb sideload tulip-post-rom-fix-patch.zip
   ```
4. **Не стирайте `Cust`!** На чистой установке делайте только `Wipe -> Dalvik / Cache / Data` (или `Format Data -> yes` при смене базы).
5. После загрузки системы проверьте результат через `adb shell`:
   ```sh
   # Должно быть: Enforcing, 0.5, 1, SDM636, ZRAM ~2 GB, частота до 2208000 (с SanKernel)
   getenforce
   getprop ro.soc.model
   settings get global disable_window_blurs
   cat /sys/devices/system/cpu/cpu4/cpufreq/scaling_available_frequencies
   cat /proc/swaps
   ```
   И проверьте плавность прокрутки Настроек (`0%` jank / медиана `< 10 мс`):
   ```sh
   dumpsys gfxinfo com.android.settings reset
   # Поскролльте Настройки вверх-вниз 5 секунд, затем:
   dumpsys gfxinfo com.android.settings | grep -E "Total frames|Janky|percentile"
   ```
