[🏠 Home](../../README.md) › [📚 Documentation](README.md) › **Complete Porting Guide to VoltageOS v7 Quality (DIY + Automated)**

# 🛠 Complete Guide: How to Port a `whyred` ROM to `tulip` at **VoltageOS v7** Quality (100% Manual DIY Steps OR Ready Patches)

This guide explains **every single step in detail** so you can perform the entire port **completely manually from scratch without relying on our automated scripts or pre-built ZIP patches** — or use the repository's templates/patches whenever you want to save time.

> All numbers and fixes below are verified empirically on **Xiaomi Redmi Note 6 Pro (`tulip`)**, turning a raw port into **VoltageOS 6.0 v7** quality (`0.00%` Settings scroll jank, `41.3s` warm boot, `0` `whyred` leftovers in `/vendor`).

---

## 💡 1. What Is Inside a Dynamic `ROM.zip`?

| Archive File | What It Contains | Why `tulip` Needs Specific Fixes |
|---|---|---|
| **`boot.img`** | **Linux Kernel** + `ramdisk` (CPU, GPU, fuel gauge, ZRAM, drivers). | Ports without a proper `tulip` kernel/DTB suffer broken `Charge counter` (`0`), missing OC OPPs, or low ZRAM. |
| **`vendor.new.dat.br`** | **`/vendor` hardware blobs:** camera, audio, Wi-Fi, PowerHAL, thermal configs. | Often contains `~30 MB` of leftover `whyred` camera libs and bad PowerHAL/eMMC configs. |
| **`product.new.dat.br`** | **`/product` partition:** notch cutouts, RRO overlays (`/product/overlay/`). | Foreign `*__voltage_whyred*` overlays trigger `idmap2d` errors on clean boot. |
| **`system.new.dat.br`** / `system_ext` | **Android framework**, `SystemUI`, `Settings`, system `build.prop`. | Controls background blur disable props and `USAP` app launch pool. |
| **`super_dummy.img` / `unsparse_super_empty.img`** | **Dynamic partition metadata (`cust`/`super`)**. | `whyred_cust` (`832` MiB) vs `tulip_cust` (`830.8` MiB) causes **`ERROR: 1`** during install. |

---

## 🔧 PART A. How to Unpack ROM Images Manually (No Automated Scripts Required)

Best done on **Linux or Windows WSL (Ubuntu)** so `chmod`/`chown` permissions remain intact:

```bash
mkdir rom_work && cd rom_work
unzip /path/to/PortROM-whyred.zip

# Decompress Brotli (.br -> .dat) and convert sparse images (.dat -> ext4 .img via sdat2img.py):
brotli -d vendor.new.dat.br product.new.dat.br system.new.dat.br
python3 sdat2img.py vendor.transfer.list vendor.new.dat vendor.img
python3 sdat2img.py product.transfer.list product.new.dat product.img
python3 sdat2img.py system.transfer.list system.new.dat system.img

# Check/expand image slightly if /vendor is tight, then mount RW:
e2fsck -f vendor.img
resize2fs vendor.img 690M
mkdir -p mnt/vendor mnt/product mnt/system
sudo mount -o loop,rw vendor.img mnt/vendor
sudo mount -o loop,rw product.img mnt/product
sudo mount -o loop,rw system.img mnt/system
```

---

## 🛠 PART B. Every Fix Step-by-Step (100% Manual DIY Instructions)

### Step 1. Fix `cust` Metadata (`ERROR: 1`)
- **Manual DIY:** In `unsparse_super_empty.img` and `super_dummy.img`, replace the `whyred` `cust` byte size `872,415,232` (`00 00 F0 33` LE) with **`871,366,656`** (`00 00 E0 33` LE) and recompute both `SHA-256` `liblp` hashes (`48..79`, then `12..43`). See exact hex offsets in **[Manual Binary Patch Guide](MANUAL_PATCH_GUIDE.md)**.
- **Fast Automated Alternative:** `powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROM\YourPort.zip"`.

