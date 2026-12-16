# ADR 0011 · Fit the bear engraving after measuring the controls

Accepted December 14, 2026 for 0.6.0-preview.4. Superseded by [ADR 0012](0012-panel-art.md).

## Context

The full panel used a fixed texture width and capped its height at 118 UI units. Dragging the corner down moved the bears away from the controls. Scaling the engraving to the full frame height would put the faces behind the last row at some sizes.

## Decision

UI supplies the left gutter. Indicators measures the stance and skill rows before sizing the existing 128 × 256 Bears.tga texture at its original aspect ratio. The engraving starts in the gutter and gains half a unit for each extra unit of height below the controls. When the space below the controls can hold the whole engraving, it fills that space. The crest and left column bound the image. On very tall, narrow panels the width limit takes precedence and the artwork centers vertically below the controls.

The texture follows the visible background as the skills wrap, including while combat locks the outer frame. The art never participates in calculating the frame size, button positions or saved dimensions. Compact view hides it.

## Tradeoffs and verification

Using the existing texture preserves the shading and needs no extra assets or rendering loop. It can soften beyond its native resolution. The Lua harness checks resizing, proportions, the width limit, combat reflow, folding, persistence and reset. Check the actual faces and texture filtering with the [client checklist](../development.md#manual-acceptance-on-forever).
