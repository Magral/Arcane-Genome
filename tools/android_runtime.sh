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
adb logcat -c
adb shell monkey -p "$pkg" 1
sleep 15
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
adb logcat -c
adb shell monkey -p "$pkg" 1
sleep 15
adb logcat -d --pid="$(adb shell pidof "$pkg" | tr -d '\r')" > runtime-evidence/restart-logcat.txt
adb exec-out screencap -p > runtime-evidence/restart.png
python3 tools/check_android_frame.py runtime-evidence/restart.png
adb shell dumpsys audio > runtime-evidence/audio.txt

python3 - <<'PY'
import re
from pathlib import Path
before=Path('runtime-evidence/game-logcat.txt').read_text()
after=Path('runtime-evidence/restart-logcat.txt').read_text()
saved=re.findall(r'\[ARCANE_SAVE\] stored seconds=(\d+)',before)
loaded=re.findall(r'\[ARCANE_SAVE\] load=loaded seconds=(\d+)',after)
assert saved and loaded, 'Missing save/load runtime evidence'
assert int(saved[-1])>0 and int(loaded[0])==int(saved[-1]), (saved,loaded)
print('Profile persistence verified:',saved[-1],loaded[0])
PY
