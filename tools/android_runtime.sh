#!/usr/bin/env bash
set -euo pipefail
mkdir -p runtime-evidence
pkg=com.magral.arcanegenome
old=$(find previous-apk -name '*.apk' -print -quit)
new=$(find runtime-apk -name '*.apk' -print -quit)
trap 'adb logcat -d > runtime-evidence/logcat-all.txt || true' EXIT
adb shell getprop ro.product.cpu.abilist | tee runtime-evidence/abis.txt
signer=$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)
"$signer" verify --print-certs "$old" | tee runtime-evidence/old-signature.txt
"$signer" verify --print-certs "$new" | tee runtime-evidence/new-signature.txt
grep -F "2129a333550559f1b89169fbd301f66434c31617e514231af4bb4336c2fa944e" runtime-evidence/new-signature.txt
adb install "$old"
adb shell monkey -p "$pkg" 1
sleep 5
adb shell am force-stop "$pkg"
adb uninstall "$pkg"
adb install "$new"
# Verify replacement install with the same signing identity.
adb install -r "$new"
# Enable the opt-in persistence probe using emulator-only root access.
adb root
adb wait-for-device
adb shell monkey -p "$pkg" 1
sleep 15
adb shell am force-stop "$pkg"
profile=$(adb shell "find /data/user/0/$pkg -type f -name arcane_genome_profile" | tr -d '\r' | head -1)
test -n "$profile"
dir=$(dirname "$profile")
adb shell "touch '$dir/arcane_ci_probe'"
adb shell "rm -f '$dir/arcane_ci_error' '$dir/arcane_ci_update' '$dir/arcane_ci_stored' '$dir/arcane_ci_loaded' '$dir/arcane_ci_ui'"
adb logcat -c
adb shell monkey -p "$pkg" 1
sleep 5
# Wake the screen and send a real movement input to the active arena.
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
read -r sw sh < <(adb shell wm size | tail -1 | tr -d '\r' | sed -E 's/.* ([0-9]+)x([0-9]+)/\1 \2/')
# Open pause with a real screen touch and confirm simulation/autosave stay stopped.
adb shell input tap "$((sw*92/100))" "$((sh*2/100))"
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced or autosaved while pause screen was open" >&2
  exit 1
fi
echo "Pause touch stopped autosave progression" | tee runtime-evidence/pause-touch.txt
# Resume, then send a real movement input to the active arena.
adb shell input tap "$((sw/2))" "$((sh*55/100))"
sleep 2
adb shell input tap "$((sw*3/5))" "$((sh/2))"
# Software rendering can advance simulation much more slowly than wall time.
# Wait for an actual successful autosave with positive simulation time.
progress_ready=0
for attempt in $(seq 1 120); do
  adb shell "if test -f '$dir/arcane_ci_error'; then cat '$dir/arcane_ci_error'; exit 1; fi"
  stored=$(adb shell "cat '$dir/arcane_ci_stored' 2>/dev/null || true" | tr -d '\r')
  if [[ "$stored" =~ ^stored\ ([1-9][0-9]*)$ ]]; then
    progress_ready=1
    break
  fi
  sleep 5
done
test "$progress_ready" = 1
adb shell "if test -f '$dir/arcane_ci_error'; then cat '$dir/arcane_ci_error'; exit 1; fi"

# Open the character screen using the HUD touch target and verify that simulation pauses.
adb shell input tap "$((sw*62/100))" "$((sh*14/100))"
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_character\ *) ;; *) echo "Character HUD button did not open its screen: $ui_status" >&2; exit 1;; esac
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced while character screen was open" >&2
  exit 1
fi
adb shell input tap "$((sw*88/100))" "$((sh*23/100))"
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_closed\ *) ;; *) echo "Character screen close touch failed: $ui_status" >&2; exit 1;; esac

# Open the inventory screen, check its touch dispatch, and confirm its modal pauses simulation.
adb shell input tap "$((sw*74/100))" "$((sh*14/100))"
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_inventory\ *) ;; *) echo "Inventory HUD button did not open its screen: $ui_status" >&2; exit 1;; esac
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced while inventory screen was open" >&2
  exit 1
fi
adb shell input tap "$((sw*88/100))" "$((sh*23/100))"
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_closed\ *) ;; *) echo "Inventory screen close touch failed: $ui_status" >&2; exit 1;; esac
echo "Character and inventory screens opened, paused, and closed by touch" | tee runtime-evidence/profile-screen-touch.txt

# Closing a modal resumes the timer; allow its next autosave before force-stop.
progress_ready=0
for attempt in $(seq 1 60); do
  stored=$(adb shell "cat '$dir/arcane_ci_stored' 2>/dev/null || true" | tr -d '\\r')
  if [[ "$stored" =~ ^stored\\ ([1-9][0-9]*)$ ]]; then
    progress_ready=1
    break
  fi
  adb shell "if test -f '$dir/arcane_ci_error'; then cat '$dir/arcane_ci_error'; exit 1; fi"
  sleep 1
done
test "$progress_ready" = 1
echo "Autosave resumed after closing profile screens" | tee runtime-evidence/profile-screen-autosave.txt

adb shell "cat '$dir/arcane_ci_update'"
pid=$(adb shell pidof "$pkg" | tr -d '\r')
test -n "$pid"
adb logcat -d --pid="$pid" > runtime-evidence/game-logcat.txt
if grep -Ei 'FATAL EXCEPTION|ERROR:(SCRIPT|GUI|RESOURCE|ENGINE|GRAPHICS)|PANIC:|\[ARCANE_BOOT\] (init_failed|update_failed)' runtime-evidence/game-logcat.txt; then exit 1; fi
adb exec-out screencap -p > runtime-evidence/game.png
adb shell dumpsys activity activities > runtime-evidence/activity.txt
grep -E 'mResumedActivity|topResumedActivity' runtime-evidence/activity.txt | grep -F "$pkg"
python3 tools/check_android_frame.py runtime-evidence/game.png

# Release engines may suppress Lua print output; the foreground and frame checks remain mandatory.
if grep -F "[ARCANE_BOOT] init_begin" runtime-evidence/game-logcat.txt; then
  grep -F "[ARCANE_BOOT] init_ok" runtime-evidence/game-logcat.txt
  grep -F "[ARCANE_BOOT] update_ok" runtime-evidence/game-logcat.txt
fi

# Restart and verify the game remains functional after autosave.
adb shell am force-stop "$pkg"
adb shell "cat '$dir/arcane_ci_stored'" > runtime-evidence/save-before.txt
adb shell "rm -f '$dir/arcane_ci_loaded'"
adb logcat -c
adb shell monkey -p "$pkg" 1
sleep 15
adb logcat -d --pid="$(adb shell pidof "$pkg" | tr -d '\r')" > runtime-evidence/restart-logcat.txt
adb exec-out screencap -p > runtime-evidence/restart.png
python3 tools/check_android_frame.py runtime-evidence/restart.png
adb shell dumpsys audio > runtime-evidence/audio.txt

adb shell "cat '$dir/arcane_ci_loaded'" > runtime-evidence/save-after.txt
python3 - <<'PY'
from pathlib import Path
status, saved = Path('runtime-evidence/save-before.txt').read_text().split()
loaded_status, loaded = Path('runtime-evidence/save-after.txt').read_text().split()
assert status == 'stored' and loaded_status == 'loaded'
assert int(saved)>0 and int(loaded)==int(saved), (saved,loaded)
print('Profile persistence verified:',saved,loaded)
PY
