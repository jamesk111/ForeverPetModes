# Training evidence for Forever 1.60.1

## December 13, 2026 review

We compared the [pinned TrueshotLodge data](https://github.com/chazlander/TrueshotLodge/tree/6d122f6e925e49b0e30c179917ce1056d9200cd3/data) with the [Petopia Forever ability index](https://www.wow-petopia.com/forever/abilities.php) for interface 16001. The project distributes the pinned catalog under its existing attribution. The [review record](../tools/training_evidence.lua) identifies the permitted subset. These checks establish agreement between published references. We have no live capture for every combination.

| Inventory | Preview.2 behavior |
| --- | --- |
| 32 skills and 155 ranks | Every rank remains accessible under **All skills**. |
| 470 distinct beast candidates before review | 356 beasts remain, with 416 accepted links across 87 wild-taught ranks. |
| 21 wild ranks without an accepted route | Reference only. Neither world tooltip mode can promote them. |
| 47 trainer ranks and 18 trainer locations | A trainer pin requires an observed offer for that exact rank during the session and a matching faction. Growl 1 and 2 have no assumed trip. |
| 11 disputed TP costs | Omit the cost for Dismember 1–5, Sonic Blast 1–5 and Trickster’s Dance 1. No zero fallback. |
| One disputed pet level | Omit the level for Shadow Resistance 4. Do not use either 40 or 50 to recommend it. |

## How links qualify

Match the skill and rank, pet level, cost and normalized family list. For a wild source require an unambiguous exact beast name, matching family, both endpoints of its level range and a shared zone. Use the pinned NPC ID and spell IDs. Accept only the matched area and associated UI map. Coordinates describe recorded locations from the pinned catalog. They cannot tell whether a beast is present now.

The previous comparison found 25 ranks with different earliest teacher levels and 67 beasts with a disputed range endpoint. A mismatch can be specific to one teacher. For Claw 5, Vile Sting qualifies and Low Plains Buzzard does not. The minimum in the guide applies only to retained teachers. A second map or another rank on the same beast needs its own evidence. The exclusions for Savannah Patriarch teaching Cower 4 and the level 61 targets remain in force.

The 21 wild ranks without a qualifying route are Charge 4, Dismember 1–5, Lava Breath 1–2, Lightning Breath 1, Mine! 2, Pinch 4, Savage Rend 1 and 4, Sonic Blast 1–5, Thunderstomp 4, Trickster’s Dance 1 and Web 5. Lava Breath also lacks family information. A readable offer for the matching living pet can show **Teach** when an exact spell and eligible family are known. It never establishes a wild source.

The previous Dash implementation treated some families as free. Until a family exemption is confirmed, those combinations have no TP amount or personalized trip. The [Forever training reference](https://www.wow-petopia.com/forever/training.php) describes credit for earlier ranks. The guide shows the difference only when both costs are known. A calculated cost cannot activate the teaching badge.

## Updating the review

1. Record the build, date, family, pet level, current rank, hunter knowledge and exact trainer or creature ID. For a cost change, record TP before and after the purchase. For a wild source, establish the taught rank separately from its location and observed level.
2. Reconcile the pinned data and the independent listing. Approve individual matches in [the review table](../tools/training_evidence.lua). Preserve missing fields as nil. A change to the observed identity, level, cost or zone requires fresh review. Do not generate approvals from the pinned dataset alone.
3. Run the [importer](../tools/import_training.lua) into a temporary file. Review its diff before replacing the catalog. Update inventory tests and this log. Follow the [development checks](development.md) and [decision record](adr/0009-evidence-only.md).
