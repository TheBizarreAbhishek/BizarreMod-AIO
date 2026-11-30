#!/system/bin/sh
umount -l /system/bin/surfaceflinger 2>/dev/null
umount -l /system/lib64/libgui.so 2>/dev/null
umount -l /system/lib64/libandroid_runtime.so 2>/dev/null
umount -l /dev/bizarreblur 2>/dev/null
rmdir /dev/bizarreblur 2>/dev/null
