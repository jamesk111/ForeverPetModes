# ADR 0005 · Organize settings by player task

## Decision

Open settings on General, with the three independent visibility controls together. Give appearance, pet controls and hawk tracking their own destinations. List each profile by its saved name in a scrollable sidebar. Keep the profile’s icon ID, color, binding favorite and raw rules in its Advanced view.

Use Blizzard checkboxes for switches and radio dropdowns for mutually exclusive choices. The displayed “Show main panel” checkbox maps to the inverse of the existing saved hide flag. Saved values and profile IDs keep their original meaning.

## Tradeoffs

The two-column window uses more width and keeps navigation available while scrolling through settings. The hawk visibility checkbox appears in two places so players can set up a hawk-only display on General or adjust everything for hawks in one place. Both controls edit the same draft.

Page changes validate text entries. Save applies the whole draft, and Cancel discards it. Save & move tracker uses the same validation and combat checks before it closes settings and opens placement mode. Unavailable child controls retain their saved preferences when their parent option is off.
