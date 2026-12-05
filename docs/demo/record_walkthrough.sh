#!/bin/zsh
# Records a paced demo-mode tour of the app (DemoWalkthrough UI test) as an .mp4.
# Recording starts when the tour begins and stops when it ends, so the video opens and closes
# on House without the app relaunching or quitting.
# Usage (from the repo root): docs/demo/record_walkthrough.sh [simulator-id]
set -e
DEV=${1:-7DFD74DF-474E-467C-ABBF-7AE8BEAC1774}   # iPhone Air
OUT=docs/demo/PlantWateringHelper-demo.mp4
xcrun simctl boot $DEV 2>/dev/null || true
xcrun simctl bootstatus $DEV >/dev/null
xcrun simctl status_bar $DEV override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3
xcrun simctl ui $DEV appearance light
xcodebuild build-for-testing -project PlantWateringHelper.xcodeproj -scheme PlantWateringHelper \
  -destination "id=$DEV" -derivedDataPath build/dd -quiet
APP=build/dd/Build/Products/Debug-iphonesimulator/PlantWateringHelper.app
xcrun simctl install $DEV $APP
xcrun simctl launch --terminate-running-process $DEV com.tobyalder.PlantWateringHelper \
  -skipSignIn -resetShelfPreferences -resetLearningPreferences >/dev/null
sleep 4
rm -f $OUT
REC=""
TEST_RUNNER_RECORD_WALKTHROUGH=1 xcodebuild test-without-building -project PlantWateringHelper.xcodeproj \
  -scheme PlantWateringHelper -destination "id=$DEV" -derivedDataPath build/dd \
  -parallel-testing-enabled NO -only-testing:PlantWateringHelperUITests/DemoWalkthrough/testRecordWalkthrough 2>&1 |
while IFS= read -r line; do
  case "$line" in
    *WALKTHROUGH_START*) xcrun simctl io $DEV recordVideo --codec h264 --force $OUT >/dev/null 2>&1 & REC=$!; echo "recording…" ;;
    *WALKTHROUGH_END*) [ -n "$REC" ] && kill -INT $REC && wait $REC 2>/dev/null; REC=""; echo "stopped" ;;
    *"Test Case"*|*"error:"*) echo "$line" ;;
  esac
done
echo "Saved $OUT"
