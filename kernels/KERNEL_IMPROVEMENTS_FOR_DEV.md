# Kernel Engineering Improvements Request (`tulip` / SDM636 — Next Build After `SanKernel 1.2.1`)

**Target Device:** Xiaomi Redmi Note 6 Pro (`tulip`, Snapdragon 636 `SDM636`, 4 GB RAM, Adreno 509 GPU, eMMC `mmcblk0`)  
**Current Baseline Audited (`v7`):** `4.19.325-st21-San-Unofficial-Perf-noroot #2 SMP PREEMPT Tue Dec 1 19:15:38 UTC 2026` (`overclock.cpu=1 overclock.gpu=1 zram.resize=2`)

---

## 1. Keep Everything Already Proven Great in `v7` `SanKernel`

- **Keep `overclock.cpu=1` (`2.208 / 1.843 GHz`) + `overclock.gpu=1` (`630 MHz`) + `zram.resize=2` (`2.00 GB`):**
  - Settings scrolling reached **`0 (0.00%)` janky frames** (`8 ms` 50th, `13 ms` 95th, `15 ms` 99th, `5 ms` GPU across 82 frames).
  - Warm Boot #2 reached **`+41.34 s`** (`adb +28.81 s`), eMMC `256 MB` `fsync` sequential write hit **`145 MB/s`**, and `tulip` fuel gauge works accurately (`Charge counter: 3,492,764` / `Max capacity: 3,953,000`).
  - Compared to `overclock.cpu=2` (`2.457 GHz` `Perf-log` AROMA build), `2.208 GHz` `Perf-noroot` delivered `+6 MB` more `MemTotal` (`3,757,524` vs `3,751,416 kB`), **`46%` lower 60s full-load battery drain** (`-9.0 mAh` vs `-16.6 mAh`), cleaner voltage stability (`4.044 V` vs `3.998 V`), `0` crashes, and `0` `libperfmgr` `core_ctl fd: -1` warnings.

---

## 2. Priority Kernel Improvements for Next Release (`v8`)

> [!NOTE]
> **Verification boundary on `v7`:** Because the current `v7` build is `user` + `-noroot`, live root-only nodes (`/proc/config.gz`, `dmesg`, `/sys/block/mmcblk0/queue/scheduler`, `/sys/block/zram0/comp_algorithm`, `/sys/class/kgsl/kgsl-3d0/*`, `mem_latency/freq_map`) returned `Permission denied` from shell and could not be inspected live. Additionally, **GPU `630 MHz` (`overclock.gpu=1`) stability was NOT verified under a sustained 3D GPU stress load** (only UI rendering and passive thermal rise during 60s CPU load were measured). Items below indicate exact checks to verify/apply in the kernel tree.

