# ADR 0010 · Draw the portrait hover card with a dedicated frame

Accepted December 14, 2026 for 0.6.0-preview.3.

## Context

The portrait has to show the same information in a compact strip and a full control panel. Long diet lists, localization and missing pet data make a fixed grid unreliable. The portrait also opens Training, so hover content must leave the underlying click target accessible.

## Decision

PetCard owns one noninteractive frame under UIParent. It uses the existing sliced panel and edge textures, the paw crest, the live pet portrait and game-provided ability icons. No global tooltip styling or hooks are required. Indicators owns the hover, leave, hide and click events. The card closes before a click opens Training.

The header and diet use the measured height of wrapped text. Autocasts use two equal columns when adjacent names fit. Other rows use the whole width. Text distinguishes ON, OFF and unavailable states. Hidden rows are reused. The layout compares the space around the panel in UIParent units, prefers an open side, and falls back to vertical placement, scaling and screen clamping.

The card consumes the current pet snapshot and existing training verdict. It makes no training decisions. Isolated health, power and XP events update visible meters. The card only lays out the remaining sections again if the meter area changes height or a full update arrives. Protected health values use the same native display calls as the badge. Lua never derives a health fraction or measures protected text. Missing values leave no empty rows.

## Tradeoffs and verification

The addon is responsible for fitting text, choosing an anchor and hiding its own frame. Standard item, world, ability and minimap tooltips retain their existing behavior. The Lua harness checks the frame geometry, pooling, restricted data, both layouts, clicks and changing pet information. Actual game fonts, portrait rendering and combat behavior require the [client checks](../development.md#manual-acceptance-on-forever).
