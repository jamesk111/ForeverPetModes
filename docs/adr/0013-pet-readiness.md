# ADR 0013 · Pet Readiness

Accepted for the local preview on December 15, 2026.

## Context

A Hunter can enter a dungeon with Growl enabled even when the panel correctly shows Solo. The existing checkmarks describe live state. A preference for the new location needs a separate signal that fits both layouts and respects a deliberate exception.

## Decision

- Store the preferred profile’s stable binding ID for each of three contexts in the account settings. Zero means Off. Seed unset choices from the unchanged Solo and Dungeon definitions. A deleted selection becomes Off. Reusing the keybinding ID lets a profile survive renaming and favorite changes.
- Check a living Hunter pet outside combat on the existing full refresh path. Use the reported instance type and instance ID for dungeons and raids. Solo requires an explicit ungrouped outdoor state. A group roster change refreshes the context. Restricted information supplies no evidence.
- Require the existing prepared profile button to support the change. Compare live stance and autocasts using the same localized rank resolution as the profile. Missing optional skills are skipped. Required missing skills, conflicting rules, unknown values, pending actions and failed clicks suppress the reminder.
- Show an amber mark on the existing paw. The hover card reuses the pet card’s sizing and positioning helpers. The sole click on the mark dismisses the reminder. Profiles, stance controls and skill switches retain their normal player-initiated actions.
- Keep one visit in memory. Its identity includes the pet GUID, location, assigned profile ID and stance and rules. Only right-click dismissal suppresses future mismatches for this visit. A partial correction leaves the remaining differences visible. No timer applies or retries a command.

## Rendering update · December 16, 2026

The stock minimap highlight was barely visible over the metallic seal in the first in-game screenshot. A small bundled texture supplies a luminous amber ring with a clear center and a round exclamation badge. Both use normal alpha blending to keep the warm color on bright and dark surfaces. The ring sits on the panel above the paw and below the profile buttons. The badge stays with the mouse target. The compact ring accounts for the leaves shifting the paw within the sprite. This adds one texture and no animation loop or changes to the checks.

## Consequences

A regular refresh, a layout switch or saving a cosmetic edit keeps a dismissal intact. The next pet, confirmed dismissal and resummon, location change, changed plan or UI reload starts another check. No history is written to a character save. A match clears the visible alert. Any later confirmed mismatch lights the paw again unless explicitly dismissed. This makes profile switches and native pet bar edits behave consistently. A matching checkmark remains the source of truth for the live pet.

The feature adds a module to the TOC and no new protected actions. The automated fixtures inspect decisions, card rows, layout anchors, binding state and event handling. The [client checklist](../development.md#manual-acceptance-on-forever) covers the rendered paw, hover placement, live instance transitions and actual pet changes.
