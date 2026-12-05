[🏠 Home](../../README.md) › [📚 Documentation](README.md) › **Beginner Porting Guide to VoltageOS v7 Quality**

# 🛠 Beginner's Step-by-Step Guide: How to Port a `whyred` ROM and Upgrade It to **VoltageOS v7** Quality on `tulip`

This guide explains every step in plain language so even beginners understand **what** each file does and **how** to turn a raw `Redmi Note 5 Pro (whyred)` / `bouquet` dynamic port into a clean, lag-free ROM for **Xiaomi Redmi Note 6 Pro (`tulip`)**, using the exact verified optimizations from our **VoltageOS 6.0 `v7`** audit (`0.00%` Settings scroll jank, `41.3s` warm boot, `0` `whyred` leftovers in `/vendor`).

> [!TIP]
> **Ready-to-use files are already included in this repository:**
> - 📁 **[`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/README.md)** — Verified `powerhint_636.json`, `init.qcom.power.rc` eMMC/schedutil snippet, `tulip` `thermal-engine-tulip.conf`, `build.prop` properties, and `whyred` cleanup script.
> - 📦 **[`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip)** (source in [`patch_src/`](../../patch_src/META-INF/com/google/android/update-binary)) — Universal post-ROM recovery ZIP patch `v2.2.0` flashable in OrangeFox.

---

## 💡 How a Dynamic ROM ZIP Works (In Simple Terms)

| Entry Inside ROM ZIP | What It Does | Why `tulip` Needs Specific Fixes |
|---|---|---|
| **`boot.img`** | **Linux Kernel** + ramdisk (CPU, GPU, battery gauge, ZRAM, drivers). | Stock ports often lack working `tulip` `4000mAh` fuel gauge or fast EAS/OC OPPs. |
| **`vendor.new.dat.br`** | **Hardware drivers (`/vendor`)**: camera, audio, Wi-Fi, PowerHAL, thermal configs. | Ports often carry leftover `whyred` camera libs and wrong `PowerHAL` / eMMC settings. |
| **`product.new.dat.br`** | **Overlays & system apps (`/product`)**: notch cutouts, Settings defaults (`RRO` APKs). | Foreign `*__voltage_whyred*` overlays trigger `idmap2d` parse failures on clean boot. |
| **`system` / `system_ext`** | **Android OS framework**, `SystemUI`, `Settings`, system `build.prop`. | Controls background blur disable flags, `USAP` app launch pool, and `dexpreopt`. |
| **`super_dummy.img` / `unsparse_super_empty.img`** | **Dynamic partition size metadata (`cust`)**. | `whyred_cust` (`832` MiB) causes **`ERROR: 1`** on `tulip_cust` (`830.8` MiB). |

---

## 🚦 Choose Your Path

- **Path A — End User (Flashing an Existing Port ZIP):**
  1. Fix `cust` size if needed with `scripts\patch_tulip_dynamic_rom.ps1`.
  2. Sideload the ROM in OrangeFox R11.1 (dynamic).
  3. Immediately flash **[`tulip-post-rom-fix-patch.zip`](../../tulip-post-rom-fix-patch.zip)** (`v2.2.0`) — it automatically patches no-blur flags, `USAP` pool, `PowerHAL` early-init, eMMC `mq-deadline` + `read_ahead_kb 512`, `schedutil` (`0/20000`), `ro.soc.model=SDM636`, `0644` permissions, and `security_patch` sync.
- **Path B — Builder / Porter (Building or Repacking to v7/v8 Quality):**
  Follow Steps 1–7 below using the ready templates in **[`patches/tulip-v7-baseline/`](../../patches/tulip-v7-baseline/)**.

---

## 🛠 Step-by-Step Checklist to Reach VoltageOS v7 Quality

