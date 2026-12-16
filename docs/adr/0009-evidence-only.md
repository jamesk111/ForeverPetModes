# ADR 0009 · Require positive evidence for training advice

Accepted December 13, 2026 for 0.6.0-preview.2. This replaces the provisional recommendation behavior in [ADR 0008](0008-context-and-trips.md).

## Decision

A player may spend time traveling, use stable space or spend training points based on one line in the guide. When a claim is missing or disputed, the guide keeps the rank accessible for inspection and omits the affected action. There is no switch that turns guesses back on.

### Catalog

The importer reads the pinned data and a [reviewed list](../../tools/training_evidence.lua). Each approval names a rank, its spell identities, applicable families and the teacher IDs accepted for that rank. Beast evidence binds the ID to its name, family, level range and area. Only the matching map is retained. When an upstream field changes, generation fails for a previously approved value. A new NPC link alone grants no approval. The [comparison log](../training-evidence.md) documents the boundary between reference agreement and live observation.

### Player evidence

Training.lua separates an observed skill, a confirmed acquisition route and an offer to teach a specific pet. A positive Beast Training service may establish the last one alone. The player can see a supported action without the addon filling in a disputed price, minimum level or trainer. Pet changes and closing the service window invalidate offers. An observed pet trainer offer applies to that trainer and rank for this session only. A trainer directory entry on its own cannot populate the map.

The creature tooltip and zone planner use the same filtered reverse index. A new trip requires an observed missing hunter rank, sufficient readable points for a paid upgrade and evidence of space for a new active skill. A pet with four observed active skills can still upgrade one of them. An offer from the exact trainer supersedes assumptions about passive purchase order. The guide, saved goal resolution and click handlers share the same eligibility check. An invalid destination leaves a paused goal that can be cleared or repaired by choosing an eligible replacement. A completed or paused goal cannot redirect world hints. With no active pet or applicable tracked goal, the guide opens for browsing. Saved pets require explicit selection.

## Consequences

The index remains complete by rank. The set of suggested trips is smaller. Closing Beast Training can clear the teaching badge even if a pet still has enough points. A matching practice skill can still light the book, with a separate verb. Missing service data, unreadable spellbooks or conflicting rows cannot be turned into a readiness claim. No runtime network access, extra automatic pet commands or persistent trainer database are needed.
