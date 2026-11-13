# Off Days move the Due Date, one day early

An Off Day used to mean only "no notification that day": the Due Date stayed put and the Reminder moved to the next day, so the Calendar and Needs Water said Wednesday while the notification said Thursday. That mismatch confused the user, and what they actually mean by an Off Day is "I can't water that day." So an Off Day now moves the **Due Date itself**, and it moves it **earlier**, to the nearest day that is on, because watering a day early is safer for most houseplants than watering a day late.

## Consequences

- Calendar, Needs Water, and Reminders always agree, since they all read the same Due Date.
- The date never moves back onto or before the last Watering (a 1-day plant would otherwise be due the moment it's watered). In that case it moves later instead.
- A date set by a Postponement always moves later: the user explicitly said "not yet."
- Toggling an Off Day in Settings can make a plant due sooner, possibly today.
- Rejected: keeping the Due Date and only moving the Reminder (the old behavior; the confusing mismatch), and always moving later (delays watering for plants that are already due).
