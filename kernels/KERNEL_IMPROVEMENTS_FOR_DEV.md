# Engineering Specification: `SanKernel 1.2.1` & `VoltageOS v8` (`tulip` / `SDM636`)

**Target Device:** Xiaomi Redmi Note 6 Pro (`tulip` Global)  
**Hardware Reference ID:** `soc_id=345`, `pwrcl/perfcl speedbin 3 / pvs_ver 0`, `MIDR_EL1: cpu0=0x51af8014, cpu4=0x51af8002`, `Adreno 509 (chipid=0x05000900)`, `eMMC hC8aP>`  
**Tested Baseline:** `VoltageOS-6.0-tulip-PORT-v7.zip` (`4.19.325-st21-San-Unofficial-Perf-noroot #2 SMP PREEMPT Tue Dec 1 19:15:38 UTC 2026`, physical unit `6357460b`)

> [!IMPORTANT]
> **Testing & Source Workflow Note:** Since target hardware is not available on the build host, apply all device tree (`DTS`), `defconfig`, `PowerHAL`, and `init.*.rc` changes directly in source according to the empirical telemetry below. Hardware verification (full `logcat`, `gfxinfo`, storage I/O, and thermal stress testing) will be executed on physical device `6357460b` once the next `v8` build is published.

---

## 1. Verified `v7` Baseline (`2.2 GHz` `Perf-noroot`) — Metrics to Preserve

| Metric / Subsystem | Measured `v7` Result (`overclock.cpu=1 gpu=1 zram.resize=2`) | Status |
|---|---|---|
| **CPU / GPU / ZRAM Targets** | `2.208 GHz` Big / `1.843 GHz` Little, GPU OC flag active, `2.00 GB` ZRAM | Stable |
| **`Settings` List Scroll (`anim=0`, `blur_off`)** | **`0 (0.00%)` jank**, `8 ms` p50, `13 ms` p95, `15 ms` p99, `5 ms` GPU (`81/82` frames) | Reference |
| **`SystemUI` Shade (`anim=0.5`, `blur_off`)** | **`14.29%` jank**, `18 ms` p50, `0` Missed Vsync | Improved |
| **Warm Boot (`Boot #2`)** | **`+41.34 s`** (`adb +28.81 s`), `0` crashes, `0` `fd: -1` PowerHAL warnings, `0` `ThermalEngine` errors | Reference |
| **eMMC `256 MB` Seq Write (`fsync`)** | **`145 MB/s`** | Reference |
| **Fuel Gauge & Memory (`MemTotal`)** | `Charge counter: 3,492,764` / `Max: 3,953,000`; `3,757,524 kB` (`+6 MB` vs `-log` `3,751,416 kB`) | Improved |
| **60s Stress Power Draw & Voltage** | **`-9.0 mAh`** (`-46%` lower drain vs `2.457 GHz` `-16.6 mAh`), voltage `4.044 V` vs `3.998 V` | Stable |

---

## 2. Priority 1 Requirements — Root, GPU Validation, Bus Scaling & Thermals

### 2.1. Enable Built-In Root Without `-log` Debug Overhead
- **Problem:** `v5`, `v6`, and `v7` all shipped as `user` (`ro.debuggable=0`) without `su`, returning `Permission denied` on `/sys/class/kgsl/kgsl-3d0/*`, `/sys/block/mmcblk0/queue/*`, `/sys/block/zram0/comp_algorithm`, and `/proc/config.gz`, while flashing the AROMA `-log` kernel reduces available `MemTotal` by `~6 MB` (`3,751,416` vs `3,757,524 kB`) and adds logging overhead.
- **Requirement:**
  1. Keep the ROM build flavor as **`voltage_tulip-user`** (`SELinux Enforcing`) so Play Integrity / SafetyNet behavior is preserved.
  2. Compile **`SanKernel 1.2.1`** using the `non-log` configuration **with built-in root (`CONFIG_KSU=y` / `BakaSU` / `KernelSU-Next` + `CONFIG_KSU_SUSFS=y`)**, keeping verbose debug tracers disabled:
     ```kconfig
     # Enable native kernel-level root without -log debug overhead
     CONFIG_KSU=y
     CONFIG_KSU_SUSFS=y

     # Keep release tracing overhead disabled
     # CONFIG_FTRACE is not set
     # CONFIG_KSU_SUSFS_ENABLE_LOG is not set
     # CONFIG_FUNCTION_TRACER is not set
     # CONFIG_DEBUG_FS is not set  # (disable only if unused by vendor scripts)
     ```

