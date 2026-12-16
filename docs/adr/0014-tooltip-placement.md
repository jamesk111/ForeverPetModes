# ADR 0014 · Keep tooltips clear of the hovered control

Accepted December 16, 2026 for the local preview.

## Context

The fixed top anchor let a tooltip slide back over Stay, Follow and Attack when the panel was near the top edge. A different fixed direction would move the problem to another edge.

## Decision

Measure each addon-owned game tooltip after its content has wrapped. Compare its size with the space outside the panel, visible footer, stance menu, food tray and docked tracker. Work in UIParent units so a separately scaled panel or tooltip has the correct footprint. Choose the closest edge with enough room and anchor the facing side of the tip there. Keep the cross-axis position on screen.

An independent launcher or detached tracker needs only its own bounds. The portrait and readiness cards keep their usual alignments on clear screens and use the shared placement calculation when crowded. A large window can leave room beside the hovered control alone. If even that fails, hide the tip to keep the target visible.

## Spacing update in preview.13

Reserving a full row for the narrow hawk tracker left excessive space below Attack. Check the tooltip’s horizontal span after clamping before extending the vertical boundary for a docked control. Use its vertical span for side placement. Keep four UI units between the tooltip and the nearest occupied edge.

## Tradeoffs

A hint can change sides when the user moves between buttons. This avoids moving or resizing the controls themselves. No global tooltip hooks, scale changes or per-frame polling are needed. Tooltips supplied by a minimap broker and the game's own monster tooltips retain their owner's positioning.

The Lua harness covers the top-edge Stay case, attached and detached controls, corner placements, different effective scales, owner changes, and constrained displays. Check actual text wrapping, combat and hover transitions using the [client checklist](../development.md#manual-acceptance-on-forever).
