# Home Screen Widget — Spec

Status: **built on the `widget` branch, not merged.** Runs in the Simulator; device install pending a test with a free (Personal Team) Apple account. Companion to [SPEC.md](SPEC.md) and the [glossary](../GLOSSARY.md).

## 1. Problem

The app's job is a habit: check the soil when a plant is due. Today you only see what's due by opening the app or getting a reminder. A widget puts "what needs me today" on the Home Screen and Lock Screen, so the habit happens at a glance, without a notification.

## 2. Goals and non-goals

**Goals**
- Show how many plants need a soil check today (due today or overdue), and which ones.
- Stay correct across midnight without the app being opened.
- Update as soon as you water, postpone or edit a plant in the app.
- Match the app's look: cream background, forest green for the count, oak for headings, the plant icons.
- Install with a **free** Apple account.

**Non-goals (v1)**
- Watering from the widget (interactive buttons). Watering stays in the app, where the soil check happens.
- Configuring the widget (choosing a room or plant). One widget, all plants.
- Photos, the calendar, lessons or reminders in the widget.
- The widget fetching from Supabase or holding a sign-in session.

## 3. Sizes and content

| Family | Shows |
|---|---|
| **Small** (Home Screen) | "Check soil" heading, the count in large forest-green type, "plants today", up to 3 plant icons (+N for more) |
| **Medium** (Home Screen) | Count on the left; up to 3 plants on the right, each with icon, name, status ("1 day late" in orange, "Due today" in green) and room; "and N more" |
| **Circular** (Lock Screen) | Drop symbol and the count |
| **Rectangular** (Lock Screen) | "N to check today" and the first plant names, or "All caught up · Next: Fern" |
| **Inline** (Lock Screen, above the clock) | "N plants to check" or "Plants all caught up" |

**States**
- **Plants due:** as above, most overdue first.
- **All caught up:** the resting watering can, "All caught up" and "Next: Fern in 2 days" (the soonest upcoming check).
- **Signed out / never opened:** a leaf and "Open Plant Helper to see your plants". No plant names are kept after sign-out.
- **Gallery preview:** sample plants (Pothos, Monstera, Snake plant), never real data.

Tapping the widget opens the app (House tab).

## 4. Data contract

The app publishes a **WidgetSnapshot**: the minimum the widget needs, not the user's data model.

| Field | Type | Notes |
|---|---|---|
| `plants[].id` | UUID | Stable identity for list diffing |
| `plants[].name` | String | Plant name (≤ 40 characters) |
| `plants[].icon` | String? | PlantIcon asset name, e.g. `monstera`; widget bundles 160-px copies of all 24 |
| `plants[].room` | String? | Room name, for the medium widget |
| `plants[].dueDate` | Date | The plant's derived Due Date (SPEC §6.1), already accounting for off days and postponements |
| `signedIn` | Bool | False clears the widget to its signed-out state |

The widget never computes due dates itself; it compares each `dueDate` with the entry's date. The same type exists in both targets (`Model/WidgetSnapshot.swift`, `PlantHelperWidget/WidgetSnapshot.swift`) and must stay identical.

## 5. Sharing between app and widget

The app and widget are separate processes, so the snapshot needs a shared store.

- **Chosen: a shared keychain item.** Access group `<TeamID>.com.tobyalder.PlantWateringHelper.shared`, service `com.tobyalder.PlantWateringHelper.widget`, readable after first unlock (so the Lock Screen widget works on a locked phone). Both targets carry the `keychain-access-groups` entitlement.
- **Why not an App Group (the usual choice):** free Personal Team provisioning profiles allow **no** App Groups (`application-groups` is empty), but do allow keychain groups under the team prefix (`L7S874XGR4.*`). The keychain works on a free account; an App Group would need the paid Developer Program.
- **Why not have the widget call Supabase:** it would need the user's session token, network access on every refresh, and error handling inside a widget. The app already knows every due date.
- **Size:** about 300 bytes per plant; 100 plants ≈ 30 KB, well within keychain limits.

If the app later moves to a paid account, switching to an App Group is a change inside `WidgetSnapshot.load/save` only.

## 6. When it updates

1. **On every change in the app.** `PlantStore.publishWidgetSnapshot()` runs wherever reminders are rescheduled (create, edit, delete, water, postpone, sign-in, refresh) and on sign-out. It writes only if the snapshot changed, then asks WidgetKit to reload.
2. **At midnight.** The timeline holds an entry for now and for each of the next three midnights, then asks for a new timeline. A plant due tomorrow becomes "Due today" at midnight with no app launch.
3. WidgetKit's own refresh budget limits extra reloads; rule 1 only fires on real changes, so it stays well within budget.

## 7. Privacy and security

- The snapshot holds plant names, rooms and dates only: no photos, notes, email or tokens.
- It lives in the device keychain, readable only by apps signed by the same team.
- Signing out publishes an empty, signed-out snapshot, so the widget stops showing plants immediately.
- Demo mode (`-skipSignIn`) publishes sample plants, which is expected for screenshots.

## 8. Accessibility

- Text uses Dynamic Type styles; names truncate to one line rather than overlap.
- Status uses words ("1 day late"), not color alone.
- Lock Screen families use `widgetAccentable` so they follow the user's Lock Screen tint.
- VoiceOver reads the count and plant names in order.

## 9. Edge cases

| Case | Behavior |
|---|---|
| No plants | All caught up, no "Next" line |
| More than 3 due | Shows 3, then "+N" / "and N more" |
| Plant with no icon | Leaf symbol on the soft circle |
| App deleted and reinstalled | Widget shows signed-out state until the app runs |
| Device locked | Readable after first unlock since boot; before that, the last rendered entry stays |
| Time zone change | Entries use the device calendar; next app launch republishes |
| Free install expires (7 days) | Widget disappears with the app; reinstall restores it |

## 10. Acceptance criteria

1. With the app opened once, the widget gallery lists **Plant Helper → Soil checks** in small and medium, plus three Lock Screen styles.
2. The medium widget on the Home Screen lists the same plants as House → Check soil, most overdue first, with matching status words.
3. Watering a plant in the app lowers the widget count within a few seconds.
4. A plant due tomorrow appears in the widget after midnight without opening the app.
5. With nothing due, the widget shows All caught up and the next plant.
6. Signing out clears the widget to "Open Plant Helper".
7. The app and widget both build and install on an iPhone with a free Personal Team.
8. Unit tests: due counting (including the midnight roll-over) and the keychain round trip pass.

**Status:** 1–3, 5 and 8 verified in the Simulator. 4 covered by the unit test, not yet watched live. 6 not yet run. 7 pending your Apple ID in Xcode.

## 11. Open questions / later

- Interactive "Water" button (iOS 17 App Intents): needs the widget to write back, i.e. a queued action the app syncs to Supabase.
- Configurable widget: pick a room.
- Larger family (`systemLarge`) showing the week ahead.
- Merge to `main` only after criterion 7 passes on a real device.
