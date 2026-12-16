# Forever Pet Modes

## Project fields

| Field | Value |
| --- | --- |
| Project name | Forever Pet Modes |
| Game and class | World of Warcraft · Addons |
| Flavor and supported game version | Forever · 1.60.1 |
| Primary category | Hunter |
| License | MIT License |
| Project icon | [Project avatar](icon.png) |
| Source | [GitHub repository](https://github.com/jamesk111/ForeverPetModes) |
| Issues | [Bug reports and feature requests](https://github.com/jamesk111/ForeverPetModes/issues) |
| Install file | [ForeverPetModes-v0.6.0.zip](https://github.com/jamesk111/ForeverPetModes/releases/download/v0.6.0/ForeverPetModes-v0.6.0.zip) |

## Summary

A dark-gold hunter pet control HUD, compact strip, hawk timer tracker, and built-in Pet Training Guide with World Map hunting areas for WoW Forever.

## Description

Switch between Solo and Dungeon outside combat, check Growl and stance at a glance, and find your pet’s next upgrade. The guide indexes 155 ranks and maps known teaching locations. Keep the hawk timers visible even with the main panel hidden.

## Start with Solo and Dungeon

1. Summon your pet and put Growl and the stance controls on its pet bar.
2. Outside combat, click **Solo** for Defensive stance with Growl on, or **Dungeon** for Passive stance with Growl off.
3. Click **−** to fold into the compact strip, or click **+** to expand the full panel again. Change stance or toggle individual autocasts directly on either layout without overwriting your saved profiles.
4. Type `/fpm` for profiles, layout and visibility. Right-click an action outside combat for shortcuts. The HUD defaults to hunters only.

![The full dark-gold Pet Control panel with Solo active, Bear's live portrait, HP/XP bars, framed Attack/Follow/Stay commands, Mend/Feed care buttons, and the docked Summon Hawk tracker](https://raw.githubusercontent.com/jamesk111/ForeverPetModes/v0.6.0/docs/curseforge/control-panel.png)

![The compact strip with Solo and Dungeon profiles, pet vitals, clickable stance badge, autocast toggles, and docked Summon Hawk tracker](https://raw.githubusercontent.com/jamesk111/ForeverPetModes/v0.6.0/docs/curseforge/compact-strip.png)

## Pet Training Guide and World Map markers

- Click your pet’s portrait (or type `/fpm training`) to open the **Pet Training Guide**, covering all 32 skills and 155 ranks for Forever 1.60.1.
- Choose **In this zone** for local upgrades. Click **Also teaches** to inspect another skill from the same beast. The guide keeps disputed ranks available for reference and omits unsupported trips. Tracking remembers your chosen teacher.
- Filter by **My pet** or **All skills**, search by skill, beast or zone, inspect rank costs and pet-vs-hunter knowledge, and use **Track rank** to keep your goal pinned through stable swaps and taming trips.
- Click **Show on map** for recorded hunting areas or a trainer who offered the rank this session. **Set waypoint** changes your waypoint on request.
- Hover over wild beasts in the world for teachable rank hints (configurable under **Pet controls → Beast training tooltips**).

![The Pet Training Guide showing Bear's rank progression, Claw rank 5 requirements, teaching beasts with level ranges and zones, and Show on map / Set waypoint / Track rank controls](https://raw.githubusercontent.com/jamesk111/ForeverPetModes/v0.6.0/docs/curseforge/training-guide.png)

## Pet commands, vitals and care

- **Attack, Follow and Stay** display shortcuts from your Blizzard pet bar (or optional addon bindings). Right-click any profile, command or care button outside combat to bind a key.
- **Mend** changes to **Revive** when your pet dies, and dismiss/absence swaps the panel to a quick **Call Pet** portrait card.
- **Feed** opens a tray of edible food from your bags just below the panel. Right-click an item to mark your preferred food.
- **Pet status** shows live portrait, happiness, HP and XP (with toggleable current/maximum numbers). Hover anywhere on the pet badge for full stats, loyalty, diet and autocasts.

## Summon Hawk timers

Each active hawk gets a countdown and shrinking progress bar. Readable timers show the earlier expiry first. Restricted native timers use slot order. `2/2` means both hawks are summoned and `~` marks an estimate. Drag the tracker outside combat or use **Hawk tracker → Save & move tracker** to place it anywhere, and keep it visible even with the main panel hidden.

## Customize the panel

Preview custom profiles and colors in `/fpm`. Mark an autocast rule **If present** to skip it when a different pet lacks that ability on its bar. Pin abilities, choose icons or names, resize the panel or swap minimap clicks. Bundled training catalog data includes its MIT attribution notice (`TRAINING-LICENSE.txt`).

[See all screenshots in the gallery](https://www.curseforge.com/wow/addons/forever-pet-modes/gallery) · [Report an issue or suggest a feature](https://github.com/jamesk111/ForeverPetModes/issues) · [Source code](https://github.com/jamesk111/ForeverPetModes)

## Gallery captions

- [Full control panel](control-panel.png) — Bespoke dark-gold panel with Solo active, Bear’s live portrait, HP/XP bars, commands, care spells, and docked hawk tracker.
- [Compact strip](compact-strip.png) — Folded horizontal strip keeping profiles, HP/XP, clickable stance badge, autocast toggles, and hawk tracker within reach.
- [Pet Training Guide](training-guide.png) — Built-in 32-skill rank guide with pet-vs-hunter tracking, beast level ranges, and World Map / waypoint controls.
- [Pet details](pet-details.png) — Hover the pet badge in either layout to see happiness, experience, loyalty, diet and autocasts.
- [Feed Pet](food-picker.png) — Click Feed to pick edible food stacks directly from your bags.
