# Due Date is derived from Waterings, not stored

A Plant does not store `lastWatered` or a due date. Last Watered is the latest Watering for the Plant, and the Due Date is computed from it plus the Watering Interval. Storing both a `lastWatered` column and a watering history creates two sources of truth that drift apart when a Watering is backdated or deleted. Backdating is a core flow (setting up existing plants), so the history has to be the single source.
