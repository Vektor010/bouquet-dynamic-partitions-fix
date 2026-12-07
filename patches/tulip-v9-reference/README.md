# Tulip Reference Fixes (`v9` Baseline, Categorized by Portability Layer)

This folder isolates verified source & config recommendations discovered during the **VoltageOS v9** engineering audit without modifying live system files automatically.

## Layer 1 — Universal Hardware Fixes for `tulip` (`SDM636` + Adreno 509)
1. **Kernel DTB Passive Thermal Trips (Confirmed Working in `v9`):**
   - `cpu-1-3-usr` (`75°C / 82°C` -> `thermal-cpufreq-4`)
   - `cpuss-0-usr` (`78°C / 85°C` -> `thermal-cpufreq-0`)
   - `gpu-usr` (`78°C` -> `thermal-devfreq-0`), `gpu-step` (`82°C`), `quiet-therm-step` (`43.5°C / 46°C`)
   - Cmdline: remove `lpm_levels.sleep_disabled=1`; keep `overclock.cpu=1 overclock.gpu=1 zram.resize=2`.
2. **Camera Stability (`tulip` `s5k2l7` + `imx376`):**
   - `persist.vendor.camera.expose.aux=0`
   - `ApertureFrameworksBaseOverlay.apk` (hides aux/logical lenses causing dual-cam SOF Freeze in video mode).
3. **PowerHAL & Storage Config (`powerhint_636.json` + `init.qcom.power.rc`):**
   - Use `"Paths": [...]` array schema, `GPUMaxFreq=630000000`, `GPUMinFreq=370000000`/`INTERACTION`, `CPUBigClusterMinFreq=1401600`/`INTERACTION`, remove missing `core_ctl/min_cpus` node.
   - Retain `mq-deadline`, `nr_requests=64`, `read_ahead_kb=512`, `rq_affinity=2`, `iostats=0`.
4. **Dead Kernel Node Cleanup (`init.qcom.rc` lines 57-59):**
   - Remove nonexistent `msm_npu/boot` & `cvp/cvp/boot` writes (hardware absent on `SDM636`).

## Layer 2 — Android 17 (`SDK 37`) Specific Requirements
- Keep `ro.bpf.kver_override=5.10.239` & `ro.dalvik.vm.enable_uffd_gc=false` on 4.19 kernels.
- Fix `android.hardware.tetheroffload.control@1.1` / `.config@1.0` & `secure_element@1.2` / `frameworks.displayservice@1.0` VINTF entries (`bouquet` manifest mismatch).
- Resolve `Boot #1` `mediaprovider_app -> radio_service:isub` AVC (`6x`) & `AppOpService` `FINE_LOCATION` block on `uid 1073` (`com.android.networkstack`).

## Layer 3 — VoltageOS-Specific Fixes
- Fix `Settings$PowerhubActivity` `ClassNotFoundException` (`Settings.apk` manifest declares it, dex lacks class).
- Resolve `Wallpaper & Style` `0xffffffff` & `0x00000000` resource misses (`1,735 ms`, `87.50%` jank).
- Add `<fraction name="def_animator_duration_scale">50%</fraction>` and `<bool name="def_disable_window_blurs">true</bool>` to `TulipSettingsProviderOverlay`.
- Migrate remaining `8` `*__voltage_whyred*` overlays cleanly to `tulip`.
- Test-build convenience (revert before final release): `ro.setupwizard.mode=DISABLED`, `ro.adb.secure=0`, `persist.sys.usb.config=mtp,adb`.

## Layer 4 — Experimental / Future Candidates (Require Verification Before Merge)
- Ship `android.hardware.thermal` 2.0/AIDL HAL so `Temperature headroom` APIs work and `ThermalEngine -19` init spam disappears.
- Precompile `Wallpaper`, `Aperture`, `Glimpse`, `Jellyfish`, `Dialer`, `Contacts`, `Messaging` via `PRODUCT_DEXPREOPT_SPEED_APPS` (`1.8 GB` free on `/product`).
- Prune unused `audio_route` mixer controls (`WCD9335` / `AIF1_VI_SDW` entries generating `161` boot warnings).
