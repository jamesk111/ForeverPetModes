# ADR 0012 · Fit the banner and bear independently

Accepted December 14, 2026 for 0.6.0-preview.5. Supersedes [ADR 0011](0011-responsive-engraving.md).

## Context

The original pair of bears sat in the lower corner with a gap beneath the paw. Scaling one illustration to fill different panel heights would distort the seal and the bear’s head. The title, click targets and compact layout need to remain usable at existing sizes.

## Decision

The expanded panel uses one transparent 512 × 512 texture, `Media/Mantle.tga`. Its left half contains the paw and green banner. The upper 200 pixels hold the seal. Only the cloth below it changes length. The right half holds one bear with a low shoulder and a sweep of gold leaves. Each half has four clear pixels at each side to protect the join when the texture is filtered.

Indicators measures the wrapped skills and passes the available space to UI. The bear retains the proportions of the original 714 × 770 illustration and stays anchored to the visible lower-left border. It grows beyond the gutter only when the whole face can fit below the controls. The banner overlaps the shoulder at normal heights. On tall panels the hem stops at 170 UI units to keep the folds legible.

In preview.6 the two-column panel shifts six UI units from the divider to the left gutter. The right column, overall width, button sizes and compact layout stay fixed. The bear already draws behind the banner. To enlarge its head, UI crops up to 30 percent of the left shoulder using texture coordinates, keeping the nose in view and the source proportions intact. As space opens below the last row, UI gradually reveals the hidden portion. A mask uses the existing panel texture’s corner transparency to keep the gold leaves under the bevel.

The decorations use background textures and follow panel opacity. The title rule hides with the title. Training keeps its original Bears texture.

In preview.7 the compact handle and the pet card share a square Medallion texture. The strip fits its controls first, then gives the handle spare space within the existing width budget. The diameter fits the measured height of the skill rows. The card mirrors one Laurel texture across the top under the seal and reserves ten more units above the pet name.

In preview.8 the card uses a circular mask over the paw in Mantle.tga. This keeps the two branches balanced and leaves the compact handle unchanged.

### Preview.9 compact edge

The medallion forms the left edge of the strip. The compact background starts at the horizontal center of the paw and leaves five UI units of space above and below the gold rails. The seal can fill the drag area up to the measured height, with two units of clearance before the first profile. Narrow windows and extra skill rows can leave the frame taller than the seal.

The full background keeps its original anchors and becomes transparent in compact mode. It still follows the footer when abilities wrap. The compact background reuses the Panel texture and the hawk tracker docks to the original bounds. This adds one texture region and keeps the saved size, drag target and profile positions stable.

## Tradeoffs and verification

The new texture costs 1 MiB uncompressed. Extreme heights can leave a gap between the cloth and shoulder. No new controls, saved settings or update loops are needed. Lua tests check the seam anchors, resizing, wrapping, combat reflow, opacity, compact mode and reset. Packaging tests verify channel coverage and transparent margins. See the [client checks](../development.md#manual-acceptance-on-forever) for texture filtering and placement.
