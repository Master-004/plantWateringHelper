# Plant Watering Helper

A personal app that tells one person when each of their indoor plants needs water, based on a watering interval they choose themselves.

## Language

### Plants and places

**Plant**:
A single indoor plant the user cares for, with a name and a watering interval.
_Avoid_: Item, entry, pot

**Plant Icon**:
One of the built-in illustrations the user picks to stand for a Plant when it has no photo.
_Avoid_: Avatar, thumbnail, emoji

**Watering Interval**:
The number of days the user wants between waterings of a Plant, chosen by the user (not looked up).
_Avoid_: Frequency, schedule, waterEveryDays (in prose)

**Care at a Glance**:
The short answer to "what does this plant need?" at the top of a species' Light and Water lessons: where its light sits on Low · Medium · Bright indirect · Direct sun (plus a level it copes with), and whether to keep the mix lightly moist, let the top dry, or let it dry out. A summary of the lesson, not a replacement for checking the soil.
_Avoid_: Care sheet, rules

**Plant Request**:
A user's ask for a plant type the app doesn't include yet. It never adds a Plant, a species or a care routine; an accepted request arrives as a new type in a later app update. Its status (Received, Being reviewed, Planned, Available, Not planned) is set by the app's owner, never by the requester.
_Avoid_: Suggestion, ticket, custom species

**Room**:
A place where Plants live, reusable across Plants. Every Room is one of a fixed set of types (Living Room, Bedroom, Kitchen, Bathroom, Office, Balcony, Sunroom, Other Space); its name is the type, numbered when repeated ("Bedroom 2"). A Plant may have no Room.
_Avoid_: Location, area, zone, home

**No Room**:
The group of Plants that are not assigned to any Room.
_Avoid_: Unassigned, uncategorized

**Light Need**:
The light condition a Plant prefers, if recorded: Low, Medium, Bright indirect, Direct sun, or Adaptable (no strong preference, as long as it stays consistent).
_Avoid_: Sunlight, exposure

### Care history

**Watering**:
A record that a Plant was watered at a specific moment, possibly in the past.
_Avoid_: Log, WateringLog (in prose), event, check-in

**Last Watered**:
The moment of a Plant's most recent Watering; never stored on its own.
_Avoid_: Last watered date field

**Postponement**:
A record that the user checked a Plant, decided it didn't need water yet, and pushed its Due Date a chosen number of days from that day.
_Avoid_: Snooze, skip, delay

**Due Date**:
The day a Plant next needs water: Last Watered plus the Watering Interval, or the latest Postponement's date if that is later, never falling on an Off Day. A Watering clears any earlier Postponement.
_Avoid_: Next watering, deadline

**Care History**:
The combined, time-ordered list of a Plant's Waterings and Postponements.
_Avoid_: Log, timeline

**Projected Due Date**:
An estimated future Due Date found by repeating a Plant's Watering Interval forward from its Due Date; it changes whenever a Watering or Postponement is recorded.
_Avoid_: Forecast, scheduled watering

**Overdue**:
A Plant whose Due Date is before today.

**Check Soil**:
The set of Plants that are due today or Overdue, across all Rooms: the ones to check before watering. A Plant's Due Date is likewise its next soil check.
_Avoid_: Needs Water (checking decides whether it does), to-do, due list

### Reminders

**Reminder**:
A notification on the user's phone telling them a Plant is due.
_Avoid_: Alert, push (the reminders are local, not push)

**Reminder Time**:
The time of day Reminders fire on a given weekday, as set by the user in Settings.
_Avoid_: Alarm, notification time

**Off Day**:
A weekday on which the user can't water. A Due Date that would fall on it moves to the nearest earlier day that is not an Off Day (or, if that would be on or before Last Watered, or the date came from a Postponement, to the next one). No Reminders fire on an Off Day.
_Avoid_: Quiet day, skip day

### Help

**Just-in-time Tip**:
A one-time hint shown next to the control it explains, the first time that control matters. It goes away for good once dismissed or once the user does what it teaches.
_Avoid_: Tutorial, onboarding, coach mark, Care Tip (that's reading material in Learn)

### Learning

**Care Tip**:
A short, general piece of plant-care guidance for beginners that ships with the app, optionally linking to an outside source; never tied to a specific Plant.
_Avoid_: Wiki, article, plant info

**Field Guide Species**:
One of the plant kinds described in the Botanical Field Guide, shown with its botanical study plate. A Plant links to one through its Plant Icon.
_Avoid_: Plant (that's the user's own plant), plant type, catalog entry

**Lesson**:
One of the four short readings for a Field Guide Species: identifying features, light, watering, or plant health.
_Avoid_: Article, tip (Care Tips are general, Lessons are per species)

**Anatomy Label**:
A numbered, tappable marker on a study plate that names a visible plant structure and explains it.
_Avoid_: Hotspot (in prose), pin, callout

**Symptom Card**:
In a species' Plant health lesson, one visible sign (such as yellowing leaves) with what it looks like, several things it can be linked to, and what to check. It never names a single cause. Each lesson starts with a healthy reference and lists what is normal for that plant.
_Avoid_: Diagnosis, problem, disease
