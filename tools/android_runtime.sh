#!/usr/bin/env bash
set -euo pipefail
mkdir -p runtime-evidence
pkg=com.magral.arcanegenome
old=$(find previous-apk -name '*.apk' -print -quit)
new=$(find runtime-apk -name '*.apk' -print -quit)
trap 'adb logcat -d > runtime-evidence/logcat-all.txt || true' EXIT
adb shell getprop ro.product.cpu.abilist | tee runtime-evidence/abis.txt
signer=$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)
if [[ "${ARCANE_TEST_SIGNING:-0}" == 1 ]]; then
  # PRs use a one-run key to exercise Android's upgrade path without release credentials.
  key_dir=$(mktemp -d)
  trap 'rm -rf "$key_dir"; adb logcat -d > runtime-evidence/logcat-all.txt || true' EXIT
  test_password=$(openssl rand -hex 24)
  export ARCANE_TEST_KEY_PASSWORD="$test_password"
  keytool -genkeypair -keystore "$key_dir/test.jks" -alias test -keyalg RSA -keysize 2048 \
    -validity 2 -dname 'CN=Arcane Genome CI' \
    -storepass:env ARCANE_TEST_KEY_PASSWORD -keypass:env ARCANE_TEST_KEY_PASSWORD
  "$signer" sign --ks "$key_dir/test.jks" --ks-pass env:ARCANE_TEST_KEY_PASSWORD \
    --out "$key_dir/previous.apk" "$old"
  "$signer" sign --ks "$key_dir/test.jks" --ks-pass env:ARCANE_TEST_KEY_PASSWORD \
    --out "$key_dir/current.apk" "$new"
  old="$key_dir/previous.apk"
  new="$key_dir/current.apk"
  unset ARCANE_TEST_KEY_PASSWORD test_password
  echo 'PR migration with a temporary test certificate' | tee runtime-evidence/signing-mode.txt
fi
"$signer" verify --print-certs "$old" | tee runtime-evidence/old-signature.txt
"$signer" verify --print-certs "$new" | tee runtime-evidence/new-signature.txt
if [[ "${ARCANE_TEST_SIGNING:-0}" != 1 ]]; then
  grep -F "2129a333550559f1b89169fbd301f66434c31617e514231af4bb4336c2fa944e" runtime-evidence/new-signature.txt
fi
adb install "$old"
adb shell monkey -p "$pkg" 1
sleep 5
adb shell am force-stop "$pkg"
if [[ "${ARCANE_TEST_SIGNING:-0}" == 1 ]]; then
  adb install -r "$new"
else
  adb uninstall "$pkg"
  adb install "$new"
fi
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
adb shell "rm -f '$dir/arcane_ci_error' '$dir/arcane_ci_update' '$dir/arcane_ci_stored' '$dir/arcane_ci_loaded' '$dir/arcane_ci_ui' '$dir/arcane_ci_choice' '$dir/arcane_ci_touch' '$dir/arcane_ci_bounds'"
adb logcat -c
adb shell monkey -p "$pkg" 1
sleep 5
# Wake the screen and send a real movement input to the active arena.
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard
read -r sw sh < <(adb shell wm size | tail -1 | tr -d '\r' | sed -E 's/.* ([0-9]+)x([0-9]+)/\1 \2/')
# Convert reference-canvas GUI coordinates to Android screen pixels, including fit bars.
tap_gui() {
  local gx="$1" gy="$2" tx ty
  read -r tx ty < <(python3 - "$sw" "$sh" "$gx" "$gy" <<'PY'
import sys
sw,sh,gx,gy=map(float,sys.argv[1:])
scale=min(sw/720.0,sh/1280.0)
ox=(sw-720.0*scale)*0.5
oy=(sh-1280.0*scale)*0.5
print(round(ox+gx*scale),round(oy+(1280.0-gy)*scale))
PY
)
  adb shell input tap "$tx" "$ty"
}
clear_level_up_choice() {
  for attempt in $(seq 1 4); do
    adb shell "rm -f '$dir/arcane_ci_choice'"
    tap_gui 360 563
    sleep 0.4
    if ! adb shell "test -f '$dir/arcane_ci_choice'"; then break; fi
  done
}
# Android displays an immersive-mode confirmation on fresh emulators.
# Read the accessibility tree and tap the actual "Got it" button bounds.
prompt_misses=0
for attempt in $(seq 1 8); do
  adb shell uiautomator dump /sdcard/arcane-window.xml >/dev/null 2>&1 || true
  window_xml=$(adb shell cat /sdcard/arcane-window.xml 2>/dev/null | tr -d '\r' || true)
  if [[ "$window_xml" == *"Got it"* ]]; then
    printf '%s' "$window_xml" > runtime-evidence/immersive-confirmation.xml
    bounds=$(printf '%s' "$window_xml" | python3 -c 'import re,sys; s=sys.stdin.read(); n=re.search(r"<node[^>]*text=\"Got it\"[^>]*>",s); m=re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]\"",n.group(0)) if n else None; print(" ".join(m.groups()) if m else "")')
    if [[ -n "$bounds" ]]; then
      read -r x1 y1 x2 y2 <<< "$bounds"
      adb shell input tap "$(((x1+x2)/2))" "$(((y1+y2)/2))"
    else
      adb shell input keyevent KEYCODE_ENTER
    fi
    prompt_misses=0
    sleep 2
  else
    prompt_misses=$((prompt_misses+1))
    if (( prompt_misses >= 3 )); then break; fi
    sleep 1
  fi