### 2.2. Verify & Stabilize Adreno 509 GPU `630 MHz` (`overclock.gpu=1`) in Source
- **Scope / Risk:** Because `-noroot` blocks reading `kgsl-3d0` sysfs and no sustained 3D GPU load test has been executed on `v7`, `630 MHz` voltage and bus stability must be verified directly in source before shipping.
- **Files to Audit:** `arch/arm64/boot/dts/vendor/qcom/sdm660-gpu.dtsi` and `drivers/clk/qcom/gpucc-sdm660.c`.
- **Requirements:**
  1. Confirm the `Adreno 509` OPP table (`qcom,chipid = <0x05000900>`, `qcom,gpu-pwrlevels-5`, `qcom,speed-bin = <90>`) patched by `overclock.gpu=1` pairs `qcom,gpu-freq = <630000000>` with:
     - a matching **`gfx_vreg_corner` / CPR** voltage rail (e.g., `NOM_PLUS` — never under-volted at a low `SVS` corner),
     - matching **`qcom,bus-freq` / `qcom,bus-min` / `qcom,bus-max`** entries for peak DDR/BIMC bandwidth,
     - the **`160000000` Hz** (`160 MHz`) idle floor retained as the lowest active bin.
  2. **Fallback Condition:** If `gpucc-sdm660.c` PLL/corner tables do not cleanly cover `~630–647 MHz` stability across bins, step down the top bin to verified **`585000000` Hz** (`NOM`, `bus-freq=<12> bus-min=<11> bus-max=<12>`) + **`465000000` Hz** (`SVS_L1`) and align `GPUMaxFreq` in `/vendor/etc/powerhint_636.json`.

### 2.3. Extend `memlat` DDR Bus Table Above `1804 MHz` (`sdm660.dtsi`)
- **Problem:** While Settings list scrolling runs at `0.00%` jank, **Settings submenu Activity transitions still show `25.79%` jank (`300–550 ms` spikes, `18` frames hitting `GPU 4950 ms`)**.
- **Files to Audit:** `arch/arm64/boot/dts/vendor/qcom/sdm660.dtsi` (`soc:qcom,cpu4-cpu-ddr-lat` / `cpu4_cpu_ddr_latmon`), `sdm660-regulator.dtsi` (`apc1_perfcl_vreg`).
- **Requirements:**
  1. Extend `qcom,core-dev-table` on `cpu4_cpu_ddr_latmon` past `1804800 -> 5161` so Big-cluster frequencies **`1958400`**, **`2150400`**, and **`2208000` kHz** scale DDR bandwidth smoothly up to **`6881`**.
  2. Confirm `qcom,perfcl-speedbin3-v0` and `apc1_perfcl_vreg` (`qcom,corner-frequencies`) supply full stock CPRh voltages across `1.96–2.21 GHz` without global undervolting on upper OPPs.

### 2.4. Hardware Thermal Protection (`LMh DCVS` + Cooling Maps)
> [!WARNING]
> **Thermal Risk:** On `v7`, 60 seconds of full load at `2.208 GHz` heats `cpu-1-3-usr` to **`80.6°C`** (`gpu-usr 78.4°C`) with **zero frequency throttling** due to the missing `Thermal HAL` and empty `84`-byte ROM `/vendor/etc/thermal-engine.conf`.

- **Requirements:** Verify **`CONFIG_QTI_THERMAL_LIMITS_DCVS=y`** (`lmh_dcvs0/1`) and `sdm660-thermal.dtsi` cooling bindings are active in the kernel so hardware current/thermal limiting protects silicon in tandem with ROM-level thermal control.

---

## 3. Kernel `defconfig` & Subsystem Tuning (`4.19` SDM636)

### 3.1. Target `defconfig` Options

