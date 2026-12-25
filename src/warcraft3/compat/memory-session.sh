#!/bin/bash
# Per-launch reserve for the verified 1 GiB R36 profile. Never reconfigure
# an existing firmware swap device. PORTLANDIA_MEMORY=0 disables this policy.
PORTCOMPAT_MEMORY_OWNED=0
PORTCOMPAT_MEMORY_SWAPPINESS=
PORTCOMPAT_MEMORY_CLUSTER=
portcompat_memory_privileged(){
 if [[ $(id -u) == 0 ]];then "$@";elif command -v sudo >/dev/null 2>&1;then sudo -n "$@";else return 1;fi
}
portcompat_memory_set(){
 printf '%s\n' "$2" | portcompat_memory_privileged tee "$1" >/dev/null
}
portcompat_memory_tool(){
 local tool=$1 candidate;shift
 for candidate in "/usr/sbin/$tool" "/sbin/$tool" "/usr/bin/$tool" "/bin/$tool";do
  if [[ -x $candidate ]];then portcompat_memory_privileged "$candidate" "$@";return $?;fi
 done
 for candidate in /usr/bin/busybox /bin/busybox;do
  if [[ -x $candidate ]];then portcompat_memory_privileged "$candidate" "$tool" "$@";return $?;fi
 done
 return 127
}
portcompat_memory_start(){
 local mode=${PORTLANDIA_MEMORY:-auto} total available swap algorithm algorithms
 case $mode in 0|off) echo '[portcompat/memory] reserve disabled by owner';return 0;;auto|1|on) ;;*) return 2;;esac
 total=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
 swap=$(awk '/^SwapTotal:/{print $2}' /proc/meminfo)
 if [[ $mode == auto && ( ${profile:-firmware} != r36 || ${total:-0} -ge 1572864 ) ]];then return 0;fi
 if [[ ${swap:-0} -ge 262144 ]];then echo '[portcompat/memory] using firmware swap without changes';return 0;fi
 exec 12>/tmp/portcompat-memory.lock || return 1
 if command -v flock >/dev/null 2>&1;then flock -n 12 2>/dev/null || { exec 12>&-;return 1; };fi
 if [[ ! -r /sys/block/zram0/disksize || $(cat /sys/block/zram0/disksize) != 0 ]] ||
    grep -q '^/dev/zram0 ' /proc/swaps || grep -q '^/dev/zram0 ' /proc/mounts;then
  echo '[portcompat/memory] no unused zram device; firmware configuration preserved'
  exec 12>&-;return 1
 fi
 algorithms=$(cat /sys/block/zram0/comp_algorithm)
 algorithm=
 for available in lz4 lzo deflate;do
  if grep -qw "$available" <<<"$algorithms";then algorithm=$available;break;fi
 done
 [[ -n $algorithm ]] || { exec 12>&-;return 1; }
 if ! portcompat_memory_set /sys/block/zram0/comp_algorithm "$algorithm" ||
    ! portcompat_memory_set /sys/block/zram0/disksize 805306368 ||
    ! portcompat_memory_tool mkswap /dev/zram0 >/dev/null ||
    ! portcompat_memory_tool swapon -p 100 /dev/zram0;then
  portcompat_memory_set /sys/block/zram0/reset 1 || true
  exec 12>&-;return 1
 fi
 PORTCOMPAT_MEMORY_OWNED=1
 PORTCOMPAT_MEMORY_SWAPPINESS=$(cat /proc/sys/vm/swappiness)
 PORTCOMPAT_MEMORY_CLUSTER=$(cat /proc/sys/vm/page-cluster)
 portcompat_memory_set /proc/sys/vm/swappiness 100 || true
 portcompat_memory_set /proc/sys/vm/page-cluster 0 || true
 echo "[portcompat/memory] 768 MiB logical reserve enabled; compression=$algorithm"
}
portcompat_memory_stop(){
 [[ $PORTCOMPAT_MEMORY_OWNED == 1 ]] || return 0
 if portcompat_memory_tool swapoff /dev/zram0;then
  portcompat_memory_set /sys/block/zram0/reset 1 || true
  echo '[portcompat/memory] session reserve released'
 else
  echo '[portcompat/memory] swapoff deferred by kernel; active reserve preserved'
 fi
 if [[ $(cat /proc/sys/vm/swappiness) == 100 && $PORTCOMPAT_MEMORY_SWAPPINESS =~ ^[0-9]+$ ]];then
  portcompat_memory_set /proc/sys/vm/swappiness "$PORTCOMPAT_MEMORY_SWAPPINESS" || true
 fi
 if [[ $(cat /proc/sys/vm/page-cluster) == 0 && $PORTCOMPAT_MEMORY_CLUSTER =~ ^[0-9]+$ ]];then
  portcompat_memory_set /proc/sys/vm/page-cluster "$PORTCOMPAT_MEMORY_CLUSTER" || true
 fi
 PORTCOMPAT_MEMORY_OWNED=0
 exec 12>&-
}
