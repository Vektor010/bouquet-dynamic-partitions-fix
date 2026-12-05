[🏠 Главная](../../README_RU.md) › [📚 Документация](README.md) › **Порт прошивки с нуля и доработка до уровня v7**

# 🛠 Подробная инструкция: как портировать прошивку с `whyred` на `tulip` (полностью вручную И с помощью патчей)

Эта инструкция написана для новичков и энтузиастов максимально подробно. Вы можете пройти весь путь **полностью руками (без единого нашего скрипта и готового патча — всё расписано по файлам и строкам)**, либо использовать готовые файлы репозитория для экономии времени.

> В основе лежат реальные замеры с **Redmi Note 6 Pro (`tulip`)**, превратившие сырой порт в быструю систему уровня **VoltageOS 6.0 v7** (`0.00%` джанка при скролле Настроек, тёплая загрузка за `41.3 с`, `0` мусора `whyred` в `/vendor`).

---

## 💡 1. Как устроена динамическая прошивка (`ROM.zip`) простыми словами

Внутри любого архива прошивки Android 14–17 лежат:

| Файл в архиве | Что внутри | Зачем это нужно на `tulip` |
|---|---|---|
| **`boot.img`** | **Ядро Linux** + `ramdisk`. Управляет CPU, GPU, батареей, ZRAM, памятью. | Без `tulip`-ядра/DTB не работает экран/батарея или тормозит UI. |
| **`vendor.new.dat.br`** | **Раздел `/vendor` (драйверы):** камера, аудио, Wi-Fi, PowerHAL, термал-конфиги. | Сюда в портах часто попадают `~30 МБ` чужих библиотек от `whyred` и кривые настройки `PowerHAL`/eMMC. |
| **`product.new.dat.br`** | **Раздел `/product`:** вырез (чёлка), системные приложения, оверлеи RRO (`/product/overlay/`). | Чужие `*__voltage_whyred*` оверлеи вызывают ошибки `idmap2d` при загрузке. |
| **`system.new.dat.br`** / `system_ext` | **Сама ОС Android**, `SystemUI` (шторка), Настройки, системный `build.prop`. | Здесь отключается тяжёлый блюр для Adreno 509 и включается ускорение `USAP`. |
| **`super_dummy.img` / `unsparse_super_empty.img`** | **Метаданные разметки `cust`/`super`**. | Главная причина ошибки **`ERROR: 1`** при прошивке: на `whyred` раздел `cust` = `832` МиБ, на `tulip` — `830.8` МиБ. |

---

## 🔧 ЧАСТЬ А. Как распаковать прошивку на ПК (если вы хотите делать всё вручную без готовых патчей)

> [!TIP]
> Удобнее всего перепаковывать образы в **Linux** или **WSL (Ubuntu под Windows)**, где есть родной `mount -o loop` и права root не сбивают права файлов `build.prop`.

### 1. Распаковка архива и сжатых разделов
```bash
mkdir rom_work && cd rom_work
unzip /path/to/PortROM-whyred.zip

# Распаковываем сжатие Brotli (.br -> .dat) для разделов, которые будем править:
brotli -d system.new.dat.br
brotli -d product.new.dat.br
brotli -d vendor.new.dat.br

# Конвертируем sparse data (.dat + .transfer.list -> сырой .img образ ext4):
# (утилиту sdat2img.py легко скачать из открытого репозитория xpirt/sdat2img)
python3 sdat2img.py vendor.transfer.list vendor.new.dat vendor.img
python3 sdat2img.py product.transfer.list product.new.dat product.img
python3 sdat2img.py system.transfer.list system.new.dat system.img
```

### 2. Монтирование образов для редактирования
```bash
mkdir -p mnt/vendor mnt/product mnt/system
# Если в образе не хватает свободных мегабайт (например, в /vendor):
e2fsck -f vendor.img
resize2fs vendor.img 690M   # при необходимости расширяем немного в рамках блока

sudo mount -o loop,rw vendor.img mnt/vendor
sudo mount -o loop,rw product.img mnt/product
sudo mount -o loop,rw system.img mnt/system
```
Теперь вы видите все файлы разделов как обычные папки (`mnt/vendor/`, `mnt/product/`, `mnt/system/`) и можете **сами вносить правки из шагов 1–7 ниже** любым текстовым редактором (`nano`/`vim`).

