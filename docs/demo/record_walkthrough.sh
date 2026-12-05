#!/bin/zsh
# Records the narrated demo video.
#   1. Speaks each line of docs/demo/narration.json with macOS `say`.
#   2. Runs the DemoWalkthrough UI test (visible touches on), which waits for each line.
#   3. Records the Simulator only between the tour's start and end, noting when each scene began.
#   4. Mixes the voice-over in at those moments.
# Output: docs/demo/PlantWateringHelper-demo.mp4 (narrated) and -silent.mp4.
# Usage (from the repo root):  docs/demo/record_walkthrough.sh [simulator-id]
# Voice:  VOICE="Samantha" docs/demo/record_walkthrough.sh   (default: Lee (Premium); RATE in words/min)
set -e
zmodload zsh/datetime
DEV=${1:-7DFD74DF-474E-467C-ABBF-7AE8BEAC1774}   # iPhone Air
VOICE=${VOICE:-"Lee (Premium)"}
RATE=${RATE:-175}
WORK=build/demo
OUT=docs/demo/PlantWateringHelper-demo.mp4
SILENT=docs/demo/PlantWateringHelper-demo-silent.mp4
mkdir -p $WORK/voice
# A recorder left running by an interrupted run holds the screen and blocks new recordings.
stop_recorders() { pkill -INT -f "simctl io $DEV recordVideo" 2>/dev/null || true; sleep 1; }
stop_recorders
trap stop_recorders EXIT
rm -f $WORK/voice/*.aiff(N) $WORK/timeline.txt

# 1. Voice-over clips, and how long each one runs.
typeset -a ENVS
python3 -c 'import json; [print(s["id"], s["text"], sep="\t") for s in json.load(open("docs/demo/narration.json"))["scenes"]]' |
while IFS=$'\t' read -r id text; do
  say -v "$VOICE" -r $RATE -o $WORK/voice/$id.aiff "$text"
done
for f in $WORK/voice/*.aiff; do
  id=${f:t:r}
  secs=$(afinfo "$f" | awk '/estimated duration/ {print $3}')
  ENVS+=("TEST_RUNNER_NARRATION_${(U)id}=$secs")
done
echo "voice: $VOICE, ${#ENVS} lines"

# 2. Build and open the app on the sign-in screen (offline demo), touches visible.
xcrun simctl boot $DEV 2>/dev/null || true
xcrun simctl bootstatus $DEV >/dev/null
xcrun simctl status_bar $DEV override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3
xcrun simctl ui $DEV appearance light
xcodebuild build-for-testing -project PlantWateringHelper.xcodeproj -scheme PlantWateringHelper \
  -destination "id=$DEV" -derivedDataPath build/dd -quiet
xcrun simctl install $DEV build/dd/Build/Products/Debug-iphonesimulator/PlantWateringHelper.app
xcrun simctl launch --terminate-running-process $DEV com.tobyalder.PlantWateringHelper \
  -demoSignedOut -resetShelfPreferences -resetLearningPreferences -showTouches >/dev/null
sleep 4
rm -f $SILENT

# 3. Run the tour; record between the markers and note each scene's start.
REC=""; T0=""
env TEST_RUNNER_RECORD_WALKTHROUGH=1 $ENVS xcodebuild test-without-building -project PlantWateringHelper.xcodeproj \
  -scheme PlantWateringHelper -destination "id=$DEV" -derivedDataPath build/dd \
  -parallel-testing-enabled NO -only-testing:PlantWateringHelperUITests/DemoWalkthrough/testRecordWalkthrough 2>&1 |
while IFS= read -r line; do
  case "$line" in
    *WALKTHROUGH_START*)
      xcrun simctl io $DEV recordVideo --codec h264 --force $SILENT >/dev/null 2>&1 & REC=$!
      T0=$EPOCHREALTIME; echo "recording…" ;;
    *"SCENE "*)
      id=${line##*SCENE }; id=${id%% *}
      printf "%s %.2f\n" "$id" $(( EPOCHREALTIME - T0 + 0.4 )) >> $WORK/timeline.txt ;;
    *WALKTHROUGH_END*)
      [ -n "$REC" ] && { kill -INT $REC 2>/dev/null; wait $REC 2>/dev/null; }; REC=""; echo "stopped" ;;
    *"Test Case"*|*"error:"*) echo "$line" ;;
  esac
done

stop_recorders   # the tour may have failed before WALKTHROUGH_END
if ! afinfo $SILENT >/dev/null 2>&1 && ! [ -s $SILENT ]; then echo "No recording made"; exit 1; fi

# 4. Mix the voice-over in.
swiftc -O -o $WORK/mix_voiceover docs/demo/mix_voiceover.swift 2>/dev/null
$WORK/mix_voiceover $SILENT $WORK/timeline.txt $WORK/voice $OUT
echo "Saved $OUT (narrated) and $SILENT"
