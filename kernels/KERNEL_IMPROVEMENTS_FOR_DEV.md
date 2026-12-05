# AI-to-AI Engineering Specification: `SanKernel 1.2.1` & `VoltageOS v8` (`tulip` / `SDM636`)

> **READ THIS FIRST (Important Context for Maintainer & Coding AI):**
> The ROM maintainer **does NOT own a physical Redmi Note 6 Pro (`tulip`)** to inspect sysfs or run ADB checks after compiling.
> **Do NOT output post-build "test/run `cat /sys/...` on device" checklists for the maintainer.**
> Instead, **apply the exact source-level, DTS, `defconfig`, PowerHAL, and init changes directly in the repository** below, based on our verified hardware telemetry from physical device `6357460b` (`Xiaomi Redmi Note 6 Pro tulip Global`, `soc_id=345`, `pwrcl/perfcl speedbin 3 / pvs_ver 0`, `MIDR_EL1: cpu0=0x51af8014, cpu4=0x51af8002`, `Adreno 509 chipid=0x05000900`, `eMMC hC8aP>`). Our test lab will flash your compiled `v8` ZIP on hardware and report full benchmarks/logcats back.

---

## 1. Verified Baseline (`v7` `SanKernel 1.2.1 Perf-noroot`, `2.2 GHz`)

Everything below was directly measured on device `6357460b` running `VoltageOS-6.0-tulip-PORT-v7.zip`:
- **Kernel:** `4.19.325-st21-San-Unofficial-Perf-noroot #2 SMP PREEMPT Tue Dec 1 19:15:38 UTC 2026`
- **Cmdline:** `overclock.cpu=1 overclock.gpu=1 zram.resize=2` (`2.208 / 1.843 GHz` CPU, `2.00 GB` ZRAM)
- **Proven Strengths to Preserve:**
  - `Settings` scrolling (`anim=0`, `blur_off`): **`0 (0.00%)` jank**, `8 ms` p50, `13 ms` p95, `15 ms` p99, `5 ms` GPU (`81/82` frames).
  - `SystemUI` shade (`anim=0.5`, `blur_off`): **`14.29%` jank**, `18 ms` p50, `0` Missed Vsync.
  - Warm Boot #2: **`+41.34 s`** (`adb +28.81 s`), `0` crashes, `0` `libperfmgr` `core_ctl fd: -1` errors, `0` `ThermalEngine` errors.
  - eMMC `256 MB` `fsync` write: **`145 MB/s`**; Fuel Gauge working (`Charge counter: 3,492,764` / `Max: 3,953,000`).
  - `MemTotal: 3,757,524 kB` (`+6 MB` vs `-log` build); `60 s` stress drain at `2.208 GHz`: **`-9.0 mAh`** (`-46%` lower drain than `2.457 GHz` `-16.6 mAh`, voltage sag `4.044 V` vs `3.998 V`).

---

## 2. Mandatory Task #1: Enable Built-In Root **Without** `-log` Debug Overhead

- **Why Required:** `v5`, `v6`, and `v7` all shipped as strict `user` (`ro.debuggable=0`) without `su`, which blocks reading `/sys/class/kgsl/kgsl-3d0/*`, `/sys/block/mmcblk0/queue/*`, `/sys/block/zram0/comp_algorithm`, and `/proc/config.gz` (`Permission denied`) during QA auditing, and users want out-of-the-box root. Meanwhile, flashing the AROMA `-log` kernel costs `-6 MB` RAM and adds debug logging overhead.
- **How to Implement in Kernel Source:**
  1. **Keep the ROM as `voltage_tulip-user` (`SELinux Enforcing`)** so Play Integrity / SafetyNet is not degraded by `userdebug`.
  2. **Compile `SanKernel` using the `non-log` defconfig WITH `KernelSU` (or `BakaSU` / `KernelSU-Next` + `SUSFS`) enabled**, **NOT** `-noroot` and **NOT** `-Perf-log`:
     - Enable `CONFIG_KSU=y` (and `CONFIG_KSU_SUSFS=y` if using SUSFS).
     - **Keep verbose debug tracing disabled in release defconfig:**
       ```kconfig
       # CONFIG_FTRACE is not set
       # CONFIG_KSU_SUSFS_ENABLE_LOG is not set
       # CONFIG_FUNCTION_TRACER is not set
       # CONFIG_DEBUG_FS is not set  # (only disable if not needed by vendor scripts)
       ```
     - **Result:** Retains `v7`'s `+6 MB` RAM advantage and zero log bloat while providing native root (`su`) on `tulip`.