---

## 🛠 ЧАСТЬ Б. Подробная пошаговая инструкция: все исправления вручную (и быстрые варианты)

### Шаг 1. Исправляем разметку `cust` (`ERROR: 1` в OrangeFox)
**Зачем:** на `whyred` раздел `cust` равен `872 415 232` байт (`00 00 F0 33` в little-endian), на `tulip` — **`871 366 656` байт (`00 00 E0 33`)**. Из-за 1 МБ разницы установщик падает с `Error 1`.

- **Вручную (без скрипта):**
  Откройте `unsparse_super_empty.img` и `super_dummy.img` в Hex-редакторе (`HxD` или через Python), найдите последовательность байт `00 00 F0 33` перед именем раздела `cust`, замените на `00 00 E0 33` и **обязательно** пересчитайте обе контрольные суммы `SHA-256` внутри заголовка `liblp` (таблицы смещение `48..79`, затем заголовка `12..43`). Подробная побайтовая схема с примером расписана в **[Руководстве по ручной правке (HxD)](MANUAL_PATCH_GUIDE.md)**.
- **Быстрый вариант (нашим скриптом):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROM\YourPort.zip"
  ```

---

### Шаг 2. Ядро (`boot.img`), разгон (`2.2 GHz`) и параметры запуска (`cmdline`)
**Зачем:** многие порты идут с урезанным стоковым ядром, где сломан датчик батареи (`Charge counter: 0`), мало ZRAM и низкие частоты.

- **Готовое проверенное ядро с разгоном:** прямо в этом репозитории лежит **[`kernels/SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`](../../kernels/README.md)** (интерактивный установщик AROMA, в котором можно выбрать **Standard OC `2.2 GHz` CPU + `630 MHz` GPU + `2 GB` ZRAM**, не перепаковывая `boot.img` вручную!).
- **Если настраиваете `boot.img` / исходники ядра сами (`magiskboot` или `BoardConfig.mk`):**
  1. Распакуйте `boot.img`:
     ```bash
     magiskboot unpack boot.img
     # Вы увидите header (с cmdline и os_patch_level), kernel и dtb
     ```
  2. Посмотрите `cmdline` в файле `header`:
     - Для `SanKernel` оптимальные флаги: `overclock.cpu=1 overclock.gpu=1 zram.resize=2` (`2.208 / 1.843 GHz` — в стресс-тесте потребляет на **46% меньше**, чем `overclock.cpu=2` `2.45 GHz`, при той же 0% задержке скролла).
     - Удалите дубликат `androidboot.super_partition=system`, если он встречается 2 раза, и удалите мёртвый флаг `lpm_levels.sleep_disabled=1`.
  3. **Синхронизация `OS_PATCH_LEVEL` (фикс бутлупа `keymaster -38`):** посмотрите дату патча безопасности внутри `boot.img` (строка `os_patch_level=...` в `magiskboot` или через `unpack_bootimg --boot_img boot.img`), например `2026-11`. В файлах `mnt/system/system/build.prop` и `mnt/product/etc/build.prop` свойство `ro.build.version.security_patch=` **обязано** точно совпадать с этим месяцем (`2026-11-01`).
  4. Соберите обратно: `magiskboot repack boot.img new-boot.img`.

---

### Шаг 3. Ручная очистка мусора от `whyred`
**Зачем:** экономит `~21–31 МБ` места и убирает ошибки `idmap2d` и конфликты ресурсов при чистой загрузке.

- **Выполните вручную в распакованных разделах:**
  ```bash
  # 1. В /vendor/lib/ удаляем все камеры/актуаторы whyred (в v7 их должно остаться ровно 0):
  sudo rm -vf mnt/vendor/lib/libactuator_whyred_*.so
  sudo rm -vf mnt/vendor/lib/libmmcamera_whyred_*.so
  sudo rm -vf mnt/vendor/lib/libchromatix_whyred_*.so

  # 2. В /product/overlay/ удаляем чужие оверлеи RRO от whyred
  # (Обязательно удалите хотя бы эти 4 — они гарантированно валят idmap2d на чистом /data):
  sudo rm -vf mnt/product/overlay/DeviceDiagnostics__voltage_whyred*.apk
  sudo rm -vf mnt/product/overlay/IntentResolver__voltage_whyred*.apk
  sudo rm -vf mnt/product/overlay/ManagedProvisioning__voltage_whyred*.apk
  sudo rm -vf mnt/product/overlay/Seedvault__voltage_whyred*.apk
  # В идеале (если есть свои оверлеи для tulip): удалить ВСЕ *__voltage_whyred*.apk:
  sudo rm -vf mnt/product/overlay/*__voltage_whyred*.apk
  ```
- **⚠️ ЧТО УДАЛЯТЬ КАТЕГОРИЧЕСКИ НЕЛЬЗЯ:**
  - `mnt/vendor/etc/init/bouquet/tulip.rc` (подключается при старте из `init.qcom.rc`!).
  - Пары HAL `keymaster@3.0-service.{bouquet,qti}` и `gatekeeper@1.0-service.{bouquet,qti}` — оставляйте оба, пока не проверите в `.rc`, какой из них реально запускается.
  - В рекавери OrangeFox **никогда не стирайте `Cust`** (`/dev/block/mmcblk0p63`).

---

### Шаг 4. Ручная настройка `vendor.prop`, `system.prop` и отключение блюра
Откройте файлы редактором и проверьте/допишите следующие строки вручную:

1. **В `mnt/vendor/build.prop`:**
   ```prop
   # Включает конфиг PowerHAL именно для Snapdragon 636:
   vendor.powerhal.config=powerhint_636.json
   # Правильное имя SoC и модели (вместо SDM660 / bouquet):
   ro.soc.model=SDM636
   ro.product.vendor.device=tulip
   ```
2. **В `mnt/system/system/build.prop` (убирает лаги из-за размытия на Adreno 509 и ускоряет старт приложений):**
   ```prop
   # Полностью отключаем тяжёлый фон-блюр KawaseDualFilterV2 (снижает задержки шторки на 40%+):
   ro.surface_flinger.supports_background_blur=0
   ro.surface_flinger.blur_disabled_by_default=true
   ro.custom.blur.enable=false
   persist.sysui.disableBlur=true

   # Ускоряем холодный старт приложений (пул предварительно запущенных процессов Android):
   dalvik.vm.usap_pool_enabled=true
   dalvik.vm.usap_refill_threshold=1
   dalvik.vm.usap_pool_size_max=3
   dalvik.vm.usap_pool_size_min=1
   dalvik.vm.usap_pool_refill_delay_ms=3000
   dalvik.vm.enable_pr_dexopt=true
   ```
3. **В `mnt/vendor/etc/init/hw/init.device.rc` (решение гонки запуска PowerHAL):**
   Если строчка `setprop vendor.powerhal.config "powerhint_636.json"` стоит внутри `on boot`, PowerHAL запускается на стадии `on late-fs` **раньше**, чем это свойство появится! Перенесите или добавьте блок в самое начало файла:
   ```rc
   on early-init
       setprop vendor.powerhal.config "powerhint_636.json"
   ```

---

### Шаг 5. Ручная правка `powerhint_636.json` (убираем ошибки `libperfmgr` и даём GPU 630 МГц)
Откройте `mnt/vendor/etc/powerhint_636.json`:
1. **Проверьте синтаксис узлов:** в новых Android `libperfmgr` требует массив `"Paths": [ "..." ]`, а не `"Path": "..."`.
2. **GPU на простое (`GPUMinFreq` и `GPUMinClockMhz`):** убедитесь, что в списке есть `160000000` (и `160`), иначе GPU будет греться в простое на `266 MHz`.
3. **Раскройте разгон GPU (`GPUMaxFreq`):** если ставите ядро с GPU OC, измените `"Values"` узла `GPUMaxFreq` так, чтобы первым шло `"630000000"` (`DefaultIndex: 0`):
   ```json
   {
     "Name": "GPUMaxFreq",
     "Paths": ["/sys/class/kgsl/kgsl-3d0/devfreq/max_freq"],
     "Values": ["630000000", "430000000", "370000000"],
     "DefaultIndex": 0,
     "ResetOnInit": true
   }
   ```
4. **Если используете `SanKernel`:** в нём отключён драйвер `core_ctl`, поэтому **удалите** из `powerhint_636.json` узел `"BigCoreCtlMinCpus"` (`/sys/devices/system/cpu/cpu4/core_ctl/min_cpus`) и ссылки на него в секции `"Actions"` (`"INTERACTION"` / `"LAUNCH"`). Иначе `logcat` будет спамить ошибками `fd: -1`. *(Готовый пример результата: [`patches/tulip-v7-baseline/powerhint_636.json`](../../patches/tulip-v7-baseline/powerhint_636.json)).*

---

### Шаг 6. Ручная настройка `schedutil` и быстрой eMMC-памяти в `init.qcom.power.rc`
Откройте `mnt/vendor/etc/init/hw/init.qcom.power.rc`:
1. **Замените неверный диск `sda` (UFS) на `mmcblk0` (eMMC):** все пути `/sys/block/sda/` замените на `/sys/block/mmcblk0/`.
2. **Уберите тормозящий планировщик `bfq`/`cfq` и огромную очередь `256`:** на `tulip` (`eMMC 5.1`) поставьте `mq-deadline` (лучший отклик в 4K) или `kyber` (пиковое линейное чтение `~174 MB/s`), очередь `64` и `read_ahead_kb 512`:
   ```rc
   write /sys/block/mmcblk0/queue/iostats 0
   write /sys/block/mmcblk0/queue/scheduler mq-deadline
   write /sys/block/mmcblk0/queue/nr_requests 64
   write /sys/block/mmcblk0/queue/read_ahead_kb 512
   write /sys/block/mmcblk0/queue/rq_affinity 2
   ```
3. **Уберите задержки частоты CPU (`schedutil`):** на оба кластера (`cpu0` и `cpu4`) пропишите:
   ```rc
   write /sys/devices/system/cpu/cpu0/cpufreq/schedutil/up_rate_limit_us 0
   write /sys/devices/system/cpu/cpu0/cpufreq/schedutil/down_rate_limit_us 20000
   write /sys/devices/system/cpu/cpu4/cpufreq/schedutil/up_rate_limit_us 0
   write /sys/devices/system/cpu/cpu4/cpufreq/schedutil/down_rate_limit_us 20000
   ```
   `up=0` даёт мгновенный отклик на касание, а `down=20000` (20 мс) не даёт частоте упасть посреди отрисовки одного 60 Гц кадра (`16.6 мс`).

---

### Шаг 7. Термоконтроль (`thermal-engine.conf`) — чтобы смартфон не грелся до `80°C`
> [!CAUTION]
> Откройте `mnt/vendor/etc/thermal-engine.conf`! Если он весит ~84 байта и там написано `# File empty by default.` — **термозащита процессора выключена**, и при разгоне до `2.2 GHz` под нагрузкой процессор доходит до `80.6°C` без троттлинга!

- **Что сделать вручную:**
  Посмотрите в соседней папке: если в `mnt/vendor/etc/` есть файл `thermal-engine-normal.conf` (на ~5.6 КБ, с реальными датчиками `tulip` вроде `tsens_tz_sensor1..12` и `quiet_therm`), проверьте его сенсоры и **скопируйте его содержимое в `mnt/vendor/etc/thermal-engine.conf`** (образец есть в [`patches/tulip-v7-baseline/thermal-engine-tulip.conf`](../../patches/tulip-v7-baseline/thermal-engine-tulip.conf)). При сборке из исходников также обязательно включите `android.hardware.thermal` HAL.

---

### Шаг 8. Обратная упаковка образов с правами `0644` (КРИТИЧНО!)
Частая ошибка новичков: отредактированный файл получил права `0600` (`-rw-------`), и Android не пускает к нему системные процессы при загрузке!

```bash
# Перед размонтированием ВСЕГДА выставляем права 0644 и владельца 0:0 на все build.prop и конфиги:
sudo chmod 0644 mnt/system/system/build.prop mnt/product/etc/build.prop mnt/vendor/build.prop
sudo chmod 0644 mnt/vendor/etc/powerhint_636.json mnt/vendor/etc/thermal-engine.conf \
                mnt/vendor/etc/init/hw/init.device.rc mnt/vendor/etc/init/hw/init.qcom.power.rc
sudo chown 0:0 mnt/system/system/build.prop mnt/product/etc/build.prop mnt/vendor/build.prop \
               mnt/vendor/etc/powerhint_636.json mnt/vendor/etc/thermal-engine.conf

# Размонтируем и сжимаем обратно (img2sdat + brotli):
sudo umount mnt/vendor mnt/product mnt/system
e2fsck -f vendor.img
python3 img2sdat.py vendor.img -o . -v 4 -p vendor && brotli -q 6 vendor.new.dat -o vendor.new.dat.br
python3 img2sdat.py product.img -o . -v 4 -p product && brotli -q 6 product.new.dat -o product.new.dat.br
python3 img2sdat.py system.img -o . -v 4 -p system && brotli -q 6 system.new.dat -o system.new.dat.br

# Упаковываем новый ZIP из содержимого папки (НЕ саму папку целиком!):
zip -r0 ../PortROM-tulip-v7-manual.zip META-INF/ *.img *.new.dat.br *.transfer.list *.patch.dat install/ flash_super_dummy.sh dynamic_partitions_op_list
```

---

## ⚡ ЧАСТЬ В. Ручная финальная настройка уже на телефоне (через ADB, без скриптов)

Если вы поставили готовую прошивку и хотите **без всяких скриптов** руками включить максимальную отзывчивость за 10 секунд по `ADB`:

```powershell
# 1. Отключаем блюр окон и ставим быстрые анимации 0.5x (или 0 для мгновенного отклика):
adb shell settings put global disable_window_blurs 1
adb shell settings put global window_animation_scale 0.5
adb shell settings put global transition_animation_scale 0.5
adb shell settings put global animator_duration_scale 0.5

# 2. Докомпилируем системные приложения и камеру Aperture (убирает подвисания при первом запуске):
adb shell cmd package compile -m speed -f org.lineageos.aperture
adb shell cmd package compile -m speed -f com.android.systemui
adb shell cmd package compile -m speed -f com.android.settings
adb shell cmd package compile -m speed -f com.android.launcher3
```

---

## 📲 Как прошить без ошибок (OrangeFox R11.1 Dynamic)

1. Перезагрузитесь в **OrangeFox R11.1 (Dynamic)** для `tulip`.
2. Если `adb sideload` не стартует или рвётся из-за MTP на Windows — отключите MTP перед запуском sideload прямо в терминале рекавери (или через ADB):
   ```sh
   twrp set tw_mtp_enabled 0
   setprop sys.usb.config adb
   twrp sideload
   ```
3. На ПК выполните: `adb sideload PortROM-tulip-v7-manual.zip` *(при желании сразу за ним — `kernels/SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip` или универсальный патч `tulip-post-rom-fix-patch.zip`)*.
4. При чистой установке делайте `Wipe -> Dalvik / Cache / Data` (или `Format Data -> yes`). **Раздел `Cust` НЕ ТРОГАТЬ!**
5. После загрузки проверьте:
   ```sh
   adb shell "getenforce; getprop ro.soc.model; settings get global disable_window_blurs; cat /proc/swaps"
   adb shell "dumpsys gfxinfo com.android.settings reset"
   # Поскролльте Настройки 5 сек и проверьте результат (цель: 0% Janky, 50th <= 10ms):
   adb shell "dumpsys gfxinfo com.android.settings | grep -E 'Total frames|Janky|percentile'"
   ```
