# ADR 0008 · Display live state and keep training destinations stable

Accepted for the 0.6.0 preview.

## Decisions

The full and compact controls share a stance menu parented to the panel. Only the anchor changes. A locked click dims the action. The checkmark and stance icon read the same pet snapshot, including when an external action changes the pet. The addon leaves protected positions and actions alone during combat. Unknown values display as unknown. A health or XP event can repaint the meters without rereading the pet bar. Death, an invalid snapshot or a simultaneous full refresh takes precedence.

The compact layout tries to fit inside the expanded width. It can put HP under the pet identity and use a thin XP meter. When the screen itself is the constraint, the layout stacks skills, wraps profiles and finally reduces scale. The saved full layout remains unchanged. A player can trade command labels for icons independently from profile icons.

A rule marked **If present** is conditional on the ability resolving on the current pet bar. Both matching and click preparation apply the same condition. Unchecked rules stay required. A missing action-bar slot cannot distinguish an untrained ability from one the player took off the bar, so existing rules retain strict behavior. The advanced form writes an optional rule with a trailing question mark.

A tracked lesson stores the target pet, skill and rank plus the selected NPC and map. The guide resolves those IDs against current sources. A missing saved teacher leaves navigation disabled until the player selects another. Completion leaves a receipt but releases the target used for world hints. A pet change invalidates automatic rank selection. The guide scrolls a selected destination into view on search, layout change and return from the map.

The zone tab indexes locations once on first use. Each visit applies the same eligibility logic used for creature tooltips to the selected pet. It groups useful ranks by beast. The bonus link compares lessons at the same destination. These controls never change a player waypoint without a separate click.

## Tradeoffs

Small panels sometimes lose printed XP or stack controls. The tooltip retains full values. A native-only hawk is displayed in stable slot order because its times cannot safely be compared. Its first readable record keeps native rounding. Readable pairs can be sorted by expiry.

Trainer purchase order does not prove that a specific pet must train intervening ranks. Current Beast Training availability takes priority. The [evidence-only decision](0009-evidence-only.md) supersedes this preview’s provisional flags. See [training evidence](../training-evidence.md).

Food preferences save one item ID per character. A favorite gets a star in its original slot. Right-clicking never arms Feed. Preserving bag order helps avoid unintended item choices when multiple items share a texture.
