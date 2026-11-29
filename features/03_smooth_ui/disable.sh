#!/system/bin/sh
MALI=/sys/devices/platform/10300000.mali
[ -w "$MALI/dvfs_governor" ] && echo 1 > "$MALI/dvfs_governor" 2>/dev/null
[ -w "$MALI/polling_speed" ] && echo 30 > "$MALI/polling_speed" 2>/dev/null
[ -w "$MALI/highspeed_clock" ] && echo 650000 > "$MALI/highspeed_clock" 2>/dev/null
[ -w "$MALI/highspeed_load" ] && echo 94 > "$MALI/highspeed_load" 2>/dev/null

[ -w /dev/cpuctl/foreground/cpu.uclamp.latency_sensitive ] && echo 0 > /dev/cpuctl/foreground/cpu.uclamp.latency_sensitive 2>/dev/null
[ -w /dev/cpuctl/foreground/cpu.uclamp.min ] && echo 0 > /dev/cpuctl/foreground/cpu.uclamp.min 2>/dev/null

[ -w /sys/devices/system/cpu/cpufreq/policy0/schedutil/rate_limit_us ] && echo 5000 > /sys/devices/system/cpu/cpufreq/policy0/schedutil/rate_limit_us 2>/dev/null
[ -w /sys/devices/system/cpu/cpufreq/policy4/schedutil/rate_limit_us ] && echo 2000 > /sys/devices/system/cpu/cpufreq/policy4/schedutil/rate_limit_us 2>/dev/null
exit 0