### Step 1. Fix Dynamic `cust` Size (`ERROR: 1`)
If recovery aborts with `Block device cust size is too small`:
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\patch_tulip_dynamic_rom.ps1 -RomZip "C:\ROM\YourPort.zip"
```
This outputs `*-tulip-fixed.zip` with exact `tulip_cust` (`871,366,656` bytes) metadata and valid SHA-256 `liblp` headers.

### Step 2. Bundle a Clean `tulip` Kernel (`boot.img`) & Clean Cmdline
- **Recommended daily kernel baseline:** `SanKernel 1.2.1 Perf-noroot` (`4.19.325`) with **`overclock.cpu=1 overclock.gpu=1 zram.resize=2`** (`2.208 / 1.843 GHz` CPU, `630 MHz` GPU, `2.00 GB` ZRAM, working `4000mAh` fuel gauge). *(Tested `-46%` lower stress power draw than unthrottled `2.45 GHz`.)*
- **Clean `BOARD_KERNEL_CMDLINE`:** Remove duplicate `androidboot.super_partition=system` and dead `lpm_levels.sleep_disabled=1`.
- **Prevent `keymaster -38` bootloop:** Keep `ro.build.version.security_patch` in `/system/build.prop` and `/product/etc/build.prop` matched to `boot.img` `OS_PATCH_LEVEL`.

### Step 3. Purge Foreign `whyred` Bloat (Keep `/vendor` Clean)
- Use [`patches/tulip-v7-baseline/clean_whyred_bloat.sh`](../../patches/tulip-v7-baseline/clean_whyred_bloat.sh) on unpacked partitions:
  - Delete `libactuator_whyred_*.so`, `libmmcamera_whyred_*.so`, `libchromatix_whyred_*.so` in `/vendor/lib/` (`0` `whyred` files in v7!).
  - Audit and remove `*__voltage_whyred__auto_generated_rro_product.apk` from `/product/overlay/` once equivalent `tulip` overlays are present (`DeviceDiagnostics`, `IntentResolver`, `ManagedProvisioning`, `Seedvault` specifically break `idmap2d`).
- **DO NOT DELETE:**
  - `/vendor/etc/init/bouquet/tulip.rc` (imported at boot by `init.qcom.rc`),
  - Never wipe **`Cust` (`/dev/block/mmcblk0p63`)** in OrangeFox when dynamic partitions are active.

### Step 4. Eliminate UI Stutter Out of the Box (`0.00%` Settings Scroll Jank)
Apply the verified properties and configs from [`patches/tulip-v7-baseline/tulip_tree_properties.prop`](../../patches/tulip-v7-baseline/tulip_tree_properties.prop):
1. **Disable heavy blurs on Adreno 509:** Set `ro.surface_flinger.supports_background_blur=0`, `ro.surface_flinger.blur_disabled_by_default=true`, `ro.custom.blur.enable=false`, `persist.sysui.disableBlur=true`.
2. **Pre-compile apps (`WITH_DEXPREOPT=true`) + Enable USAP Pool:** Set `dalvik.vm.usap_pool_enabled=true` and make sure **`Aperture`** (`org.lineageos.aperture`) is pre-compiled alongside `SystemUI`, `Settings`, and `Launcher3QuickStep`.
3. **Default `0.5x` animation scales in `TulipSettingsProviderOverlay`:** Map **all three** defaults (`def_window_animation_scale`, `def_window_transition_scale`, AND `def_animator_duration_scale`) to `50%`.
4. **Updated [`powerhint_636.json`](../../patches/tulip-v7-baseline/powerhint_636.json) + `early-init` timing:**
   - Set `vendor.powerhal.config=powerhint_636.json` in `vendor.prop` (or `on early-init`, before `late-fs`).
   - Use `"Paths": [...]` array format, include `160000000` GPU idle floor, unlock `GPUMaxFreq` `630000000` for GPU OC, and omit `core_ctl/min_cpus` if the kernel disables `core_ctl`.
5. **Tuned `schedutil` in `init.qcom.power.rc`:** Set `up_rate_limit_us 0` and `down_rate_limit_us 20000` on both `cpu0` and `cpu4` ([`init.qcom.power.tulip.snippet.rc`](../../patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc)).

### Step 5. Optimize eMMC Storage (`mmcblk0`)
Stock trees often target non-existent UFS `/sys/block/sda` or leave slow `bfq` + `nr_requests 256` enabled on `mmcblk0`. Apply [`init.qcom.power.tulip.snippet.rc`](../../patches/tulip-v7-baseline/init.qcom.power.tulip.snippet.rc):
- Switch `mmcblk0` to **`mq-deadline`** (best `4K fsync` latency `~64–68 ms`) or `kyber` (peak sequential read `~174 MB/s`), `nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0`.

### Step 6. Ship a Real Thermal Config & `Thermal HAL`
> [!CAUTION]
> Never leave `/vendor/etc/thermal-engine.conf` as an empty `84`-byte stub without `android.hardware.thermal` HAL: at `2.2 GHz`, sustained load heats the SoC to **`80.6°C` with zero throttling**.

Use [`patches/tulip-v7-baseline/thermal-engine-tulip.conf`](../../patches/tulip-v7-baseline/thermal-engine-tulip.conf) and include an active `android.hardware.thermal` HAL + VINTF XML in your device tree.

### Step 7. Verify `0644` Permissions on All 5 `build.prop` Files
Before packing images, ensure `/system/system/build.prop`, `/product/etc/build.prop`, `/system_ext/etc/build.prop`, `/vendor/build.prop`, and `/odm/etc/build.prop` all have `0644` (`root:root`).

---

## 📲 Safe Flashing & Quick Verification

1. Boot **OrangeFox R11.1 (dynamic)**.
2. If Windows ADB disconnects in `adb sideload` due to MTP race, run in recovery shell/terminal first:
   ```sh
   twrp set tw_mtp_enabled 0
   setprop sys.usb.config adb
   twrp sideload
   ```
3. Flash ROM + optional post-ROM patch:
   ```powershell
   adb sideload YourPort-tulip.zip
   adb sideload tulip-post-rom-fix-patch.zip
   ```
4. Wipe only `Dalvik/Cache/Data` (never wipe `Cust`). Boot and verify via ADB:
   ```sh
   getenforce
   getprop ro.soc.model
   settings get global disable_window_blurs
   cat /proc/swaps
   ```