done
# An app can be foregrounded while Android's immersive confirmation still owns the window.
# Require the Defold window itself to have focus before sending game touches.
focused=0
for attempt in $(seq 1 30); do
  focus=$(adb shell dumpsys window | grep -F 'mCurrentFocus=' | tr -d '\r' | grep -F "$pkg" || true)
  if [[ -n "$focus" ]]; then
    printf '%s\n' "$focus" | tee runtime-evidence/game-window-focus.txt
    focused=1
    break
  fi
  sleep 1
done
test "$focused" = 1
sleep 1
# Open pause with a real screen touch. If an upgrade choice appeared first,
# select its center card, then retry and verify the actual pause button marker.
tap_gui 664 1256
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
if [[ ! "$ui_status" =~ ^pause_open ]]; then
  tap_gui 360 563
  sleep 1
  tap_gui 664 1256
  sleep 1
  ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
fi
case "$ui_status" in pause_open\ *) ;; *) adb shell "cat '$dir/arcane_ci_bounds' 2>/dev/null || true" | tee runtime-evidence/pause-bounds.txt; adb shell "cat '$dir/arcane_ci_touch' 2>/dev/null || true" | tee runtime-evidence/pause-touch-input.txt; adb exec-out screencap -p > runtime-evidence/pause-touch-failed.png; echo "Pause HUD button did not open its screen: $ui_status" >&2; exit 1;; esac
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced or autosaved while pause screen was open" >&2
  exit 1
fi
echo "Pause touch stopped autosave progression" | tee runtime-evidence/pause-touch.txt
# Resume through the visible button and verify its touch marker.
tap_gui 360 570
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in pause_closed\ *) ;; *) echo "Pause resume touch failed: $ui_status" >&2; exit 1;; esac
# A level-up pauses simulation until its card is selected. Periodically tap
# the center card during this wait; without a modal it is a harmless move tap.
tap_gui 432 640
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
  if (( attempt % 4 == 1 )); then tap_gui 360 563; fi
  sleep 5
done
test "$progress_ready" = 1
adb shell "if test -f '$dir/arcane_ci_error'; then cat '$dir/arcane_ci_error'; exit 1; fi"

# Dismiss any level-up modal before testing the HUD screen.
clear_level_up_choice
# Open the character screen using the HUD touch target and verify that simulation pauses.
tap_gui 417 1104
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_character\ *) ;; *) echo "Character HUD button did not open its screen: $ui_status" >&2; exit 1;; esac
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced while character screen was open" >&2
  exit 1
fi
tap_gui 636 980
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_closed\ *) ;; *) echo "Character screen close touch failed: $ui_status" >&2; exit 1;; esac

# Open inventory immediately after closing character so a new level-up modal cannot intercept the touch.
# Open the inventory screen, check its touch dispatch, and confirm its modal pauses simulation.
tap_gui 531 1104
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_inventory\ *) ;; *) echo "Inventory HUD button did not open its screen: $ui_status" >&2; exit 1;; esac
adb shell "rm -f '$dir/arcane_ci_stored'"
sleep 12
if adb shell "test -f '$dir/arcane_ci_stored'"; then
  echo "Simulation advanced while inventory screen was open" >&2
  exit 1
fi
tap_gui 636 980
sleep 1
ui_status=$(adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true" | tr -d '\r')
case "$ui_status" in profile_closed\ *) ;; *) echo "Inventory screen close touch failed: $ui_status" >&2; exit 1;; esac
# A level-up modal can pause the arena again as soon as the profile closes.
clear_level_up_choice
echo "Character and inventory screens opened, paused, and closed by touch" | tee runtime-evidence/profile-screen-touch.txt

# Closing profile screens resumes the timer; allow its next autosave before force-stop.
progress_ready=0
for attempt in $(seq 1 60); do
  stored=$(adb shell "cat '$dir/arcane_ci_stored' 2>/dev/null || true" | tr -d '\r')
  if [[ "$stored" =~ ^stored\ ([1-9][0-9]*)$ ]]; then
    progress_ready=1
    break
  fi
  adb shell "if test -f '$dir/arcane_ci_error'; then cat '$dir/arcane_ci_error'; exit 1; fi"
  sleep 1
done
if [[ "$progress_ready" != 1 ]]; then
  adb exec-out screencap -p > runtime-evidence/profile-autosave-timeout.png
  adb shell "cat '$dir/arcane_ci_ui' 2>/dev/null || true; cat '$dir/arcane_ci_choice' 2>/dev/null || true; cat '$dir/arcane_ci_touch' 2>/dev/null || true" > runtime-evidence/profile-autosave-state.txt
  echo "Autosave did not resume within 60 seconds after clearing profile modals" >&2
  exit 1
fi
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
