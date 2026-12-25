set -x
cd "$(dirname "$0")/.."
bash ci/ios_prepare.sh 1 || exit 1
flutter build ios --simulator --debug --dart-define=SCREENSHOTS=true || exit 1
UDID=$(xcrun simctl list devices available -j | python3 -c "
import json,sys
d=json.load(sys.stdin)['devices']
c=[x for k,v in d.items() if 'iOS' in k for x in v if x['name'].endswith(' Pro')]
print(c[-1]['udid'])")
xcrun simctl boot "$UDID"; xcrun simctl bootstatus "$UDID" -b
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 || true
xcrun simctl install "$UDID" build/ios/iphonesimulator/Runner.app
xcrun simctl launch --console-pty "$UDID" sa.almubarky.bronz > /tmp/app.log 2>&1 &
sleep 5
DATA=$(xcrun simctl get_app_container "$UDID" sa.almubarky.bronz data); mkdir -p "$DATA/tmp" /tmp/o
shot(){ xcrun simctl io "$UDID" screenshot /tmp/s.png >/dev/null; sips -s format jpeg -s formatOptions 70 -Z 1500 /tmp/s.png --out "/tmp/o/$1.jpg" >/dev/null; }
for k in $(seq 1 20); do sleep 12; shot 00; [ $(stat -f%z /tmp/o/00.jpg) -gt 60000 ] && break; done; sleep 25; shot 00
for i in 01 02 03 04 05 06 07 08 09 10 11 12; do echo $((10#$i)) > "$DATA/tmp/bronz_step"; sleep 17; [ $i = 02 ] && sleep 12; shot $i; done
grep -vE "^\s*$" /tmp/app.log | grep -iE "exception|overflow|error|RenderFlex|dart:" | sort | uniq -c | head -80 > /tmp/o/log.txt

tail -60 /tmp/app.log > /tmp/o/app.txt
