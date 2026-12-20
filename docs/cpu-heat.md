# CPU temperature tuning (2026-12-20)

**Board:** A733, 6x Cortex-A55 (cpu0-5, max 1.794 GHz) + 2x Cortex-A76 (cpu6-7, max 2.002 GHz). Governor `schedutil`. The case fan is always on; there is no PWM/hwmon fan control in software.

**Problem:** during Immich jobs (server ~350 % + machine learning ~260 % CPU) the CPU reached **85-87 °C**.

**Fix:** in Immich's `docker-compose.override.yml`:

```yaml
services:
  immich-server:
    cpus: 2
    cpuset: "0-5"        # little cores only
  immich-machine-learning:
    cpus: 1.5
    cpuset: "0-5"
```

**Result:** **65-66 °C** under the same load. Jobs take a bit longer, which doesn't matter for background photo processing.

Earlier, on 2026-12-15, the board had rebooted itself during a big photo upload: a system-wide out-of-memory. A 2 GB swap file on the NVMe and container memory limits fixed that.

Further options (not applied): Immich job concurrency 1, a cpufreq `MAX_SPEED` cap.