```kconfig
# CPU Scheduler & Fine-Grained UClamp (reduces Activity / SystemUI transition stalls)
CONFIG_SCHED_WALT=y
CONFIG_UCLAMP_TASK=y
CONFIG_UCLAMP_TASK_GROUP=y
CONFIG_UCLAMP_BUCKETS_COUNT=20
# CONFIG_FAIR_GROUP_SCHED is not set
# CONFIG_SCHED_TUNE is not set

# eMMC 5.1 I/O Schedulers (replaces slow bfq default)
CONFIG_MQ_IOSCHED_DEADLINE=y
CONFIG_MQ_IOSCHED_KYBER=y
CONFIG_DEFAULT_IOSCHED="mq-deadline"

# Hardware Thermal Protection
CONFIG_QTI_THERMAL_LIMITS_DCVS=y

# ZRAM & Memory Management on 4 GB RAM
CONFIG_CRYPTO_LZ4=y
CONFIG_CRYPTO_LZ4HC=y
CONFIG_ZRAM_DEF_COMP_LZ4=y
# CONFIG_KSM is not set
CONFIG_LRU_GEN=y
CONFIG_LRU_GEN_ENABLED=y
CONFIG_PSI=y

# CPU Idle, F2FS & Silicon Errata
CONFIG_CPU_IDLE_GOV_TEO=y
CONFIG_F2FS_FS_LZ4=y
CONFIG_F2FS_UNFAIR_RWSEM=y
CONFIG_ARM64_ERRATUM_843419=y
```

### 3.2. Subsystem Driver & Memory Patches

| Subsystem | Source Path | Required Change / Backport | Technical Rationale |
|---|---|---|---|
| **Adreno `KGSL`** | `drivers/gpu/msm/` | Worker thread priority `6`, `kmem_cache` pool for draw objects, disable `kgsl` snapshot crash dump by default, strict `ioctl` payload bounds checking. | Lowers GPU submit/fence stalls on Adreno 509 (`GPU 4950 ms` transition bucket). |
| **Memory (`MGLRU`)** | `mm/` | Backport `fix div-by-zero in vmpressure_calc_level()`, `fix underprotected page cache`, `Fix can_swap in lru_gen_look_around()`, `Avoid race in inc_min_seq()`; raise `vm.watermark_scale_factor` default above `1` (target `32`). | Prevents late `kswapd` wakeups and background CoW/KSM micro-stutters on 4 GB RAM. |
| **CPU Idle (`TEO`)** | `drivers/cpuidle/governors/teo.c` | Keep `TEO` and backport `util-awareness` (`util_threshold`). | Prevents active UI threads from dropping into deep `C2` idle mid-transition. |
| **`WALT` Window** | `kernel/sched/` | Align `ravg_window` to `60 Hz` while retaining `schedutil` `up_rate_limit_us=0` / `down_rate_limit_us=20000`. | Eliminates short-burst frame drop regressions on Activity switches. |
| **`F2FS`** | `fs/f2fs/` | Demote F2FS GC thread (`SCHED_IDLE` / `IOPRIO_CLASS_IDLE`); include upstream `i_xattr_sem` deadlock, sysfs OOB, and `compress` UAF fixes. | Prevents background GC I/O contention without compromising data integrity (`strict` vs `nobarrier`). |
| **Kernel Cmdline** | `BoardConfig.mk` | Keep `overclock.cpu=1 overclock.gpu=1 zram.resize=2`; remove dead `lpm_levels.sleep_disabled=1`. | Removes dead cmdline parameter and preserves clean Deep Sleep handling. |

---

## 4. Paired ROM-Side Requirements (`v8` Release)

Full diagnostics and logs are archived in `VoltageOS-tulip-v7-Developer-Report.zip`. Coordinate the following ROM changes with the kernel release above:

1. **Thermal HAL & Active Config (Mandatory for `2.2 GHz` OC):** Replace the empty `84`-byte `/vendor/etc/thermal-engine.conf` stub with a valid `tulip` sensor profile (`tsens_tz_sensor1..12` + `quiet_therm`) and include **`android.hardware.thermal` HAL + VINTF XML**.
2. **eMMC Queue & `schedutil` (`/vendor/etc/init/hw/init.qcom.power.rc`):** Switch `mmcblk0` from `bfq` + `nr_requests 256` to **`mq-deadline`** (`~64–68 ms` `4K fsync` vs `82 ms` on `kyber`; or `kyber` if prioritizing `~174 MB/s` sequential read), set `nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0`, and retain `schedutil` `up_rate_limit_us 0` / `down_rate_limit_us 20000` on `cpu0` and `cpu4`.
3. **UI Transition Jank & Build Hygiene:**
   - Remove the remaining `21` `*__voltage_whyred*` product overlays from `/product/overlay/`.
   - Add `def_animator_duration_scale` (`50%`) to `TulipSettingsProviderOverlay` alongside window/transition scales.
   - Precompile (`speed-profile`) `org.lineageos.aperture` (`WITH_DEXPREOPT`) alongside `SystemUI`, `Settings`, and `Launcher3QuickStep`.