### Step 2. Kernel (`boot.img`), Overclock (`2.2 GHz`) & Clean `cmdline`
- **Ready Overclocked Kernel Included:** [`kernels/SanKernel-sdm660-4.19-tulip-1.2.1-log-aroma.zip`](../../kernels/README.md) (AnyKernel3 + AROMA — choose **Standard OC `2.2 GHz` (`overclock.cpu=1`) + GPU OC + `2 GB ZRAM`** directly in recovery).
- **Manual `boot.img` DIY (`magiskboot`):**
  1. Run `magiskboot unpack boot.img` and inspect `header`.
  2. Set `overclock.cpu=1 overclock.gpu=1 zram.resize=2` for `SanKernel` (`2.208 / 1.843 GHz` uses `46%` less stress power than `2.45 GHz` `overclock.cpu=2`), remove any duplicate `androidboot.super_partition=system`, and drop dead `lpm_levels.sleep_disabled=1`.
  3. **Fix `keymaster -38` bootloop:** Verify `OS_PATCH_LEVEL` inside `boot.img` (`os_patch_level=YYYY-MM`), then set `ro.build.version.security_patch=YYYY-MM-01` identically in both `mnt/system/system/build.prop` and `mnt/product/etc/build.prop`.
  4. Repack with `magiskboot repack boot.img new-boot.img`.

### Step 3. Manually Purge Foreign `whyred` Bloat
```bash
sudo rm -vf mnt/vendor/lib/libactuator_whyred_*.so
sudo rm -vf mnt/vendor/lib/libmmcamera_whyred_*.so
sudo rm -vf mnt/vendor/lib/libchromatix_whyred_*.so

# Remove broken clean-boot whyred RROs (or all *__voltage_whyred* overlays once tulip RROs cover them):
sudo rm -vf mnt/product/overlay/*__voltage_whyred*.apk
```
> **Never delete:** `mnt/vendor/etc/init/bouquet/tulip.rc` (imported by `init.qcom.rc`) or `keymaster`/`gatekeeper` pairs without checking `.rc` triggers. Never wipe **`Cust`** in OrangeFox.

### Step 4. Manually Configure Props, No-Blur & PowerHAL Early-Init
1. **`mnt/vendor/build.prop`:**
   ```prop
   vendor.powerhal.config=powerhint_636.json
   ro.soc.model=SDM636
   ro.product.vendor.device=tulip
   ```
2. **`mnt/system/system/build.prop` (disable heavy Adreno 509 blur + enable USAP pool):**
   ```prop
   ro.surface_flinger.supports_background_blur=0
   ro.surface_flinger.blur_disabled_by_default=true
   ro.custom.blur.enable=false
   persist.sysui.disableBlur=true
   dalvik.vm.usap_pool_enabled=true
   dalvik.vm.usap_refill_threshold=1
   dalvik.vm.usap_pool_size_max=3
   dalvik.vm.usap_pool_size_min=1
   dalvik.vm.usap_pool_refill_delay_ms=3000
   dalvik.vm.enable_pr_dexopt=true
   ```
3. **`mnt/vendor/etc/init/hw/init.device.rc`:** Add `on early-init` before `on late-fs`:
   ```rc
   on early-init
       setprop vendor.powerhal.config "powerhint_636.json"
   ```

### Step 5. Manually Edit `powerhint_636.json`
In `mnt/vendor/etc/powerhint_636.json`:
1. Ensure every node uses array syntax `"Paths": [ "..." ]` (not `"Path"`).
2. Add `"160000000"` (`160`) to `GPUMinFreq` / `GPUMinClockMhz` so Adreno 509 idles cleanly at `160 MHz`.
3. Set `GPUMaxFreq` `"Values": ["630000000", "430000000", "370000000"]`, `"DefaultIndex": 0` when using GPU OC.
4. On `SanKernel` (where `core_ctl` is disabled), remove the `BigCoreCtlMinCpus` node and its `INTERACTION`/`LAUNCH` actions to avoid `fd: -1` warnings. *(Reference: [`patches/tulip-v7-baseline/powerhint_636.json`](../../patches/tulip-v7-baseline/powerhint_636.json)).*

