#!/system/bin/sh
MODE="${1:-boot}"

apply_tuning() {
  MALI=/sys/devices/platform/10300000.mali
  for _i in 1 2 3 4 5 6 7 8 9 10; do
    [ -w "$MALI/dvfs_governor" ] && break
    sleep 1
  done

  [ -w "$MALI/polling_speed" ] && echo 12 > "$MALI/polling_speed" 2>/dev/null
  [ -w "$MALI/dvfs_period" ] && echo 20 > "$MALI/dvfs_period" 2>/dev/null
  [ -w "$MALI/highspeed_clock" ] && echo 754000 > "$MALI/highspeed_clock" 2>/dev/null
  [ -w "$MALI/highspeed_load" ] && echo 50 > "$MALI/highspeed_load" 2>/dev/null
  [ -w "$MALI/dvfs_governor" ] && echo 4 > "$MALI/dvfs_governor" 2>/dev/null

  # Give SystemUI + SurfaceFlinger (cpu:/foreground) a gentle uclamp floor
  [ -w /dev/cpuctl/foreground/cpu.uclamp.latency_sensitive ] && echo 1 > /dev/cpuctl/foreground/cpu.uclamp.latency_sensitive 2>/dev/null
  [ -w /dev/cpuctl/foreground/cpu.uclamp.min ] && echo 10 > /dev/cpuctl/foreground/cpu.uclamp.min 2>/dev/null

  # Tighter 1ms schedutil rate limit for 120Hz frame budgets
  for p in 0 4; do
    rl="/sys/devices/system/cpu/cpufreq/policy${p}/schedutil/rate_limit_us"
    [ -w "$rl" ] && echo 1000 > "$rl" 2>/dev/null
  done
}

if [ "$MODE" = "--now" ]; then
  apply_tuning
else
  (
    t=0
    while [ "$(getprop sys.boot_completed)" != "1" ] && [ "$t" -lt 120 ]; do
      sleep 2; t=$((t + 2))
    done
    sleep 3
    apply_tuning
  ) </dev/null >/dev/null 2>&1 &
fi
