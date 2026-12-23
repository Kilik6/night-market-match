#!/bin/bash
# 商店截圖：在模擬器跑 integration_test/screenshots_test.dart（假存檔，不動真正的存檔），
# 每看到一行 SHOT <名稱> 就用 simctl 截一張到 <輸出資料夾>/<名稱>.png。
# 用法：[SHOTS=stall,fish] tools/store_screenshots.sh <模擬器 ID> <輸出資料夾>（SHOTS 可選 street,event,stall,endless,fish,rank,guide）
set -u
D=$1; OUT=$2
mkdir -p "$OUT"
export PATH="$HOME/fvm/bin:$PATH"
xcrun simctl status_bar "$D" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
fvm flutter test integration_test/screenshots_test.dart -d "$D" --no-pub ${SHOTS:+--dart-define=SHOTS=$SHOTS} 2>&1 | while IFS= read -r line; do
  echo "$line"
  case "$line" in
    *"SHOT_DONE"*) ;;
    *"SHOT "*) name=${line##*SHOT }; name=${name//[^A-Za-z0-9_]/}
               sleep 0.6; xcrun simctl io "$D" screenshot "$OUT/$name.png" >/dev/null 2>&1 && echo "  → 截圖 $name" ;;
  esac
done
xcrun simctl status_bar "$D" clear