### Step 6. Manually Tune `schedutil` & eMMC (`mmcblk0`) in `init.qcom.power.rc`
In `mnt/vendor/etc/init/hw/init.qcom.power.rc`:
1. Replace any `/sys/block/sda/` references with `/sys/block/mmcblk0/`.
2. Replace `bfq`/`cfq` and `nr_requests 256` with fast eMMC settings (`mq-deadline` for best `4K fsync` latency `~64–68 ms`, or `kyber` for peak `~174 MB/s` sequential read):
   ```rc
   write /sys/block/mmcblk0/queue/iostats 0
   write /sys/block/mmcblk0/queue/scheduler mq-deadline
   write /sys/block/mmcblk0/queue/nr_requests 64
   write /sys/block/mmcblk0/queue/read_ahead_kb 512
   write /sys/block/mmcblk0/queue/rq_affinity 2
   ```
3. Set `schedutil` rate limits on both clusters:
   ```rc
   write /sys/devices/system/cpu/cpu0/cpufreq/schedutil/up_rate_limit_us 0
   write /sys/devices/system/cpu/cpu0/cpufreq/schedutil/down_rate_limit_us 20000
   write /sys/devices/system/cpu/cpu4/cpufreq/schedutil/up_rate_limit_us 0
   write /sys/devices/system/cpu/cpu4/cpufreq/schedutil/down_rate_limit_us 20000
   ```

### Step 7. Thermal Protection (`thermal-engine.conf`)
Check `mnt/vendor/etc/thermal-engine.conf`. If it is an empty `84`-byte stub (`# File empty by default.`), sustained `2.2 GHz` load climbs to **`80.6°C` without throttling**. Populate it using a valid `tulip` sensor config (e.g., check if `thermal-engine-normal.conf` exists alongside it or reference [`thermal-engine-tulip.conf`](../../patches/tulip-v7-baseline/thermal-engine-tulip.conf)) and ship `android.hardware.thermal` HAL in source builds.

### Step 8. Fix `0644` Permissions & Repack Cleanly
```bash
sudo chmod 0644 mnt/system/system/build.prop mnt/product/etc/build.prop mnt/vendor/build.prop \
                mnt/vendor/etc/powerhint_636.json mnt/vendor/etc/thermal-engine.conf \
                mnt/vendor/etc/init/hw/init.device.rc mnt/vendor/etc/init/hw/init.qcom.power.rc
sudo chown 0:0  mnt/system/system/build.prop mnt/product/etc/build.prop mnt/vendor/build.prop
sudo umount mnt/vendor mnt/product mnt/system
e2fsck -f vendor.img
python3 img2sdat.py vendor.img  -o . -v 4 -p vendor  && brotli -q 6 vendor.new.dat  -o vendor.new.dat.br
python3 img2sdat.py product.img -o . -v 4 -p product && brotli -q 6 product.new.dat -o product.new.dat.br
python3 img2sdat.py system.img  -o . -v 4 -p system  && brotli -q 6 system.new.dat  -o system.new.dat.br

zip -r0 ../PortROM-tulip-v7-manual.zip META-INF/ *.img *.new.dat.br *.transfer.list *.patch.dat install/ flash_super_dummy.sh dynamic_partitions_op_list
```

---

## ⚡ PART C. Manual Post-Boot ADB Tuning (No Scripts Needed)

```powershell
adb shell settings put global disable_window_blurs 1
adb shell settings put global window_animation_scale 0.5
adb shell settings put global transition_animation_scale 0.5
adb shell settings put global animator_duration_scale 0.5
adb shell cmd package compile -m speed -f org.lineageos.aperture
adb shell cmd package compile -m speed -f com.android.systemui
adb shell cmd package compile -m speed -f com.android.settings
adb shell cmd package compile -m speed -f com.android.launcher3
```
*(Or, if you prefer ready-made automation after flashing a compatible port, simply flash [`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip).)*
