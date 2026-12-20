#!/bin/sh
# Robust diagnostic + firmware dump payload for YI/MStar SD factory trigger.
# Finds the SD mount point itself, logs progress, and dumps MTD partitions.

SD=""

# 1) Look for an already mounted vfat/fat filesystem in /proc/mounts.
if [ -r /proc/mounts ]; then
  SD=$(awk '$3=="vfat" || $3=="fat" || $3=="msdos" {print $2; exit}' /proc/mounts)
fi

# 2) Prefer a mount that already contains our Factory folder.
for d in /tmp/sd /mnt /mnt/sd /media /media/sd /sd /data /tmp; do
  if [ -d "$d/Factory" ]; then
    SD="$d"
    break
  fi
done

# 3) If still unknown, try to mount the card ourselves.
if [ -z "$SD" ]; then
  mkdir -p /tmp/sd
  if [ -e /dev/mmcblk0p1 ]; then
    mount -t vfat /dev/mmcblk0p1 /tmp/sd 2>/dev/null && SD=/tmp/sd
  fi
  if [ -z "$SD" ] && [ -e /dev/mmcblk0 ]; then
    mount -t vfat /dev/mmcblk0 /tmp/sd 2>/dev/null && SD=/tmp/sd
  fi
fi

# 4) Last resort: write to /tmp (lost after reboot, but still proves execution
#    if the camera is left powered).
if [ -z "$SD" ]; then
  SD=/tmp
fi

if [ -d "$SD/Factory" ]; then
  OUT="$SD/Factory"
else
  OUT="$SD"
fi

progress() {
  echo "$1" >> "$OUT/progress.txt" 2>/dev/null
}

progress "=== payload started $(date) ==="
progress "SD=$SD OUT=$OUT"
progress "id: $(id 2>&1)"
progress "mounts:"
mount >> "$OUT/progress.txt" 2>&1
progress "--- /dev/mmcblk* ---"
ls -la /dev/mmcblk* >> "$OUT/progress.txt" 2>&1
progress "--- /proc/mtd ---"
cat /proc/mtd >> "$OUT/progress.txt" 2>&1
progress "--- end header ---"

# Full diagnostic snapshot.
{
  echo "=== payload executed ==="
  date
  uname -a
  id
  echo "--- /proc/cmdline ---"
  cat /proc/cmdline
  echo "--- /proc/mtd ---"
  cat /proc/mtd
  echo "--- /proc/partitions ---"
  cat /proc/partitions
  echo "--- mounts ---"
  mount
  echo "--- /etc/fstab ---"
  cat /etc/fstab
  echo "--- /dev/mtd* ---"
  ls -la /dev/mtd* 2>/dev/null
  echo "--- /dev/mtdblock* ---"
  ls -la /dev/mtdblock* 2>/dev/null
  echo "--- /dev/mmcblk* ---"
  ls -la /dev/mmcblk* 2>/dev/null
  echo "--- ps ---"
  ps
} > "$OUT/diag.txt" 2>&1

progress "diag.txt written"

# Copy important system files for offline analysis.
mkdir -p "$OUT/files"
for f in \
  /home/homever \
  /home/app/init.sh \
  /home/app/script/update.sh \
  /home/app/script/mount_sd.sh \
  /home/app/script/default.script \
  /home/app/script/factory_test.sh \
  /home/base/tools/extpkg.sh \
  /etc/init.d/rcS \
  /etc/profile \
  /etc/fstab \
  /etc/jffs2/yi.conf \
  /etc/jffs2/anyka_cfg.ini
do
  if [ -f "$f" ]; then
    dest="$OUT/files/$(echo "$f" | tr '/' '_')"
    cp "$f" "$dest" 2>>"$OUT/progress.txt"
    progress "copied $f"
  fi
done

# Dump every MTD partition.
n=0
while [ $n -lt 8 ]; do
  if [ -e /dev/mtdblock${n} ]; then
    progress "dumping mtdblock${n}"
    dd if=/dev/mtdblock${n} of="$OUT/mtd${n}.bin" bs=4096 2>>"$OUT/progress.txt"
  elif [ -e /dev/mtd${n}ro ]; then
    progress "dumping mtd${n}ro"
    dd if=/dev/mtd${n}ro of="$OUT/mtd${n}.bin" bs=4096 2>>"$OUT/progress.txt"
  elif [ -e /dev/mtd${n} ]; then
    progress "dumping mtd${n}"
    dd if=/dev/mtd${n} of="$OUT/mtd${n}.bin" bs=4096 2>>"$OUT/progress.txt"
  fi
  n=$((n + 1))
done

progress "=== done $(date) ==="
sync

# Prevent a trigger loop on the next boot, then reboot.
if [ -d "$SD/Factory" ]; then
  mv "$SD/Factory" "$SD/Factory.done" 2>/dev/null
fi
sync
reboot -f 2>/dev/null
