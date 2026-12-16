# Forever Pet Modes

Manage hunter pet profiles, commands, health and feeding in **World of Warcraft: Forever**. The panel reads the pet action bar after a click and when the game reports changes. A checkmark and the profile color mark a complete match.

| Button | Pet stance | Growl autocast | Active appearance |
| --- | --- | --- | --- |
| Solo | Defensive | On | Green with a checkmark |
| Dungeon | Passive | Off | Blue with a checkmark |

![The pet control panel with Solo active, Bear at level 35, commands, care buttons, and the docked hawk tracker](docs/curseforge/control-panel.png)

![The compact strip with Solo active, Bear at level 35, clickable stance badge, and autocast toggles](docs/curseforge/compact-strip.png)

Turn off Growl on the pet bar while still in Defensive and both buttons lose their highlight. Select Passive and Dungeon lights up. If you configure two identical profiles, both highlight when their rules match.

## Installation

Version **0.6.0** includes new artwork and modules. Restart WoW after upgrading. Some screenshots show the earlier 0.5.0 design.

### Public release

1. Download **ForeverPetModes-v0.6.0.zip** from the [release](https://github.com/jamesk111/ForeverPetModes/releases/tag/v0.6.0).
2. Close WoW and extract the ZIP into `World of Warcraft/_forever_/Interface/AddOns/`. The resulting file path should end in `AddOns/ForeverPetModes/ForeverPetModes.toc`.
3. Start Forever, enable **Forever Pet Modes** in the AddOns list and log in. Summon a pet. Place its stance controls and Growl on the Blizzard pet action bar.
4. Click a profile with the left mouse button and no modifier keys, outside combat. Hover to preview the target stance and autocast settings. Click the stance row (or compact stance badge) to choose a stance on the pet bar. Click an ability to switch its autocast on or off. Both controls change the current pet and preserve your saved profiles. Type `/fpm status` to inspect the current stance, spell IDs, autocast values and profile matches.

Target client **1.60.1**, interface **16001**. The release screenshots show the panel, compact strip, Pet Training Guide, pet tooltip and food picker in-game. Automated tests cover addon behavior and packaging. The [live-client checklist](docs/development.md#manual-acceptance-on-forever) covers protected commands, combat and persistence.

## Pet Training Guide

![The Pet Training Guide showing Bear's ranks, Claw rank 5 sources, and map controls](docs/curseforge/training-guide.png)

Click your pet’s portrait in the full panel or compact strip. With the HUD hidden, open **Pet controls → Pet Training** in settings or type `/fpm training`. On a wide screen, browse skills and inspect ranks side by side. On a narrow screen, choose a skill and use **‹ Skills** to return to the list.

The book on the portrait distinguishes **Practice** from **Teach** on hover. Practice means the current pet has a skill the hunter can learn. **Teach** appears only while Beast Training reports that exact rank as available to the current living pet. Knowing a rank or having enough points alone leaves the teaching badge off.

**My pet** puts useful ranks first. **All skills** keeps all 32 skills and 155 ranks browsable, including passives and ranks marked **Reference only**. Select a rank for the known requirements and effect. **Choose pet** lets you inspect a saved pet. With no active pet or applicable tracked goal, the guide opens for browsing.

Search by skill, eligible beast or zone. New trips require a complete pet spellbook, sufficient readable points for paid upgrades and space for a new active skill. An upgrade to an existing skill uses its current slot. **In this zone** lists local teaching beasts, with multi-skill trips first. Click **Also teaches** to compare another rank from the same beast. Hovering over a wild beast outside combat shows useful ranks. Under **Pet controls → Beast training tooltips**, **All teachable ranks** also shows reviewed ranks you already know or cannot use. Both modes omit disputed teachers. **Off** hides these lines.

**Show on map** displays recorded hunting areas. **Show zone** means the catalog has no exact spawn. A trainer appears only after the addon has observed that trainer offering the rank this session. **Set waypoint** is the only action that replaces your waypoint. Use the game’s controls to stable, tame, train and spend points.

**Track rank** remembers the pet and chosen teacher through stable swaps. Click the goal to return to it. A missing or disqualified teacher pauses that trip. Select an eligible replacement or click **Stop tracking**. Completed and paused trips release hints for your active pet. A stable pet ID enables persistence across reloads. Other goals last for the session.

The guide omits disputed costs, levels and routes. It contains 416 reviewed teacher and rank matches across 356 beasts. See the [evidence and limitations](docs/training-evidence.md), [live acceptance criteria](docs/pet-training-guide.md) and [evidence decision](docs/adr/0009-evidence-only.md).

## Configure the panel

### Pet Readiness

When you enter a dungeon in Solo, a bright amber ring and a round **!** badge appear around the paw if your living pet needs a change. Hover over the paw to see each difference, such as **Defensive → Passive** and **Growl ON → OFF**. Click **Dungeon** to apply that profile through its usual button. The reminder works in the full panel and the compact strip, even with position locked. You can still drag the paw when unlocked.

Choose your profiles under **/fpm → Pet Readiness**, then click **Save**. Each row accepts a saved profile or **Off**. The original Solo profile is the default outdoors when ungrouped. Dungeons and raids default to Dungeon. If you already changed a built-in profile’s label, stance or rules before upgrading, choose its assignment yourself. Renaming an assigned profile keeps the link. Removing it switches its assignments off.

Right-click the marked paw to dismiss for this pet and visit. The paw clears when your pet matches and lights again after any confirmed mismatch, including manual changes, unless dismissed. Switching pets, dismissing and summoning again, changing the assigned rules or entering a different context starts a fresh check. Reloading the UI also starts a new check. There are no readiness messages in chat, sounds or automatic pet actions.

### Profiles, pet commands and care

**Summon Hawk.** Each hawk gets a countdown and a shrinking bar. The earlier expiry appears on the left when both timers are readable. Native-only timers use slot order. A tilde such as **~11s** marks an estimated duration. When WoW reports a hawk’s slot has emptied, its timer disappears and the other bird keeps its countdown. If the game never identifies a slot for a cast, its estimate runs to expiry. [Tracker design](docs/adr/0004-hawk-timers.md)

**Hawk-only HUD.** Open **/fpm → General**, clear **Show main panel**, leave **Show hawk tracker** checked and click **Save**. Type `/fpm hawks` to hide or show the tracker independently. By default it appears only with active hawks. Enable **Hawk tracker → Show empty hawk tracker** to keep it visible at **0/2**.

The tracker docks below the pet controls or food picker and moves above them near the bottom of the screen. To place it anywhere, open **Hawk tracker → Save & move tracker** outside combat, drag the tracker and release. The `/fpm movehawks` shortcut also opens placement mode. This works with the main panel hidden or locked. Right-click the unlocked tracker to dock it again.

![The hawk tab beneath the panel shows 2/2 hawks, with about 10 and 17 seconds remaining.](docs/curseforge/hawk-timers.png)

Open `/fpm` outside combat. Changes take effect when you click **Save**.

- **Custom profiles.** Click **New profile** under **Profiles** in the settings sidebar. Enter a name, choose a stance and any autocast rules, then click **Save**. A new profile starts in Defensive with every ability set to **Leave alone**. To copy an existing setup, open it and click **Duplicate profile**. **Remove profile** stages removal of a custom profile. **Cancel** discards the draft. The colored preview shows your draft label and active color. Click it to pick a color. The summary shows what will change and which other profiles can match. On a configured skill, turn on **If present** to skip that rule when the ability is missing from the pet bar. Required rules still block the switch when missing. Solo and Dungeon require Growl by default.
- **Skill display.** Under **Pet controls → Skill display**, choose **Icon only**, **Name only** or **Icon and name** (default). Badges share a width across rows and wrap to the available space. Each keeps its ON, OFF or Unavailable label. Hover for the full skill name.
- **Ability pins.** Under **Pet controls → Ability indicators**, select **Pinned abilities**. Scroll to the ability names immediately below and click the ones to keep. Growl stays visible when available or configured. Pins apply to the panel and minimap tooltip and follow trained ranks. **All abilities** is the default.
- **Minimap status.** Hover the enabled minimap button for matching profiles, stance, ability states and happiness. **Custom** means the current stance and autocasts match none of your saved profiles. The tooltip works while the main panel is hidden.
- **Full panel and compact strip.** The full panel has profiles, a stance selector and autocast switches on the left, with pet vitals, commands and care on the right. The header gear opens settings. Click **−** outside combat for a compact strip with profiles, the enabled pet badge, a clickable stance badge, and autocast switches. Click **+** to expand. The strip can put HP below the name, reduce XP to a line, wrap profiles and stack skills to fit. Hover to read exact XP. **Appearance → Icon-only pet commands** controls command labels separately from profile icons. The strip remembers your choice and the full panel keeps its saved size.
- **Attack, Follow and Stay.** Turn on **Pet controls → Pet command buttons** to show the three commands. Each displays the shortcut for its current Blizzard pet-bar slot. For example, if Follow is bound to Ctrl+2, the corner shows the compact key and hovering shows the full name. The shortcut follows a rebind or a slot move. If there is no native shortcut, the button shows its optional addon shortcut, or stays blank when neither is bound.
- **Hover tips.** In both layouts, tooltips look for room outside the controls, allowing extra space only where the open food tray or docked hawks would overlap the tip. When space is tight, they keep the hovered button clear. A tip that cannot fit beside the button stays hidden.
- **Pet details.** Hover over the portrait, name or meters in either layout to see a matching gold-framed card. It shows the live portrait, level, family, matching profiles, stance, health, resource, XP, happiness, loyalty and diet when available. The autocast section includes unpinned skills and distinguishes ON, OFF and unavailable actions. Click the portrait outside combat to open Training. The card closes when the pointer leaves and does not capture clicks. Turn off **Pet controls → Pet badge and happiness** to hide the badge, hover card and minimap mood.
- **Health and care.** The green HP bar aligns with the pet name and the purple XP bar with the level. Both show current and maximum values by default. Clear **Pet controls → Show health and XP numbers** for slimmer bars. The XP bar appears when the pet has an XP target. With **Pet care buttons** enabled, the left care button offers Mend for a living pet, Revive for a dead pet and Call for an absent pet as you learn those spells. One shortcut follows all three. Click **Feed** outside combat to open the food picker just below the panel. Click an item icon to feed one piece. The count combines usable stacks of that food in your bags. Right-click a food to mark or clear your favorite for this hunter. The star follows the item after bag sorting without changing the tray order. Hover for the bag tooltip. Click Feed again to close the picker. Dismissing your pet replaces the entire panel with its portrait and **Call <pet name>**. Click anywhere on the card to summon it. Shift-click for Revive if its corpse has disappeared. The panel returns to its previous layout when your pet appears. The card remembers the last known pet per hunter and shows **Call Pet** until it learns a name. **Hide without a pet or care action** keeps the panel accessible when Call or Revive is available. Manual hide, class and instance settings still apply.
- **Profile spacing.** Adjacent profiles share a continuous row at button spacing 0–4. Choose a larger value under **Appearance → Button spacing** for separate buttons. The active checkmark and saved profile colors work with either style.
- **Keyboard shortcuts.** Outside combat, right-click a profile, pet command or care button. Select **Bind a key…** and press a key, or choose **Unbind** beside an existing shortcut. Escape cancels. Replacing another action requires clicking **Replace**. When the menu names a Blizzard pet-bar slot, the change also applies to that native slot. Profile shortcuts use unmodified keys outside combat. Solo and Dungeon start as favorites 1 and 2. A custom profile can bind directly. Favorite shortcuts follow the owner of that favorite. WoW’s **Options → Keybindings → AddOns → Forever Pet Modes** also lists the commands, care actions and favorites.

### General settings

Type **`/fpm`** outside combat. The settings header shows the version loaded by the client. Include it when reporting a bug. Choose a section in the sidebar or select a profile by name. Check a box to enable an option. Open a dropdown to see the available choices. **Hunters only** is enabled by default, including on upgrade. Clear it under **General** to use the addon on another class. The settings command remains available on every class. **Save** applies all pages together. **Cancel** or Escape discards the draft. **Reset to defaults** stages the original position and both default profiles for review before saving.

| Page | Controls |
| --- | --- |
| General | Main panel, hawk tracker and minimap visibility, minimap clicks and visibility rules |
| Appearance | Button size, panel scale, layout, lock, spacing, borders and colors |
| Pet controls | Commands, care buttons, happiness, confirmation sound and ability display or pins |
| Pet Readiness | Preferred profiles for solo outdoors, dungeons and raids |
| Hawk tracker | Visibility while active or empty, and tracker placement |
| Solo / Dungeon | Button label, pet stance, ability names and icons with three autocast choices |
| Profile → Advanced | Active color, icon file ID and raw spell-ID rules |

The minimap button is visible by default on Hunters. Change **General → Show minimap button** and click **Save** to show or hide it. Saving **Reset to defaults** turns it back on. Outside combat, left-click the bubble to hide or show the Solo/Dungeon panel. Right-click opens settings. To swap those actions, set **Toggle main panel with** to **Right-click** and save. The tooltip shows your current controls.

A manual hide persists across reloads. Check **Show main panel** in `/fpm` to restore your usual visibility rules, even with the minimap button disabled. EnhanceQoL’s minimap button bin can collect the launcher alongside your other icons. With no collector, drag the bubble along the minimap edge to reposition it. The angle is saved account-wide. The bubble follows **Hunters only** and remains accessible when pet or instance filters hide the main panel.

Outside combat, drag the top strip to move the panel. In compact view, the gold medallion forms the left edge. Drag the paw or the space immediately above or below it to move the strip. The frame extends from behind the paw and the hawk tracker stays aligned with the outer edge. The pet details card uses the full panel’s round paw between two gold branches. A small handle marks the strip when the title is hidden. Drag the full panel’s bottom-right corner to change its width and height. Skill badges reflow and the panel keeps enough height for its contents. A close-up of the bear sits behind the green banner. Making the panel taller reveals more of its shoulder below the skills. The paw keeps its size. Right-click the corner to restore automatic sizing. **Lock position** also locks the panel size. Set background opacity to `0` for a transparent panel. Position and settings are account-wide and saved by WoW on a normal logout or `/reload`.

Each ability has three choices. **Leave alone** preserves the current setting when you click the profile. **Turn on** and **Turn off** explicitly set autocast. For example, leave Bite alone on both tabs, turn Growl on for Solo and turn it off for Dungeon. Saved abilities stay editable when switching pets. Hover a live indicator to see which profiles control it. Growl stays first, and the other indicators wrap to fit.

Advanced ability rules use a comma-separated list such as `2649=on, 17253=off?` (Growl required, Bite optional). Use `/fpm status` for IDs on your current pet. Leave the field empty to manage stance alone. A rule can match another rank by the localized name of its configured spell ID. An ability must support autocast and be present on the pet bar. Put the corresponding ability there or edit the profile if you change pets.

## Clicks and combat

The addon builds an out-of-combat click from the current stance slot and the localized names of the required abilities. It requests explicit autocast on or off, so repeating a click preserves the intended setting. It checks the entire configuration before binding a button. A dimmed profile indicates a temporary combat or modifier lock. An amber **!** marks a problem that needs attention, such as a missing required skill or incomplete switch. Hover for the specific reason. The addon checks the current pet, stance slot, native button and all required abilities again at click time. If a large macro exceeds the byte limit, it drops commands whose requested state already matches. Restoring a required ability clears its warning automatically.

If the client accepts only part of a click, the addon reads the result. The buttons reflect the result as the addon rechecks the live bar for up to 2.2 seconds. A partial match leaves both default buttons inactive. If the switch remains incomplete, compare the live rows with the target in the button tooltip. In combat, use the Blizzard pet bar. Highlighting continues when readable, and unavailable or restricted data clears the highlight. Zoning and leaving combat refresh visibility and bindings. All pet actions require a fresh player click.

## Architecture

[ADR 0008](docs/adr/0008-context-and-trips.md) explains the live status, compact sizing, conditional rules, food preference and trip planning changes.

The TOC loads twenty Lua modules into a shared addon-private namespace. [Tooltips](docs/adr/0014-tooltip-placement.md) measures available space around the controls and places hover text away from click targets. TrainingCatalog supplies versioned skill and teacher records. Training observes pets and hunter knowledge. TrainingMaps resolves sources, and TrainingGuide builds the searchable views on first use. Defaults supplies configuration data. PetState reads the pet bar and current pet. Profiles compares that snapshot against each profile. SecureActions prepares profile clicks and verifies their results. [Readiness](docs/adr/0013-pet-readiness.md) checks the applicable profile against the prepared button and live pet state. It shares PetCard’s hover layout and the existing paw in both views. UI lays out and moves the panel. Indicators draws the ability switches and pet badge. It passes the space left after wrapping to UI, which [fits the banner and bear](docs/adr/0012-panel-art.md) around the controls. PetCard draws the [portrait hover card](docs/adr/0010-pet-card.md) and updates its meters from the same events. The two panel layouts share live controls and bindings. See the [compact layout and manual controls decision](docs/adr/0006-compact-strip.md). PetControls configures command buttons, their binding labels and the contextual care spells. Hawks reads summon slots and player casts for the optional badge. FoodPicker filters carried items for the current pet and targets the chosen bag slot on click. ButtonBindings handles context menus, key capture and saving. WoW loads the optional shortcuts from Bindings.xml. Settings groups controls by task and validates draft edits and saved values. See the [settings design](docs/adr/0005-settings-navigation.md). Minimap registers the launcher with LibDataBroker and LibDBIcon when available and supplies a standalone button otherwise. Core handles class visibility, the addon lifecycle and event-driven refreshes. See the [pet controls design](docs/adr/0003-pet-recall.md) for the binding and visibility decisions.

The compatibility research and Blizzard policy review are in [ADR 0001](docs/adr/0001-forever-secure-actions.md). A version tag publishes the tested ZIP to GitHub and submits the same bytes to CurseForge. See the [release design](docs/adr/0002-tagged-distribution.md) and [development guide](docs/development.md#publishing) for setup, verification and recovery.

## Run checks and build a ZIP

From the repository root with Lua 5.1 and Python 3 installed, run

```bash
lua5.1 tests/run.lua
python3 -m unittest discover -s tests
python3 tools/package.py 0.6.0
```

The packager expects the version in the checked-out TOC and writes the ZIP to `dist/`. There are no runtime dependencies beyond the game client.

## Troubleshooting and shutdown

If both hawk timers appear late, type `/fpm hawkdebug` before the pull. Summon the hawks and type `/reload` after combat to save the report. It records tracker events, slot availability and display choices for that fight in the character’s ForeverPetModes.lua SavedVariables file. Restricted fields are recorded as “restricted.”

- **Missing from the AddOns list.** Check the Forever folder and exact TOC path above. Fully restart the client after adding a new addon. Compare the installed interface using `/run print(select(4, GetBuildInfo()))`.
- **Panel missing.** Open `/fpm`, check Hunters only, no-pet, combat and instance visibility, or stage a reset and save.
- **No amber paw.** Check that a profile is selected for the current context. Try outside combat with no modifier held. A matching profile or prior dismissal keeps the paw quiet. A missing required ability, failed switch or unavailable stance can block a suggestion. Hover the profile for details. Grouped outdoor play, PvP instances and unknown pet or instance state are excluded.
- **No training prompt.** Select the intended pet. A partial spellbook, missing offer or disputed route can leave a rank visible without a recommendation. Open Beast Training with your living pet to see its current offers.
- **Gray buttons.** Read `/fpm status`. A dead or missing pet, unavailable ability, partial match or restricted value can leave both inactive. Add the missing stance or spell to the native bar. Unknown stances remain unmatched.
- **Stance failed to change.** Select it on the Blizzard pet bar. If an autocast rule also differs, right-click the indicated ability there. Status should update after the native event. If another addon replaces the bar, reproduce with the default UI.
- **Disable or remove.** Disable Forever Pet Modes in the AddOns list and reload, or exit the game and remove its addon folder. Reset and save in `/fpm` first if you want the account settings returned to defaults.

Forever Pet Modes is free and distributed under the [MIT license](LICENSE).