---

## 3. Mandatory Task #2: Kernel `defconfig` & Source Fixes (`4.19` SDM636)

Apply and verify these exact options in the kernel `defconfig` and DTS/driver tree:

### A. Verify & Stabilize GPU `630 MHz` (`overclock.gpu=1`) in Source
Because `v7` `-noroot` blocked `kgsl-3d0` sysfs and no 3D GPU stress run was performed yet, inspect `arch/arm64/boot/dts/vendor/qcom/sdm660-gpu.dtsi` and `drivers/clk/qcom/gpucc-sdm660.c`:
1. Confirm `Adreno 509` (`qcom,chipid = <0x05000900>`, table `qcom,gpu-pwrlevels-5`, `qcom,speed-bin = <90>`) with `overclock.gpu=1` actually defines **`630000000` Hz** (`qcom,gpu-freq = <630000000>`) paired with:
   - valid **`gfx_vreg_corner` / CPR** voltage level (e.g., `NOM_PLUS` / matched corner for `630 MHz` — **never** starve `630 MHz` at a low `SVS` voltage!),
   - matched **`qcom,bus-freq` / `qcom,bus-min` / `qcom,bus-max`** (peak DDR/bimc bandwidth so 3D frames do not stall on memory),
   - idle floor **`160000000` Hz** still present (`qcom,gpu-pwrlevels-5` lowest active bin).
2. *(Fallback safety check in source):* Only ship `630000000` if `gpucc` PLL/voltage tables explicitly support `~630–647 MHz`; otherwise use verified **`585000000` Hz** (`NOM`, `bus-freq=<12> bus-min=<11> bus-max=<12>`) + **`465000000` Hz** (`SVS_L1`) and match `GPUMaxFreq` in `/vendor/etc/powerhint_636.json` cleanly.

### B. Extend `memlat` DDR Bus Mapping Above `1804 MHz` (`sdm660.dtsi`)
On `v7`, Settings scrolling is `0.00%` jank, **but Settings submenu Activity transitions still suffer `25.79%` jank (`300–550 ms` spikes, `18` frames hitting `GPU 4950 ms`)**:
- Inspect `cpu4_cpu_ddr_latmon` (`soc:qcom,cpu4-cpu-ddr-lat`) `qcom,core-dev-table` in `arch/arm64/boot/dts/vendor/qcom/sdm660.dtsi`.
- On stock SDM636 DTS, `mem_latency` often stops at `1804800 -> 5161`. Extend the table to cover **`1958400`**, **`2150400`**, and **`2208000` kHz** Big-cluster OPPs scaling DDR bandwidth smoothly up to **`6881`**, preventing DDR bus bottlenecks during UI bursts.
- Verify `qcom,perfcl-speedbin3-v0` in `sdm660.dtsi` and `apc1_perfcl_vreg` (`qcom,corner-frequencies`) in `sdm660-regulator.dtsi` keep full stock CPRh voltages on `1.96–2.21 GHz` (no aggressive undervolt on top OC bins).

