#!/system/bin/sh
#
# autosleep.sh - turn the screen off 30 seconds after vehicle power is lost.
#
# WHY
#   Open Headunit holds a "keep screen on" lock while it is in front, so
#   Android's normal screen timeout never fires. Without this script the
#   screen stays lit (and the tablet never sleeps) after the ignition is off.
#
# WHAT IT DOES
#   - Does nothing while AC power is present (Android's "Stay awake"
#     developer option keeps the screen on while charging).
#   - When AC power drops, counts seconds since the last touch.
#   - After 30 s with no touch, sends the SLEEP key (keyevent 223).
#     Any touch restarts the count.
#   Waking up again is not handled here: the kernel wakes the tablet when
#   power returns on the Y-cable.
#
# REQUIRES
#   - Root (Magisk). Install to /data/adb/service.d/ and chmod 755;
#     Magisk runs everything in that folder at each boot.
#   - The patched kernel, so that Y-cable power shows up as "ac" online.
#
# NOTE
#   The 5-second polling does not keep the tablet awake: the script is
#   frozen along with everything else while the tablet is in deep sleep.

AC=/sys/class/power_supply/ac/online   # 1 = charger present, 0 = not
IDLE_LIMIT=30                          # seconds without touch before sleep
POLL=5                                 # seconds between checks

# Timestamp of the last user activity (changes only on a real touch/key).
act() { dumpsys power | sed -n 's/.*mLastUserActivityTime=\([0-9]*\).*/\1/p'; }

while true; do
  if [ "$(cat $AC)" = "0" ]; then
    last=$(act); idle=0
    while [ "$(cat $AC)" = "0" ]; do
      sleep $POLL
      now=$(act)
      if [ "$now" != "$last" ]; then
        last=$now; idle=0              # touched: restart the count
      else
        idle=$((idle+POLL))
      fi
      if [ $idle -ge $IDLE_LIMIT ] && dumpsys power | grep -q "mWakefulness=Awake"; then
        input keyevent 223             # KEYCODE_SLEEP
        idle=0
      fi
    done
  fi
  sleep $POLL
done
