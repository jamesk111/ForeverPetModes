# ADR 0006 · A compact strip and direct pet controls

The [0.6.0 update](0008-context-and-trips.md) adds a clickable stance control to the strip and adapts it to narrow screens. The original decision follows.

## Decision

Use the existing folded-panel preference to open a horizontal strip. The profile buttons, portrait, health and XP meters, and ability switches are the same widgets in both views. Command and care rows belong to the full panel. The full panel retains its own saved dimensions. Both layouts use the same secure visibility rules and pet data.

Stance choices come from the current pet bar. A player click on a stance targets its numbered native button. A click on a skill reads its current autocast state and prepares the opposite setting for that ability alone. Both reuse the profile click restrictions and recheck their target on mouse release. The next pet-bar reading determines which profiles match. Saved rules change only in settings.

## Tradeoffs

The strip favors low height. Additional skills and profiles can wrap, and a long profile name can widen the strip. Compact skills use icons and state text unless the player selected names only. Players expand the panel to choose a stance or use the command and care rows. The engraved bear rail appears in the full panel, and its paw becomes the drag handle on the strip.

The bear artwork was generated with the built-in image generator and imported as a 128 × 256 RGBA texture. Generation prompt follows.

> A small ornamental engraving of two gray bears for the left rail of a dark fantasy hunter interface. Tall portrait composition with one large bear head in three-quarter profile facing right below a smaller distant bear, crisp silhouettes, pewter and charcoal etched fur on near-black slate, softly fading edges, especially the right edge. No lettering, borders, icons or UI.