| Priority | Subsystem | Specific Change / Check in Kernel Tree | Why It Helps (`tulip` / A17) |
|---|---|---|---|
| **P1** | **Verify & Stabilize GPU `630 MHz` (`overclock.gpu=1`)** | Confirm `gpucc` / Adreno 509 OPP voltage corner (`NOM` / `NOM_PLUS`) & thermal throttling (`gpu-usr`) hold **`630000000` Hz** reliably under sustained 3D GPU load without artifacts, GPU resets, or excessive voltage sag *(and if `630 MHz` proves unstable on weak bins, evaluate `585–588 MHz` at stock `NOM` voltage)*. | `v7` passes `overclock.gpu=1` and sets `GPUMaxFreq = 630000000` in `powerhint_636.json`, but `-noroot` blocks reading `kgsl-3d0/devfreq/*` and no sustained 3D GPU stress test has been run yet. |
| **P1** | **Root Without `-log` Overhead** | Build **`non-log` variant WITH root (`KernelSU` / `BakaSU + SUSFS`)** instead of pairing root only with `-log` debug builds. | Preserves the `+6 MB` RAM gain and clean zero-debug-overhead responsiveness of `v7` while giving testers/users root access (needed to inspect sysfs & tune/profile). |
| **P1** | **DDR / `memlat` Scaling Above `1804 MHz`** | Inspect `qcom,core-dev-table` under `cpu4_cpu_ddr_latmon` (`arch/arm64/boot/dts/vendor/qcom/sdm660.dtsi`): verify `1958 / 2150 / 2208 MHz` Big-cluster OPPs map cleanly up to peak DDR bandwidth (`~6881`) instead of capping at `1804 MHz`. | On `v7`, Settings scrolling is `0.00%` jank, but **Settings submenu transitions still hit `25.79%` jank (`300–550 ms` spikes, `18` frames in `GPU 4950 ms`)**. Eliminating DDR bus starvation during Activity bursts directly cuts frame stalls. |
| **P1** | **Hardware Thermal Protection (`LMh DCVS`) + DTS Thermal** | Verify `CONFIG_QTI_THERMAL_LIMITS_DCVS=y` (`lmh_dcvs0/1`) and `sdm660-thermal.dtsi` cooling maps are enabled alongside a real ROM `thermal-engine.conf` + `Thermal HAL`. | Current 60s `2.208 GHz` stress test climbs to **`80.6°C` (`cpu-1-3-usr`) / `78.4°C` (`gpu-usr`)** with **zero throttling** when paired with the empty `84`-byte ROM stub. |
| **P1** | **eMMC I/O Scheduler (`mq-deadline` / `kyber`)** | Ensure `CONFIG_MQ_IOSCHED_DEADLINE=y` (and optionally `CONFIG_MQ_IOSCHED_KYBER=y`) and set **`mq-deadline`** as default for `mmcblk0` instead of `bfq`; combine with ROM `nr_requests 64`, `read_ahead_kb 512`, `rq_affinity 2`, `iostats 0`. | `v7` `init.qcom.power.rc` currently forces `bfq` + `nr_requests 256` on `mmcblk0`. Earlier live benchmarks on `tulip` showed `mq-deadline` achieves the best **`64–68 ms`** `512x4K fsync` latency (vs `82 ms` on `kyber`) while `kyber` hits **`~174 MB/s`** sequential read. |
| **P2** | **ZRAM Compression & Memory (`lz4`, no `KSM`, `MGLRU`)** | Include **`CONFIG_CRYPTO_LZ4=y`** (`lz4` available alongside `zstd`; test `lz4` default for lower Kryo 260 CPU cost), disable **`CONFIG_KSM`** if enabled, verify upstream **`MGLRU`** fixes (`vmpressure_calc_level` div-by-zero, `inc_min_seq` race), and ensure `vm.watermark_scale_factor` is not stuck at `1`. | Reduces CPU jitter/micro-stutters under 4 GB memory pressure during heavy Activity launches and app switching. |
| **P2** | **Scheduler, `uclamp` & `TEO` UI Responsiveness** | 1) Verify `CONFIG_SCHED_WALT=y` + **`CONFIG_UCLAMP_BUCKETS_COUNT=20`** (`# CONFIG_FAIR_GROUP_SCHED`, `# CONFIG_SCHED_TUNE`) + `60 Hz`-aligned `ravg_window`.<br>2) Check `TEO` cpuidle (`CONFIG_CPU_IDLE_GOV_TEO=y`) with `util-awareness` backport so active UI threads do not fall into deep `C2` idle mid-transition.<br>3) Avoid unnecessary single-task upward migration bloat on Big cores when idle while keeping `up_rate_limit_us=0` / `down_rate_limit_us=20000`. | Targets the remaining `14.29%` `SystemUI` shade jank and helps stabilize Activity transition frame pacing. |
| **P2** | **Adreno `KGSL` Driver Latency Patches** | Verify/cherry-pick proven `SouthWest-NG` / `LineageOS` `kgsl` improvements: worker thread priority boost (`6`), `kmem_cache` pool for draw objects, disable `kgsl` snapshot crash dump by default, and keep strict `ioctl` bounds checking. | Lowers GPU submit/fence stalls on Adreno 509 (`GPU 4950 ms` bucket observed during `Settings` fragment/window transitions). |
| **P3** | **F2FS Stability Patches & Cmdline Cleanup** | Verify `F2FS_FS_LZ4=y`, `F2FS_UNFAIR_RWSEM=y`, GC thread idle ioprio, upstream `f2fs` deadlock/UAF fixes, check `CONFIG_ARM64_ERRATUM_843419=y` (`MIDR 0x51af8014`), and drop dead `lpm_levels.sleep_disabled=1` from `BOARD_KERNEL_CMDLINE`. | Prevents `f2fs` lock contention during background GC and keeps Deep Sleep clean without dead boot parameters. |

---

## 3. Post-Build Verification Commands (Once Rooted Non-Log Build Is Ready)

```sh
# 1. Confirm frequencies, DDR memlat ceiling, and thermal nodes
cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies
cat /sys/devices/system/cpu/cpufreq/policy4/scaling_available_frequencies
cat /sys/class/kgsl/kgsl-3d0/gpu_available_frequencies
cat /sys/class/kgsl/kgsl-3d0/devfreq/max_freq
cat /sys/class/devfreq/soc:qcom,cpu4-cpu-ddr-lat/mem_latency/freq_map 2>/dev/null

# 2. Confirm ZRAM algorithm, KSM disabled, eMMC queue, and hardware LMh DCVS
cat /sys/block/zram0/comp_algorithm
cat /sys/kernel/mm/ksm/run 2>/dev/null
cat /sys/block/mmcblk0/queue/scheduler
cat /sys/block/mmcblk0/queue/nr_requests
cat /sys/block/mmcblk0/queue/read_ahead_kb
ls /sys/devices/platform/soc/*lmh* 2>/dev/null

# 3. Re-measure Settings submenu transition jank & SystemUI shade (goal: <10% jank, GPU 4950ms = 0)
dumpsys gfxinfo com.android.settings reset
# Navigate into 3-4 Settings submenus, then:
dumpsys gfxinfo com.android.settings | grep -E "Total frames|Janky|percentile|Slow|GPU HISTOGRAM"
```
