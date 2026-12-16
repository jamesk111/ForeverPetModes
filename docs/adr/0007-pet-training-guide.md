# ADR 0007 · Share pet training evidence across tooltips and the guide

**Accepted December 8, 2026. Implemented in local preview 0.5.0-preview.8.** Applies to the [Pet Training Guide](../pet-training-guide.md).

The [0.6.0 update](0008-context-and-trips.md) adds zone planning, destination persistence and completion handling. The original decision follows.

The world tooltip answers which ranks this creature teaches. Pet details ask the inverse question for one pet and rank. Use one build-versioned catalog and index it in both directions. Keep fixed rank, family and teacher facts separate from character-specific learned ranks and per-pet observations. A shared evaluator returns the next action, its evidence and any blockers to both views.

The build bundles rank records and compact spawn coordinates. The addon indexes spells and teaching beasts at load time, caches location lists on demand, and creates the guide frames on first use. Mouseover looks up only the hovered creature’s candidate ranks. An offline catalog adds package size and requires review when the game changes, while allowing immediate lookups without another addon.

The player’s chosen training goal records the intended pet separately from the active pet. The active pet changes naturally while learning from a temporary tame. Keep hunter knowledge across that swap, and carry the intended pet’s last-seen facts forward with their observation date. Prefer a visible unknown state whenever the game exposes only a partial or restricted reading.

Present training instructions in a separate on-demand view. The portrait opens it and keeps its hover details. Skill switches retain their direct autocast action. Blizzard’s native UI handles training and taming. The guide consumes observed results, so a canceled or failed action cannot mark an upgrade complete.
