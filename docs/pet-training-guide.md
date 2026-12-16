# Pet Training Guide

**Feature specification · December 8, 2026 · Updated for 0.6.0-preview.2 on December 13**

See [the current behavior](../README.md#pet-training-guide), [training evidence](training-evidence.md) and [evidence decisions](adr/0009-evidence-only.md). The acceptance criteria below include live checks still outstanding.

### Preview coverage

Interface 16001 has 32 indexed skills and 155 ranks in this preview, with 356 teaching beasts, 18 pet trainers and 18 cataloged families. The rank-level and location data come from the [pinned TrueshotLodge data](https://github.com/chazlander/TrueshotLodge/tree/6d122f6e925e49b0e30c179917ce1056d9200cd3/data) and the [Petopia Forever ability index](https://www.wow-petopia.com/forever/abilities.php).

The importer retains 416 corroborated beast and rank links. Twenty-one wild ranks have no qualifying route. Trainer pins require an offer observed in this session. A disputed level or cost stays blank. A matching live offer may still establish that a specific pet can learn that rank now. See the [comparison log](training-evidence.md) for the exclusions. End-to-end training and map journeys still require the live client.

A hunter hovering over a wild beast should be able to tell whether it teaches something useful to their pet. A hunter looking at their pet should be able to pick any skill and see exactly how to get it. Ship both directions together, with every obtainable training rank for every supported Forever hunter pet family.

## What the player sees

**On a beast.** Suppose your wolf knows Furious Howl 1, is eligible for rank 2, and your hunter has yet to learn it. Hovering over a qualifying Ghostpaw Alpha adds one line to its normal tooltip: **Teaches Furious Howl 2 · Wolf has rank 1**. If your hunter already knows that rank, the guide records it and stops recommending the tame. Ghostpaw Alpha is a documented Ashenvale source for rank 2. Eligibility in this example is illustrative. [Petopia’s wolf skill and teachers](https://www.wow-petopia.com/forever/abilities.php#furious_howl)

**On your pet.** Click the portrait in either panel layout to open **Training**. Preserve its existing hover details and the absent-pet card’s Call action. Make Training reachable from settings and `/fpm training` when the portrait or panel is hidden. Clicking a skill in the guide opens its ranks. Clicking the existing Growl or Claw switch on the control panel still toggles autocast. The compact strip gains no permanent row or button.

**Inside Training.** The header identifies the selected pet, family, level and available training points. Default to **My pet** with useful next steps first. **All skills** includes incompatible families, maxed skills and passives. Search by skill, beast or zone. Each skill row shows its icon, name, observed pet rank and a supported action or neutral status. Selecting a row reveals every rank, compatible families, requirements, effect, sources and map actions. Ability pins on the combat panel do not filter this list.

**While making the trip.** A player can track a specific pet, skill and rank. The detail view keeps that goal through stabling the intended pet, taming a temporary teacher, learning the rank, retrieving the original pet, and teaching it. Each stage advances on evidence from the game. A tame alone does not complete learning. Swapping pets temporarily does not retarget the goal. Let the player cancel or change it. Keep progress in the guide, without extra HUD space or routine chat messages.

## Launch coverage

The following inventory was counted from Petopia Forever’s level-by-rank index on December 8. Each range includes every integer rank. These 32 abilities and 155 ranks form the reconciliation baseline. Enumerate the target build independently and include any additional obtainable ranks it supports. Record aliases, innate traits, retired spells and duplicate spell IDs separately so they cannot inflate the coverage count. [Petopia Forever ability index](https://www.wow-petopia.com/forever/abilities.php)

| Ranks | Abilities |
| --- | --- |
| 1 | Shell Shield, Trickster’s Dance |
| 1–2 | Lava Breath |
| 1–3 | Dash, Dive, Prowl |
| 1–4 | Arcane Resistance, Demoralizing Screech, Fire Resistance, Frost Resistance, Furious Howl, Nature Resistance, Scorpid Poison, Shadow Resistance, Thunderstomp |
| 1–5 | Dismember, Dust Cloud, Mine!, Pinch, Savage Rend, Sonic Blast, Swipe, Tendon Rip, Web |
| 1–6 | Charge, Cower, Lightning Breath |
| 1–7 | Growl |
| 1–8 | Bite, Claw |
| 1–10 | Great Stamina, Natural Armor |

For each family expose its complete learnable set, including new abilities the pet has never used. Include wild-taught ranks, pet-trainer ranks, starting or automatically granted ranks where verified, family-specific skills, common skills, armor, stamina and all five resistances. Identify innate traits as such if they appear in the client. A passive must remain discoverable even though it has no autocast switch.

## How the guide chooses the next step

Treat three questions independently: **Does this hunter know the rank? Does this individual pet have it? Can each take the required next action now?** A trainer purchase or a hunter learning from a temporary pet can change the first answer while the intended pet still needs training.

| Situation | Player-facing result |
| --- | --- |
| Beast Training offers the exact rank for this living pet | **Teach** names the rank in the current window. A known hunter rank or calculated point balance alone cannot establish readiness. |
| Pet knows this rank or a better one | Show the actual rank. Suppress the upgrade hint for this pet. If the hunter can learn from this newly tamed pet, show that as a distinct task. |
| Hunter needs a wild-taught rank | **Learn from a beast**. List verified teachers. Offer the best eligible local source and the full alternatives. |
| Hunter needs a trainer-taught rank | Identify a pet trainer skill. List a trainer only after observing an offer for the exact rank in this session. Omit unverified prices. |
| Pet lacks levels, points, an active skill slot or a build-specific prerequisite | Show each known blocker and the amount or level needed. Withhold a trip if the intended pet falls short or the necessary point balance or slot data is unreadable. |
| Beast is too high to tame, or only some individuals in its level range are eligible | Use the hovered beast’s observed level when readable. In the directory show the level range and which levels are tameable now. |
| Family cannot learn the skill | Explain the restriction in All skills. Omit the recommendation for this pet. |
| Starting rank or innate ability | Explain how the pet obtains it and whether it can be taught further. A trainer destination requires verified trainer inventory for that exact rank. |
| No pet, pet dead, or another pet is active | Offer catalog browsing or a clearly labeled last-seen pet record. Reserve **Ready to teach** for a live, eligible pet. |
| Knowledge, cost or training data is incomplete | Show the known facts and omit unsupported actions. A missing action-bar slot proves nothing about training. |
| The pet has every currently available upgrade | Show the next verified level unlock, or **Training complete** when all applicable ranks are accounted for. Uncertain ranks prevent the completion claim. |

Choose the highest useful rank the rules actually permit. Check prerequisites per rank. Calculate the points needed for this upgrade using verified client behavior, including any credit for a prior rank and family-specific costs. Distinguish free from unknown. If several upgrades compete for the same points, show the individual costs and refresh after each purchase. The player decides which skill to teach.

## World tooltips and maps

- Default to actionable upgrades for the selected pet. Offer **All teachable ranks** and **Off**. On a beast with multiple useful skills show up to two lines and an extra count. Search by beast name to find eligible trips. Use text as well as color.
- Resolve wild creatures by NPC ID. Two beasts with the same display name can teach different ranks. Suppress hints on player pets, unrelated units or unreadable units. Refresh the tooltip in place when the hovered unit changes and avoid duplicate lines beside other tooltip addons.
- For a rank, group eligible teachers by current zone, then other accessible zones. Distinguish ordinary, rare, elite and instanced sources. Within comparable sources prefer a verified usable spawn, with distance only when the map coordinates are comparable. Show why a suggested teacher is useful. Let players choose another.
- **Show on map** opens the correct zone and floor. A verified spawn gets a marker. A verified roaming area gets an area or labeled possible spawns. A zone-only record opens the zone and says **Exact spawn unknown**. Preserve the player’s existing waypoint unless they explicitly select **Set waypoint**. Apply the same rules to trainers.

## Data and compatibility

Ship a versioned local catalog with the addon. A rank record needs stable skill and rank IDs, localized display data, applicable families, effect, level, training-point cost, prerequisites and acquisition routes. A source record needs an NPC or trainer ID, exact ranks, location evidence, level range and access conditions. Each claim carries its source, revision or observation date, verified client build and confidence. Keep the evidence for the beast teaching the rank separate from the evidence for a map pin.

Build the release inventory by comparing a pinned Forever client inventory, a maintained Forever reference, and direct in-game observations for conflicts. Record the disposition of each discrepancy. Reference sites are useful for checking facts. Redistributed datasets require suitable permissions, provenance and attribution. Build the addon with approved data bundled locally so ordinary use requires no network or companion addon. [Petopia Forever](https://www.wow-petopia.com/forever/abilities.php) · [TrueshotLodge project and data](https://github.com/chazlander/TrueshotLodge)

Save learned hunter ranks per character. Store pet observations against a verified stable identity where available, with last-seen time and source. Two pets named Bear must remain distinct. When identity cannot be established, keep the observation session-local. Mark cached records as last seen. A family-filtered or incomplete scan may confirm individual ranks but cannot erase knowledge observed with another family. Confirm respecs and pet training changes with a fresh authoritative observation before replacing affected pet data. [Forever Beast Training observations](https://github.com/SJLDeveloper/PetTrainingPlus)

Use the game’s native training, stable, purchase and tame interactions. The guide offers information, map navigation and an explicit handoff to the appropriate game UI. Use supported readable data in combat. Defer restricted UI work until available. Training, navigation and tooltip preferences operate independently of Solo/Dungeon rules, native bindings, hawk timers, Feed and panel visibility. See the [design decision](adr/0007-pet-training-guide.md).

## Release acceptance

| Check | Passing evidence |
| --- | --- |
| Catalog completeness | Produce a build-stamped report by rank, family and acquisition route. Every obtainable rank has checked eligibility and at least one verified acquisition route or verified innate origin. Include every verified alternative teacher and trainer in the reconciled source set. Every omitted candidate has a reviewed reason. An unresolved obtainable rank blocks a full-suite release. |
| Catalog integrity | Automated checks reject orphan IDs, duplicate rank aliases counted twice, conflicting family eligibility, invalid floors, out-of-range coordinates, missing provenance, and guessed values presented as verified. Run the inventory comparison again on each supported Forever build change. |
| Correct advice | Table-driven tests exercise every state above, multiple ranks per teacher, skipped ranks, family variants, zero costs, insufficient points, exact thresholds, incomplete scans, and a hunter who knows a higher rank while the pet knows a lower one. |
| Complete journeys | On the target client, demonstrate wild beast → learn → return to original pet → teach, trainer → learn → teach passive, and a verified starting-rank case. Also demonstrate an incompatible pet, temporary teacher, pet swap, reload mid-trip, full stable and missing precise map data. A full stable explains the need for space and leaves all pet decisions to the player. |
| Honest discovery | In-game mouseovers demonstrate a real upgrade, a known rank, a too-high beast, an unknown player history, multiple useful ranks and a non-teacher. Recommendations disappear when completed. Combat restrictions, rapid mouseovers and repeated tooltip builds produce no stale lines or protected-action errors. |
| Existing panel and accessibility | Full and compact panels retain their dimensions and click targets. Hidden panels still permit guide access. Verify keyboard access to the guide, Escape/back behavior, readable localized long names, icon/name preferences, high UI scale and state text without color. |
| Stability and cost | Check fresh installs, saved-variable upgrades, separate hunters, two same-name pets and disabled tooltips. Measure tooltip time and allocations in a populated zone with profiling on. Rapid hover must use an indexed lookup without a full catalog scan, per-frame polling or unbounded cache growth. Run the existing Lua and package suites alongside the new tests. |

**Ready for implementation** means the user flows, catalog contract and acceptance tests are specified. **Ready to release** requires the reconciled build-specific data, automated results and live-client journeys above. Record the tested build, catalog revision and remaining location precision limits in the release handoff.
