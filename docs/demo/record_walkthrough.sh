#!/bin/zsh
# Records a paced demo-mode tour of the app (DemoWalkthrough UI test) as an .mp4.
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
# Start the recording on the demo House screen, not whatever was open before.
APP=$(ls -d build/dd/Build/Products/Debug-iphonesimulator/PlantWateringHelper.app)
xcrun simctl install $DEV $APP
xcrun simctl launch --terminate-running-process $DEV com.tobyalder.PlantWateringHelper -skipSignIn -resetShelfPreferences >/dev/null
sleep 4
rm -f $OUT
xcrun simctl io $DEV recordVideo --codec h264 --force $OUT &
REC=$!
sleep 2
TEST_RUNNER_RECORD_WALKTHROUGH=1 xcodebuild test-without-building -project PlantWateringHelper.xcodeproj \
  -scheme PlantWateringHelper -destination "id=$DEV" -derivedDataPath build/dd \
  -parallel-testing-enabled NO -only-testing:PlantWateringHelperUITests/DemoWalkthrough/testRecordWalkthrough \
  | grep -E "Test Case|error:" || true
sleep 1
kill -INT $REC; wait $REC 2>/dev/null || true
echo "Saved $OUT"
