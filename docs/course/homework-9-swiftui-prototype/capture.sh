#!/bin/zsh
# Captures HW 9 screenshots on an iPhone and an iPad simulator using the app's demo launch shortcuts.
APP=build/dd/Build/Products/Debug-iphonesimulator/PlantWateringHelper.app
BID=com.tobyalder.PlantWateringHelper
OUT=docs/course/homework-9-swiftui-prototype/shots
typeset -A DEV; DEV=(iphone 8E00F6C2-5E69-42BA-9C26-3B0FC0B6524A ipad 4BF98696-F13B-47E4-BCA5-3837ABF5977F)
SCREENS=(
  "01-signin|-demoSignedOut"
  "02-house|-skipSignIn -resetShelfPreferences"
  "03-room|-skipSignIn -resetShelfPreferences -openRoom Living_Room"
  "04-plant|-skipSignIn -openPlant Monstera"
  "05-add|-skipSignIn -showAdd"
  "06-calendar|-skipSignIn -startTab calendar"
  "07-learn|-skipSignIn -resetLearningPreferences -startTab learn"
  "08-guide|-skipSignIn -startTab learn -openGuide monstera"
  "09-health|-skipSignIn -startTab learn -openHealth pothos"
  "10-settings|-skipSignIn -startTab settings"
)
for name id in ${(kv)DEV}; do
  xcrun simctl boot $id 2>/dev/null; xcrun simctl bootstatus $id >/dev/null
  xcrun simctl status_bar $id override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 2>/dev/null
  xcrun simctl ui $id appearance light 2>/dev/null
  xcrun simctl install $id $APP
  for entry in $SCREENS; do
    shot=${entry%%|*}; args=(${(s: :)${entry#*|}})
    args=(${args//Living_Room/Living Room})
    xcrun simctl launch --terminate-running-process $id $BID $args >/dev/null
    sleep 5
    xcrun simctl io $id screenshot $OUT/$name-$shot.png >/dev/null 2>&1
  done
done