### C. Required `defconfig` Tuning
```kconfig
# 1. WALT Scheduler & Fine-Grained UClamp (fixes Activity/SystemUI transitions)
CONFIG_SCHED_WALT=y
CONFIG_UCLAMP_TASK=y
CONFIG_UCLAMP_TASK_GROUP=y
CONFIG_UCLAMP_BUCKETS_COUNT=20
# CONFIG_FAIR_GROUP_SCHED is not set
# CONFIG_SCHED_TUNE is not set

# 2. Fast eMMC 5.1 I/O Schedulers (eliminate slow bfq overhead)
CONFIG_MQ_IOSCHED_DEADLINE=y
CONFIG_MQ_IOSCHED_KYBER=y
CONFIG_DEFAULT_IOSCHED="mq-deadline"

# 3. Hardware Thermal Protection (CRITICAL for 2.2 GHz OC safety)
CONFIG_QTI_THERMAL_LIMITS_DCVS=y

# 4. ZRAM & Memory Responsiveness on 4 GB RAM
CONFIG_CRYPTO_LZ4=y
CONFIG_CRYPTO_LZ4HC=y
CONFIG_ZRAM_DEF_COMP_LZ4=y
# CONFIG_KSM is not set
CONFIG_LRU_GEN=y
CONFIG_LRU_GEN_ENABLED=y
CONFIG_PSI=y

# 5. Idle, F2FS & Kryo 260 Errata
CONFIG_CPU_IDLE_GOV_TEO=y
CONFIG_F2FS_FS_LZ4=y
CONFIG_F2FS_UNFAIR_RWSEM=y
CONFIG_ARM64_ERRATUM_843419=y
```

### D. Targeted Kernel Driver & Memory Backports (`kernel/`, `drivers/`, `mm/`, `fs/`)
- **`drivers/gpu/msm/` (`KGSL`):** Set KGSL worker thread priority (`6`), use `kmem_cache` pool for draw objects, disable `kgsl` snapshot crash dump by default, and preserve strict `ioctl` payload bounds checking.
- **`mm/` (`MGLRU` + Reclaim):** Ensure upstream MGLRU fixes (`fix div-by-zero in vmpressure_calc_level()`, `fix underprotected page cache`, `Fix can_swap in lru_gen_look_around()`, `Avoid race in inc_min_seq()`). Increase `vm.watermark_scale_factor` default above `1` (e.g., `32`) so `kswapd` reclaims early before UI stalls.
- **`drivers/cpuidle/governors/teo.c`:** Keep `TEO` and backport `util-awareness` (`util_threshold`) so active UI threads stay off deep `C2` idle states during frame bursts.
- **`fs/f2fs/`:** Demote F2FS GC thread to idle scheduler class (`SCHED_IDLE` / `IOPRIO_CLASS_IDLE`) and include upstream `i_xattr_sem` deadlock, sysfs OOB, and `compress` UAF fixes.
- **Cmdline Hygiene (`BoardConfig.mk`):** Keep **`overclock.cpu=1 overclock.gpu=1 zram.resize=2`** and remove dead **`lpm_levels.sleep_disabled=1`**.

---

## 4. Paired ROM-Side Requirements (Must Ship Together with the Kernel)

Already detailed in `VoltageOS-tulip-v7-Developer-Report.zip`, summarized here so the coding AI fixes everything in one cohesive `v8` build:
1. **Thermal Control (Mandatory for `2.2 GHz` OC):** Replace the empty `84`-byte `/vendor/etc/thermal-engine.conf` stub with a valid `tulip` sensor config (`tsens_tz_sensor1..12` + `quiet_therm`) AND wire **`android.hardware.thermal` HAL + VINTF XML** (prevents `80.6°C` unthrottled heat soak).
2. **eMMC & `schedutil` (`init.qcom.power.rc`):** Change `mmcblk0` from `bfq` + `nr_requests 256` to **`mq-deadline`** (`nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0`), keeping `schedutil` `up_rate_limit_us 0` / `down_rate_limit_us 20000` on `cpu0` and `cpu4`.
3. **Settings Submenu Transition Stall (`25.79%` jank) & Cleanliness:** Purge all remaining `21` `*__voltage_whyred*` overlays from `/product/overlay/`, add `def_animator_duration_scale` (`50%`) to `TulipSettingsProviderOverlay`, and precompile (`speed-profile`) `org.lineageos.aperture` alongside `SystemUI`/`Settings`/`Launcher3`.
