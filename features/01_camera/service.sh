#!/system/bin/sh
P=${0%/*}
(
  t=0
  while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2; t=$((t + 2))
    [ "$t" -ge 120 ] && exit 0
  done

  t=0
  while [ "$t" -lt 120 ]; do
    [ -d /data/media/0/Android ] && [ "$(getprop sys.user.0.ce_available)" = "true" ] && break
    sleep 2; t=$((t + 2))
  done

  # NoMount mode: zero mount entries, skip SUSFS mount probe loop
  NM_BIN=""
  if [ -d /data/adb/modules/nomount ] && [ ! -f /data/adb/modules/nomount/disable ]; then
    for _nb in /data/adb/ksu/bin/nm /data/adb/modules/nomount/bin/nm; do
      [ -x "$_nb" ] && "$_nb" version >/dev/null 2>&1 && { NM_BIN="$_nb"; break; }
    done
  fi

  if [ -n "$NM_BIN" ]; then
    if grep -q " /dev/bizarrecam " /proc/1/mountinfo 2>/dev/null || ! "$NM_BIN" rule list 2>/dev/null | grep -q "/vendor/lib64/hw/camera.s5e8835.so"; then
      sh "$P/apply.sh" --live
    fi
    if [ -f "$P/cam_dvfs.sh" ]; then
      for _d in /proc/device-tree/exynos_is*/is_dvfs/table0/rear_single_video_uhd60_m2m; do
        [ -f "$_d" ] && exit 0
      done
      sh "$P/cam_dvfs.sh" </dev/null >/dev/null 2>&1 &
    fi
    exit 0
  fi

  missing_mnt=0
  susfs_mnt=0
  if ! grep -q " /vendor/lib64/hw/camera.s5e8835.so " /proc/1/mountinfo 2>/dev/null && ! grep -q " /vendor/lib64/hw/camera.s5e8835.so " /proc/self/mountinfo; then
    missing_mnt=1
  else
    while read -r mid _ _ _ mp _; do
      case "$mp" in
        /dev/bizarrecam|/system/cameradata/camera-feature.xml|/vendor/etc/media_codecs_c2.xml|/vendor/lib64/hw/camera.s5e8835.so)
          [ "$mid" -ge 2000000000 ] 2>/dev/null && { susfs_mnt=1; break; }
          ;;
      esac
    done < /proc/1/mountinfo 2>/dev/null
  fi

  if [ "$missing_mnt" = "1" ]; then
    sh "$P/apply.sh" --live
  elif [ "$susfs_mnt" = "1" ]; then
    probe_ok=0
    t=0
    while [ "$t" -lt 120 ]; do
      ls /data/media/0/Android >/dev/null 2>&1
      mkdir -p /dev/.bcam_probe 2>/dev/null
      if nsenter -t 1 -m -- mount -t tmpfs tmpfs /dev/.bcam_probe 2>/dev/null; then
        _mid=$(nsenter -t 1 -m -- sh -c 'while read -r mid _ _ _ mp _; do [ "$mp" = "/dev/.bcam_probe" ] && echo "$mid" && break; done < /proc/self/mountinfo')
        nsenter -t 1 -m -- umount -l /dev/.bcam_probe 2>/dev/null
        rmdir /dev/.bcam_probe 2>/dev/null
        if [ -n "$_mid" ] && [ "$_mid" -lt 2000000000 ] 2>/dev/null; then
          probe_ok=1
          break
        fi
      fi
      sleep 2; t=$((t + 2))
    done

    if [ "$probe_ok" = "1" ]; then
      w=0
      while [ "$(getprop service.camera.running)" = "1" ] && [ "$w" -lt 60 ]; do
        sleep 2; w=$((w + 2))
      done
      sh "$P/apply.sh" --live
    fi
  elif [ -f "$P/cam_dvfs.sh" ]; then
    for _d in /proc/device-tree/exynos_is*/is_dvfs/table0/rear_single_video_uhd60_m2m; do
      [ -f "$_d" ] && exit 0
    done
    cp "$P/cam_dvfs.sh" /dev/bizarrecam/cam_dvfs.sh 2>/dev/null
    chmod 755 /dev/bizarrecam/cam_dvfs.sh 2>/dev/null
    sh /dev/bizarrecam/cam_dvfs.sh </dev/null >/dev/null 2>&1 &
  fi
) </dev/null >/dev/null 2>&1 &
