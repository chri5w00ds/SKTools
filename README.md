# SKTools

A set of interface tools in one addon for **WoW Forever**.

| Part | What it does |
| --- | --- |
| Profession DB | Search materials and mobs, pin their locations on the world map and minimap (Leatherworking, Tailoring data) |
| Action Bar | Tints action bar icons when out of range or short on mana, rage, energy or focus; bars that hide until hovered |
| Nameplates | Enemy nameplates with quest counters, quest-starter icon and rare glow, class sets (combo points, Hunter range crescent, skill icons, Shaman totems), GCD meter |
| Resource bars | Our health, power and cast bars (with a swing timer), their colours, and a pet frame |
| Cooldowns | Our own panes for Blizzard's Cooldown Manager |
| Widgets | Personal and missing class buff icons |
| Button Box | Gathers the buttons other addons put round the minimap into one box |

## Look

The settings window and the Profession DB window use classic WoW chrome with Forever's cleaner
spacing: stone dialog border and title plate, red panel buttons, classic tick boxes, sliders
and tabs. It is built from the game's own templates and texture files, each checked first; a
control whose art this client lacks is drawn flat instead. The bee logo (`Media/Logo.tga`,
`Media/LogoSmall.tga`) is the button on the minimap, the AddOns-list icon and the settings window's
corner portrait.

## Use

- **`/skt`**, the bee button (right-click) or the AddOns drop-down opens the settings window, with one
  tab per part. `/skt db | mouseover | quests | widgets | keybinds | cooldowns | resources | nameplate | buttons | profiles` opens a tab directly.
- **Profession DB window**: the book button on the world map, a right-click on the minimap
  button, or `/skt map` (`/skt map <text>` searches). Opened while the world map is up it sits beside
  the map in a narrow layout and closes and re-opens with the map; opened on its own it is the
  full two-column window. `>>` / `<<` in its title bar switches layout.
- Commands for some parts: `/skt map help`, `/skt marks help`, `/skt range help`. `/skt debug <part>`
  writes what a part sees to the report log (`/skt log`). `/skt help` lists everything; `/rl` reloads.

## Minimap button box

The **Button Box** tab gathers the round buttons other addons add to the minimap into one box.

- The bee button sits centred on the minimap's left edge and stays there. Left-click opens the box
  beside it. Every button in the box is the bee's size.
- **Order:** Alphabetical, or Manual, where you drag the buttons inside the box into your own
  order. A button that turns up later goes last.
- **Layout:** "Icons wide" fills rows of N left to right; "Icons tall" fills columns of N top to
  bottom.
- **Which buttons:** the list on the right shows every button found; untick one to leave it
  on the minimap. The old stand-alone SKTools minimap button is gone: the bee button replaces it. Blizzard's own buttons (tracking, mail, calendar, zoom...) are never touched.

Buttons are only moved, never changed, and go back exactly as they were when you untick them. `/skt buttons` opens the tab. The box settings are always account-wide.

**Bee button:** always on screen, centred on the minimap's left edge (it cannot be moved). Its clicks:

| Click | Does |
|---|---|
| Left-click | **Bee Button Box**: open / close the box |
| Right-click | **SKTools Settings**: open the settings window |
| Shift+left-click | **Toggle Mouseover**: the action bars hide until hovered, or all show |
| Shift+right-click | **Toggle Widgets**: the buff widgets and PvP icon hidden or shown (settings kept) |
| Ctrl+left-click | **Cooldown Manager**: Blizzard's Cooldown Manager settings |
| Ctrl+right-click | **Unlock UI**: unlock / lock the panes, resource bars, pet frame and widgets |

## Nameplates (Plates tab)

Version 2.0 redraws every enemy nameplate with its own square-edged frames. Blizzard's plate is not replaced, only made invisible (health bar, name, cast bar, level, highlights); its buff and debuff rows, raid marker and widgets stay. "Use these nameplates" on the **Plates** tab puts Blizzard's look straight back.

- **Health bar:** rounded corners, thin silver border, a light-to-dark gradient. Name on the left; percent over value on the right.
- **Colours:** bosses purple, casters light blue (mage, warlock, priest, shaman and druid NPCs), everything else green. Enemy players use their class colour, friendly units are grey-blue, tapped mobs grey. All of them can be changed.
- **Your target:** 20% bigger, with a thicker white border (both are settings).
- **Cast bar:** under the health bar with the spell icon on the left, then the spell name and the time left. Yellow normally, deep orange when the cast is aimed at you.
- **Level box:** to the right of the bar, crossed swords over the level. The quest kill count sits above it (diamond marker) and the loot count below it (purse marker); the quest-starter icon sits outside it on the right.
- **Left of the bar** (all scaling with the target): combo points (Rogue, Druid) or the Hunter range crescent, on the same arc. Left of those: Shred over Claw, almost touching, with the Bite / Shifting Power icon laid over the middle of the pair, leaving 30% of each showing.
- **Crowd-control icon:** Blizzard's shared CC icon is moved under the cast bar.

If something looks wrong in the game, `/skt debug plates` (or "Debug to chat" on the Plates tab) lists what the game gave us: which API calls exist, what Blizzard's plate holds, and whether the cast bar has a timer. Forever can hide health and cast values from addons; they are only ever handed to status bars and text, never compared.

## Feral cat: Claw and Shred icons

On a Druid in Cat Form, two icons sit by the target's level box: **Shred** directly above it
and **Claw** directly below it. Each is as wide as the level box and the same distance from it
on both sides ("Gap from the level box"). The five combo points sit to the right of the box:
the middle one stays where it always was and the other four curve in towards it, about 2 px
apart and never touching ("Tight cluster" on the Combo panel switches that off for the old wide
arc). Blizzard's shared CC icon moves to just under the Claw icon while they show. "Beside the
level badge" off puts the two icons side by side under the health bar instead.

An icon only shows while its skill could be used right now, and only in combat ("Hide when not
ready" and "Only in combat" on the Cat skills panel; untick the first to keep grey, dimmed icons
for skills you cannot cast). An icon is lit when its skill could be used right now:

- **Energy:** asked of the game itself, so talents and procs that make a skill cheaper
  are already counted.
- **Range:** the skill's own melee range check on your target.
- **Cooldown:** the global cooldown does not count against it.

Lit means full colour, a bright rim, a soft glow and a gentle pulse. Not ready means a grey,
dimmed icon with no rim, so the two states differ by more than colour. "Hide when not ready"
removes the dimmed ones. Horizontal / Vertical / Icon size / Gap sliders and Claw, Shred,
Glow and Pulse switches are on the Nameplate tab under **Cat skills**; `/skt nameplate` opens it.
Shred's "must be behind the target" rule is not something addons can read, so it is not
part of "ready".


## Feral cat: Ferocious Bite / Shifting Power icon

A third icon sits to the left of the target's health bar (Druid, Cat Form, attackable target; shown in combat only, like Claw and Shred).

- **Ferocious Bite** shows with 5 combo points and full energy.
- **Shifting Power** shows with 5 combo points when it is learned, off cooldown and affordable, and casting it would take you to full energy for a Bite. The check is: current energy + the energy Shifting Power gives + the energy you regenerate during the global cooldown that follows >= maximum energy.
- The global cooldown is the spell's own, shortened by your spell haste (never below 0.75 s). Regeneration is the rate the game reports, which already includes haste.
- The energy Shifting Power gives is read from the spell's description. If it is not read correctly, set it with the "Energy from Shifting Power" slider on the **Bite** tab.
- `/skt` > Nameplate > Bite: position, switches, reset and a debug print that shows exactly what the check saw.

Combo points and energy may be hidden by the game in some situations; if they are, the icon stays off rather than guessing.

## Hunter range crescent

Your target's nameplate shows how far away it is, in the spot the combo points use for Rogues and
Druids: a crescent, **green** in shoot range and **red** in melee range (it pulses, so the two differ
by more than colour). In the dead zone and out past shoot range there is no crescent. It only shows
for a Hunter with a bow equipped; a gun or crossbow hides it.

Silver border, dome shading, a glow in the zone colour and a dark outline can each be switched off.
On the game's own nameplates Blizzard's shared crowd-control icon is moved aside while the crescent
shows ("Move CC icons aside"). Position, size, colours and the range settings are on the Nameplate
tab under **Range crescent**. `docs/HunterBar.md` describes how the range detection works.

## Resource bars

The **Resource bars** tab (after Nameplates): your health, power and cast bar in one block under your
character, with its own on / off (off in Berry Mode until turned on there). It can replace Blizzard's
personal resource display and cast bar, show a Druid's energy in caster form, and carry a swing timer
along its top line. Sizes are in grid boxes. A second page sets the bar colours and shading (the pet
frame uses them too); the third is the pet frame. Move the bars with the bee button's unlock.

## Pet frame

Your pet in the resource bars' style (Resource bars tab, Pet frame page): its name above; its health with
its level at the left end and its mood at the right - a face that smiles (happy), is straight (content)
or frowns and pulses (unhappy); its power; and a thin experience bar. Its
debuffs sit in a row above (border by type, time left under each), its skills from the pet bar below
with their cooldowns, in the pet bar's order (arrange the pet bar to arrange them); autocast ones
sparkle. Hover anything for the game's tooltip; click a skill to turn
its autocast on or off; right-click the mood face for the pet's menu (Dismiss, Rename...), as on the
game's pet frame. The pet bar stays as it is. Free-standing: move it with the other panes. The game's pet
frame steps aside while it shows. A dead pet shows a big red "DEAD" over empty bars until it is revived; a
dismissed pet hides the frame. Off in Berry Mode until turned on there.

## Profiles

Settings are account-wide as standard: change something and every character has it. On the
**Profiles** tab a character can be given its own copy instead (it starts as a copy of the
account-wide settings), switched back, or have settings copied either way. Each switch reloads
the interface. The minimap button, window positions and what the addon has learned (quest-starter
mobs) are always shared; tracked map pins and seen quests are always per character.

## Adding a profession

Data files live in `Modules/ProfessionDB/Data/` and call
`SKToolsProfessionDB:RegisterModule(key, { name, categories, items, mobs, zones })`. Generate one with
`tools/build_module.py <profession> <output .lua>` and add it to `SKTools.toc`.

## Data and licence

- Loot, skinning and recipe data: [CMaNGOS classic-db](https://github.com/cmangos/classic-db) (GPLv3).
  Chances are vanilla 1.12 values and may differ on Forever.
- Spawn points, vendors and quest-starter drops: [QuestieDB](https://github.com/Questie/QuestieDB) (GPLv3).
- Minimap pins: HereBeDragons (a private, minimap-only copy; the world map pins are SKTools' own).
- Flight masters and flight lengths (the flight timer's estimates): Polestar's TravelData.lua, generated
  from the Blizzard Classic Era and WoW Forever client tables (GPL-3.0-or-later).
- The Hunter range bar is based on RangeBar (Hunter) by AlwaysFourth (MIT, see
  `LICENSE-RangeBar-MIT.txt`).

Because of the GPLv3 data, the combined addon is licensed GPLv3 (`LICENSE.txt`).

## Changes
- 3.38.0: Flight timer: a route you have not flown yet is counted down from an estimate instead of counted up - the length of the shortest chain of flights from Polestar's flight data (67 flight masters, 288 flights, your faction's only), at the speed your own learned flights show (30 yards a second until you have one). Estimates show a ~ and "estimate"; on landing the real time is learned and used from then on. /skt debug flight shows the data and the speed in use. New file Modules/Widgets/FlightData.lua (a full game restart needed).
- 3.37.0: Buff widgets: a Healer profile. The personal buffs' side slots have two profiles, Normal and Healer, each with its own buffs (Healer starts as a copy of Normal), and each slot says who it is for: you or your tank (as before), tank only, or you only - so Thorns can light up only when the tank loses it while you heal. The profile follows the group finder's role (Healer: Healer; Tank or Damage: Normal; no role: left as it is), which can be turned off; switch by hand with the Normal / Healer buttons on the Widgets tab or /skt healer.
- 3.36.0: Focus frame (Resource bars > Focus frame): your focus in the pet frame's size and colours - name right-aligned above, health (level at the left) and power, and a cast bar under them only while it casts, as on the nameplates (yellow, deep orange when aimed at you, the icon at the right end with the spell's name, the colour receding to it). Your debuffs on it above and the buffs it cast on itself below, both right-aligned; a buff that makes it immune or turns your damage away (Divine Shield, Ice Block, Blessing of Protection, Deterrence...) gets a gold border and a gold shield. The game's focus frame steps aside meanwhile. Off in Berry Mode until turned on there.
- 3.35.18: Hunter class bar: three pips spanning the combo points' width - Melee (red), Dead (yellow), Shoot (green), each lit only in its zone and black otherwise (all black out of range), with the combo points' frame and outline. Melee range marks (new, Nameplates > Level box): a short red mark mid-side in an enemy's level box while you are in melee range, between the 30-yard brackets and clear of the level number; for Warriors, Rogues, Hunters, Druids, Paladins and Shamans; off in Berry Mode until turned on there.
- 3.35.17: Class bar: the combo pips' and Hunter sections' dark outlines no longer run together into one black bar; they are spaced with a clear gap of two pixels or more between them (whole pixels, so the gap holds as the plate moves).
- 3.35.16: Druid: the Bear Form Growl countdown on the combo pips is removed (its white dots and colour setting too). The pips now show in Cat Form only, so combo points built in Cat Form no longer follow you into Bear Form; the debuffs drop back to the bar outside Cat Form, and the designer's Bear Form set has no pips.
- 3.35.15: Nameplates: when Blizzard's own debuff row stands in for ours (auras hidden from addons) it is resized and moved; that is now undone exactly when the plate goes back to the game (a friendly player, another unit, or auras readable again). Before, the resized row stayed on the plate, so a friendly player's debuff could show huge.
- 3.35.14: Hunter range sections: just Dead and Shoot (Melee and Far removed, so in melee range and out of range neither is lit). Dead is lit red (the old melee red; a saved grey Dead is switched over), with the glow. The melee pulse and its setting are gone.
- 3.35.13: Class bar flicker as plates move: the Hunter sections and combo pips are laid on whole screen pixels from one origin (frame and outline exactly one pixel each), so their thin box frames no longer jump between 0, 1 and 2 px as the plate moves. Their level is kept above the bar every frame without laying them out again (the game re-sorts plates as they move), and the sections are only repainted when the zone or a look setting changes.
- 3.35.12: Hunter range sections: "Dead zone" is labelled "Dead" on the bar.
- 3.35.11: Removed the loot roll mover (Widgets tab, Unlock UI, /skt debug loot); its saved settings are cleared and the game's roll window is left to the game.
- 3.35.10: Chat hover: finds the chat window's background even where the game does not name its pieces, and sees the mouse on the window's button strip and through the frame's own mouse-over check; /skt debug chat says how it found the boxes, their opacity now, Berry Mode and whether it sees the mouse.
- 3.35.9: Class bar (combo points, Hunter range sections): 30% of its height now lies over the health bar instead of half; the debuffs lift to match.
- 3.35.8: Chat hover (Widgets tab): the chat window's background and tab boxes fade darker while the mouse is on the chat (25% idle, 75% on it, both sliders) and fade back when it leaves. The text and the box you type in are left alone; off, the game's own chat opacity is put back. Off in Berry Mode until turned on there. /skt debug chat.
- 3.35.7: Class sets: the big icon (Bite, Primal Bite, the centre and right-hand big icons) is set in front of the small pair every time it is placed. Nameplates: aggro red is checked again when the game sends threat news about you or a party member rather than the plate, and every half second as a backstop. Loot rolls: once moved, put straight back whenever the game lays them out again (in combat, as the action bars change).
- 3.35.6: Flight timer: routes flown before are no longer timed again. A moment off the taxi mid-flight (a loading screen, a hiccup) no longer ends the flight; a reload mid-flight keeps the route; where the flight master gives no current node, the zone you stand in names the take-off point. /skt debug flight lists the learned routes and what the last flight saw.
- 3.35.5: The level number moved back to 1 px right of the box's middle (3.35.4 put it too far right).
- 3.35.4: The smoke behind the combo points is even along the row (it was strongest in the middle), and the Hunter range sections have it too ("Smoke behind" in their settings). The level number is centred in the level box as it looks (it sat a little left).
- 3.35.3: A soft dark smoke behind the combo points on the bar, so the red pips stand out on a red bar when you have aggro ("Smoke behind" on the combo points' settings; 0 = off).
- 3.35.2: The combo points now really sit on top of the health bar (their layers were still set from where the frame started, under the bar). The GCD meter is removed from the plates entirely (dial, settings and timing). The name and the elite dragon are back where they were (the dragon left of the name, which moves right for it). The 30-yard brackets in the level box are twice as thick.
- 3.35.1: The combo points and the Hunter range sections now sit on top of the health bar (their layer follows the bar's own, not the nameplate's). More contrast: a solid black outline, a silver frame shaded light to dark, and the lit colour bright at the top and deep at the bottom.
- 3.35.0: Nameplates rework. The swing timer strip is gone from the plates (its timing still drives the resource bars' top line). A class bar sits over the top edge of your target's health bar, centred and a little narrower than the bar: combo points as red pips in a silver frame (Rogue, Druid), or for a Hunter four range sections - Melee, Dead zone, Shoot, Far - that replace the crescent, the zone you are in lit and named. Your debuffs sit above it. The GCD sweep has moved off the level box to a round dial at the left end of the bar; the name is centred, with the elite dragon faded behind it. Removed files: the crescent textures in Media.


3.34.3: /skt marks debug (with a mob targeted) now explains the quest-item icon: which quests its items start (listed, and learned from your own loot), each one's name, and why it still shows the icon or not.

3.34.2: Nameplates: the quest markers (quest-item icon, kill count, loot count) are centred on the level box's middle line, so a longer count grows out both ways.

3.34.1: Nameplates: the debuff Icon size slider now also sizes Blizzard's own debuff row, which shows in place of ours when the game hides your debuffs from addons (in a fight): its icons come out at the size set. /skt debug plates reports the sizing.

3.34.0: Nameplates rearranged. Cast bar: the spell icon on the right, the colour receding towards it as the cast goes on. Blizzard's crowd-control icon: above the right end of the health bar. Quest markers: no boxes, a soft dark smoke behind each instead; the quest-item icon above the kill count; the three round the level box are one group, dragged on the designer's sample, with Marker size and Smoke darkness sliders (Quest marks). The designer's sample is now drawn by the nameplates' own code (it looks as they do in the game), its border half normal and half as on your target, with the range corners, markers and Blizzard's CC icon. While the Nameplates tab is open, your target's plate previews every part of the class set the designer shows. New file: Media/Smoke.

3.33.3: Nameplates: the kill and loot markers separate their numbers with "/": one number per item still needed from that mob ("99" for one, "99/99" for two). The settings preview and the designer sample show "99/99".

3.33.2: Nameplates: the settings preview shows the loot marker at its widest, "99-99", so you can see how the longest count sits on the plate.

3.33.1: Nameplates: the kill and loot markers on the level box show their whole count (it was cut to dots): the icon sits at the box's left edge, the count straight after it a point smaller, running on past the box if it must.

3.33.0: Cooldown panes: Rebirth's icon shows how many of its seed you carry, top left (the seed your highest learned rank uses: Maple, Stranglethorn, Ashwood, Hornbeam or Ironwood), red at 0. Its own tick on the Cooldowns tab; on to start, off in Berry Mode.

3.32.0: The quest tracker is removed (with its settings, its saved settings, its /skt debug tracker, and its place in the bee's Unlock UI); the game's own tracker, or another addon's, is left as the game has it. The Quests tab keeps only the quest levels in NPC dialogs. Removed files: Modules/QuestTracker (NpcLevels moved to Modules/Quests), Media/QuestClock, Media/CircleGlow.

3.31.5: Fixed "blocked: Button:SetPassThroughButtons()" in fights with the world map open (dozens at a time, blamed on SKTools). The map pin library the Profession DB uses (HereBeDragons-Pins) joined the world map's own pin providers when it loaded, so every refresh of an open map in a fight ran SKTools code inside the game's, and the game blocked its own quest markers. SKTools' copy is now minimap-only and private to SKTools, and the Profession DB's world map pins are drawn on a layer of our own over the map (same look, they pan and zoom with it).

3.31.4: Fixed a Lua error in a group ("Raid<n>/Party<n> unit tokens are not allowed", Plates.lua): when a group member's faction changed (a PvP flag, say) the nameplates asked the game for that member's plate. Party and raid units are now skipped there, and the quest marks ask safely too.

3.31.3: Fixed a flood of Lua errors in combat ("isFullUpdate ... a secret boolean value", Totems.lua): the Lightning Shield count read the game's aura changes, which the game now hides in combat. It reads them safely now, and only a Shaman's are read at all (other classes ignore them).

3.31.2: Loot rolls: fixed the window flying off to the screen's corner after a drag (the shift was being added again on every update). Once moved it is now pinned to that exact spot on the screen (pinned again as each roll starts); until moved it is left to the game.

3.31.1: Loot rolls: the example now shows while unlocked even when the game has not made or placed its roll window yet (it shows at the game's spot for it, above the bars), and the window is put there plus your shift when it appears. /skt debug loot reports what it sees.

3.31.0: The game's loot roll window (Need / Greed / Pass) can be moved: it shows as an example while unlocked (the bee's Unlock UI, or Unlock widgets) and is dragged like the zone text. On to start (off in Berry Mode), with its own tick under Widgets > Game frames; Reset positions puts it back. If the game puts it back when the bars change, it is moved again as the next roll starts.

3.30.1: The bee button can no longer be moved: no dragging, it always sits centred on the minimap's left edge. Any old saved spot is dropped, and the Button Box tab's Reset position button is gone.

3.30.0: Bee button: six fixed clicks. Left: Bee Button Box (open / close). Right: SKTools Settings. Shift+left: Toggle Mouseover (action bars). Shift+right: Toggle Widgets (new: the buff widgets and PvP icon hidden or shown, settings kept, remembered). Ctrl+left: Cooldown Manager. Ctrl+right: Unlock UI. The Bee button clicks window, the Alt mixes and the other actions (release, reset, the settings tabs, Profession DB window, Berry Mode, reload) are gone; the bee can no longer be moved: it always sits centred on the minimap's left edge (Reset position removed). Berry Mode is still switched at the top of the settings window.

3.29.2: Fixed: clicking a pet skill on the pet frame did nothing. Its click buttons had no unit, and the game's unit watch keeps a button without one hidden for good; they now watch the pet.

3.29.1: Pet frame: the skills follow the pet bar's order again (packed together, without its commands or empty slots), so arranging the pet bar arranges them; the sort by cooldown from 3.28.4 is gone, and with it freezing the order in fights. Click-to-toggle autocast stays.

3.29.0: Pet frame: click a skill to turn its autocast on or off (only that; skills that can't autocast don't respond). Each is a secure button of its own over the icon running the game's /petautocasttoggle, so it works in fights too; the buttons are lined up out of fights, and the skill order is kept as it was during a fight. Hovering still shows the skill's tooltip.

3.28.6: Pet frame: the autocast sparkle is easier to see. Eight bright gold stars, about twice the size, run round just inside the icon's frame and twinkle (the game's star texture, added on top). It no longer uses the game's small autocast shine.

3.28.5: Pet frame: autocast skills sparkle like on the pet bar (the game's own autocast effect: the newer overlay or the classic shine, whichever the client has). The dashed gold ring only stands in where the client has neither.

3.28.4: Pet frame: the skill icons are ordered by cooldown, longest on the left. They go by each skill's full cooldown (the game's base cooldown, or the longest seen running), so the order stays put while they count down. Skills with no cooldown go last; equal ones keep the pet bar's order.

3.28.3: Arrow count on the quiver: centred on the icon and raised clear of the button's frame (it sat low and to the right); the warning triangle moved in from the corner to match. Both are placed by the button's size.

3.28.2: Arrow count on the quiver (Mouseover tab, Bags bar): running low now shows sooner. Under a set number ("Running low under", 200 as standard; it was only at none) the count turns red and a warning triangle shows top left, so it reads by shape too. Thousands are written 1,284. New media: Media/AmmoLow.tga (a full game restart needed).

3.28.1: The bee button's unlock now unlocks and locks the quest tracker too, with the cooldown panes, resource bars, pet frame and widgets. If any of them is unlocked, the click locks them all.

3.28.0: Settings tidy-up. Button Box: always gathers (its on / off is gone); the detached box, its lock and the icon size (only the detached box used it) are gone, as are the day/night button's map opening and the Open / close box button (the bee does that). New Resource bars tab after Nameplates: the resource bars with their own on / off (Berry Mode keeps its own), replacing Blizzard's resource display and cast bar, Druid energy, the swing timer and sizes; a Colours and shading page; the Pet frame page. The resource bars and pet frame no longer need the cooldown panes on. Cooldowns: one switch, "Use our cooldown panes" (on: ours show and Blizzard's are made invisible; off: Blizzard's come back); "Unlock the panes" is gone (the bee button unlocks). The Cursor tab and its glow and Alt tooltips are gone (Media/CursorGlow.tga, Media/CursorShadow.tga). Old settings for all of these are cleared.

3.27.2: Fixed: friendly nameplates could vanish entirely (no name either) until a reload. When the game handed an enemy's plate on to a friendly unit and its "removed" notice came late or not at all, the plate stayed listed as the enemy's and its name and bar were hidden again twice a second. Plates that moved on are now given back at once, and the list is checked against what each plate shows before every pass. A late "removed" notice no longer takes a plate away from the enemy it now shows. /skt debug plates counts plates given back this way.

3.27.1: /skt debug cd lists every aura on your pet and every part of the game's pet frame named for happiness, mood or loyalty, to find where this client keeps the pet's mood.

3.27.0: Buff widgets: Feed Pet can take a side slot (Hunters; the "Feed Pet" button in the slot picker). It lights up while your pet is out, alive and less than happy (content or unhappy), and goes once it is happy again. The mood is read the pet frame's way.

3.26.0: Pet frame: a dead pet shows large red "DEAD" across the frame (a red gradient, dark outline), its bars empty, its name and level greyed, no mood, skills or debuffs, until a living pet is back. A dismissed or stabled pet (needs Call Pet) hides the frame. The game mostly just removes a dead pet, so it goes by what it saw last (dead or at no health); kept per character over a reload. New media: Media/PetDead.tga (a full game restart needed).

3.25.3: Pet frame: right-click the mood face for the pet's menu (Dismiss, Rename, Abandon...), as on the game's pet frame portrait; it is the game's secure unit button, a frame of its own over the face, lined up out of fights. The experience bar now shows whenever the game reports pet experience (it was hidden once the pet was level with you), and falls back to the game's own pet experience bar where the client's call gives nothing. /skt debug cd shows what each source sees.

3.25.2: Pet frame: its sizes now follow the sliders a pixel at a time (they were rounded to whole grid boxes, so a step often did nothing and then jumped 8 pixels); only its place snaps to the grid. The mood face showed nothing where the client's happiness call gives no answer. The mood is now also read off the game's own pet frame's happiness icon, or failing that a buff on the pet named for its mood. /skt debug cd shows what each of the three sees and which one is used.

3.25.1: Fixed: the pet frame never showed and errored ten times a second (text was set on font strings before they had a font, which the game refuses), setting off the game's "too many errors" warning. Each cooldown pane is now drawn on its own: one that errors is reported once in chat and the report log, and the rest keep going. /skt debug cd shows the pet frame's state and any such error.

3.25.0: New pet frame in the resource bars' style (Cooldowns tab, Pet frame page): name, health with level and a mood face on it, power, experience bar, debuffs above and skills with cooldowns below, tooltips on hover, no clicking. Free-standing; the game's pet frame steps aside. New media: PetMoodHappy, PetMoodContent, PetMoodUnhappy, PetAutocast (a full game restart needed).

3.24.0: Quest tracker: a dark rounded background fades in behind the tracker while the pointer is over it, and the quest under the pointer is lit in white (title and objectives). How dark: Quests tab, Size, "Background on hover" (60% as standard; 0% for none).

3.23.0: Quest tracker: quests with a time limit show a countdown under the title, a clock and the time left (1:02:15, 14:52), from the game's own quest timers. In the last minute it turns red and the clock blinks. A quest the game marks failed shows one red "Failed" line. New media: Media/QuestClock.tga (a full game restart needed).

3.22.2: Resource bars' swing timer: the top line is back to one pixel and the red section is gone; the diamond stays. For ranged, a thin white arrow inside the top of the health bar points up at the line where the last half second starts. The nameplate swing timer is unchanged.

3.22.1: The resource bars' swing diamond is now the size the nameplate one is on your target at 80% overall size (it follows the nameplate's swing strip height and target size).

3.22.0: Swing timer on the resource bars. The bars' top line is twice as thick (the extra pixel above, so the bars keep their height; the rounded corners match) and the nameplate swing timer's diamond runs along it: left to right in melee, right to left for ranged with the last half second in red. Same timing as the nameplate one. Switch: Cooldowns tab, resource display page, "Swing timer along the top line"; off in Berry Mode until turned on.

3.21.2: Hunter range icon back to the crescent (as in 3.15.1): green in shoot range, red and pulsing in melee, with its silver border. The bow and sword art are removed. Nothing else changes: the level box centring, the 30-yard brackets and the rest stay.

3.21.1: Quest tracker fixes. The game's see-through tracker sat a layer above ours, so it took hovers and clicks meant for ours: ours now sits above it. The game's tracker parts it turns the mouse back on for are turned off again within a second. Hovering a quest now shows its tooltip solo too, using the quest's own tooltip where the client has no group one. New: /skt debug tracker (layers, tooltip, what's under the mouse).

3.21.0: Quest tracker: hovering a quest (its title or objective lines) while in a group shows the game's own tooltip of everyone's progress on it, as the game's tracker does. It comes from the game, so groupmates need no addon. Solo, nothing pops up.

3.20.4: Fixed: the game's see-through quest tracker still caught clicks, so clicks meant for the world could land on its invisible quest lines and markers. While the SKTools tracker is on, the game's tracker and everything in it no longer take the mouse, and get it back as before when ours is turned off. Done out of fights only; lines the game adds mid-fight are done once the fight ends.

3.20.3: Fixed: the repeated SetPassThroughButtons blocked calls in fights. The game's own quest tracker is now made fully see-through instead of hidden. Hiding it ran the game's hide code under SKTools' name, which left its quest markers marked as touched by an addon, so the game blocked them in fights. Also: a quest opened straight away with no level is asked to load and tagged once it has.
3.20.2: Day/night button: the click is caught both as a click and as a mouse-up (counted once). The button is also looked for on the minimap cluster, and hooked again as the game loads if it was made after login. New /skt debug daynight shows what was found and which frame is under the mouse.
3.20.1: Fixed: Shifting Power never showed in combat. With energy hidden from addons, only the full-energy Bite was considered. Now Shifting Power sits under Bite in the same spot, revealed from the energy level at which it gets you to full: maximum energy, less its energy gain, less regen over its GCD, all readable. Bite on top covers it at full energy. If its cooldown is hidden too, the game fades it while on cooldown. /skt debug icons shows the level.
3.20.0: The minimap's day/night button opens the world map on a left-click (it does nothing of its own). In a fight the map opens once the fight is over. Its tick box on the Button Box tab is on to start and off in Berry Mode.
3.19.4: Nameplates at any scale (say 75%): every thin line is sized from the plate's real scale, so each is exactly one screen pixel. That covers the level box border, the GCD frame, the counter and cast bar frames, the swing strip outline, the target outline and the 30-yard brackets. Before, they were rounded to 0, 1 or 2 pixels depending on where the plate sat, so they looked uneven and flickered as it moved. They are worked out again when the plate's size changes (target enlargement, UI scale).
3.19.3: Nameplates: the level box and the bar are centred together over the mob, instead of the bar alone with the box hanging off its left. The bar moves right by half the box's width and gap. The position sliders still apply on top.
3.19.2: Quest levels: a quest an NPC opens straight away (its only quest, so no list) now shows its level too. The game is asked for it by the quest's ID, then it is read from the quest's link. If neither answers, the title stays plain and one line goes to /skt log.
3.19.1: 30-yard brackets: thinner lines (1 px in a 3 px dark outline), checked five times a second.
3.19.0: 30-yard brackets: blue L-brackets inside the four corners of an enemy's level box while it is in reach of your own 30-yard spells, on every enemy plate. The spells checked are Wrath, Moonfire, Frostbolt, Smite, Shadow Bolt, Lightning Bolt, Hammer of Wrath/Exorcism, and Throw/Shoot for Rogues and Warriors. Hunters have no 30-yard spell, so they get none. Checked ten times a second. In the Nameplates designer's level box section with its colour: on to start, off in Berry Mode.
3.18.2: The melee sword is a tantō at 85%, in place of the curved sword: a short single-edged red blade with a pale edge and temper line, a gold collar, a dark oval guard with a gold ring, a black grip with a cream diamond wrap and a gold end cap. It stands upright in the bow's strip, clear of the level box.
3.18.1: New range art. The bow is a slim longbow with recurved, gold-capped tips, silver bands and a pale banded grip, at 90% of the old size. The sword's outline is traced from the curved sword Chris picked: upright, with a long dark banded grip and curled pommel, a steel guard, and a blade whose hooked tip curls right above the level box. The tooltips and layering are unchanged.
3.18.0: The game's message line (quest progress such as "Naga Spinefin slain: 1/9", and the red errors that share it) can be moved like the zone text. Both now sit under "Game text" on the Widgets tab, each off to start (Berry Mode too). They are dragged with Unlock widgets or the bee button's Ctrl+right-click, and Reset positions puts them back. One mover in ZoneText.lua handles both.
3.17.0: The Hunter range crescent is now a bow and a sword: an ornate recurve bow with an arrow nocked (green) in shoot range, a tantō (red, pulsing) in melee range. The bow's string and the arrow's feathers tuck behind the level box, and it takes no more room than the combo points. It sits under the level box and under the class-set icons, which draw on top of the arrowhead. Gold trim, dome shading, glow and outline stay switchable (Silver border is now Gold trim). The old crescent textures are removed; settings carry over.
3.16.0: Flight timer (Modules/Widgets/FlightTimer.lua), drawn on the game's flight exit button: a sweep drains round it, with the time left and the destination under it. A route is timed the first time it is flown (counting up, with an up arrow) and counted down after. Times are shared by all characters and refreshed on each full flight; a flight cut short teaches nothing. With no exit button it stands alone at the bottom middle. On the Widgets tab, beside Zone text: on to start, off in Berry Mode.
3.15.1: Settings window: the tabs are in two rows, each row's tabs the same width and filling the window, so every title has room inside its tab (with ten tabs in one row they spilled over the edges). The window is 26 px taller, so every tab's content area keeps its size.
3.15.0: Quest levels in NPC dialogs (Modules/QuestTracker/NpcLevels.lua): "[12] " in the tracker's colours (red, orange, yellow, green, grey by difficulty) before each quest's name where an NPC offers or takes quests (the gossip list and the greeting list), and on the quest's own page when opened from that list. The game's text is kept, and grey (trivial) quests keep their colour. Its tick box on the Quests tab, under "Talking to NPCs", is on to start and off in Berry Mode.
3.14.1: The bee button's unlock (Ctrl+right-click) shows the zone text and the PvP icon for dragging straight away, along with the panes.
3.14.0: Zone text position (Modules/Widgets/ZoneText.lua): the game's own zone text (area name, sub-zone and PvP lines) can be moved. Its new section on the Widgets tab starts off, Berry Mode too. Drag it with Unlock widgets; Reset position puts it back. Only its place changes: the text, timing and fade stay the game's. While off, the game's frames are not touched, and turning it off puts them back exactly.
3.13.2: Quest tracker: shift-clicking a quest with the chat box open puts its link in chat, as the game's tracker does. With the chat box closed it still stops tracking the quest, but in a fight that waits until the fight is over: untracking from an addon mid-fight made the game's tracker rebuild its quest markers under SKTools' name, a blocked call.
3.13.1: Quest tracker: a quest clicked in a fight opens in the quest log once the fight is over. Opening the map from an addon mid-fight made the game block its quest markers' SetPassThroughButtons. A blocked call is now reported by SKTools itself rather than under (Range): it is said in chat once, and the report log gets what SKTools did to the game's frames in the 30 seconds before.
3.13.0: Tidy-up. The old vertical Hunter range bar is gone, along with its settings and commands; the range detection stays for the crescent. /sdb, /sm, /skr, /rb and /rangebar are folded into /skt (/skt map, /skt marks, /skt range). The seven debug reports are one command, /skt debug <part>. /skt healtrace and /skt cddebug login are gone, since their problems are solved. Also gone: unused code and the quest marks' pre-merge settings conversions. Fixed: /skt quest opened Nameplates instead of Quests. The tab shortcuts are trimmed, the help lists everything, and the starter profile is refreshed from the current setup.
3.12.5: Quest tracker: the title is back on the bar's shadow (18 px in), still 2 px lower. The PvP swords always keep their spot at the right of the line below the bar, even when folded or when no region is listed.
3.12.4: Quest tracker: the title and count sit 2 px lower, giving room above the capitals, and the title starts at the left now that the swords have moved. The PvP swords are on the first region line at the right, before its fold sign, or in the title bar when no region is listed. The region fold sign is raised to the middle of its line.
3.12.3: Quest tracker: the PvP swords sit 2 px further right and 2 px lower.
3.12.2: Quest tracker: the PvP switch is just the crossed swords, with no box behind it, and sits 4 px closer to the title, clear of the bar's end caps. It is grey for your quests and in colour while the PvP list shows.
3.12.1: Friendly players get nothing from SKTools, whether targeted, hovered or under a settings preview or test mode. Combo points and totems stay off friendly targets too. The game's own buff row on friendly plates (your heals over time) is hidden outside instances, where the game allows it.
3.12.0: Profiles tab: new "Character specific information" section. First in it: a talent respec timer for each character. It notices each reset and the price paid by itself, then shows what the next reset costs and counts down to each 7-day drop. If the trainer asks a different price, it notes that in the log and follows the trainer from then on.
3.11.3: Quest tracker as the game's: each marker on a dark edge (more contrast for the rim and glow); finished quests on a gold disc with a dark question mark; a finished quest with objectives shows one line, "Ready for turn-in" (the game's own words), instead of its objectives.
3.11.2: Quest tracker: the quest count sits at the right of the title bar, just before the fold button.
3.11.1: Quest tracker: how many quests you have of the most you can, "12/40", next to the title (every quest in the log, tracked or not; red when full).
3.11.0: Cooldown panes: a Gear row for the Use: abilities of what you wear other than trinkets (weapons such as the Manual Crown Pummeler, helms, gloves, rings, back...), which Blizzard's Cooldown Manager does not track: icon, cooldown, fixed on top of the Items row (moves with it), its own icon size, per-row count and on / off on the Cooldowns tab (starts at the items row's icon size).
3.10.3: Quest markers rebuilt to match the game's: a little bigger (18 px), the fill shaded top to bottom, three round dots centred (not a text "..."), a question mark once done; the quest the map arrow points at in bright yellow with dark dots, a soft glow round it (Media/CircleGlow.tga) and a wider rim.
3.10.2: Quest tracker markers round again: drawn from our own round picture (Media/Circle.tga) with the rim behind the fill (the circle mask used before is not supported by this client, so they showed as gold squares). A finished quest with objectives shows its objectives only (its completion text repeated them).
3.10.1: Quest tracker markers are our own, drawn like the game's (dark red with a gold rim, "..." in progress, "?" done; the quest the map arrow points at lit yellow with a wider rim). The game's marker button was made mid-fight when a quest updated, and its setup made a call the game blocks in combat ("blocked call: Button:SetPassThroughButtons()").
3.10.0: Quest item buttons on the quest tracker (Quests tab, on by default with the tracker): a quest's usable item as the game's secure button at the top right of the quest, with its icon, charges, cooldown, red when out of range and its tooltip; Spoken's Play moves under it. The buttons are their own frames on the screen, not inside the tracker (a secure button inside would lock the whole tracker in a fight): they are set over their quests out of combat only, stay put and keep working in a fight, and catch up once it is over. A finished quest's item shows only when the game says so.
3.9.1: Quest tracker settings (place, width, height, text size, folds, PvP view) now saved: they were on a table the addon makes afresh each session, so a reload lost them; they are kept with the other widgets' settings now. The game's tracker stays away: it is no longer moved under a hidden frame (the game put it back when it updated, e.g. on accepting a quest) but hidden again each time it shows; in a fight made see-through, then hidden once the fight is over.
3.9.0: Quest tracker (Modules/QuestTracker, new Quests tab): our own panel in the style of the game's objective tracker, which it puts away while on (out of combat) and gives back when off. Out in the world: tracked quests under the quest log's region headers, A to Z, regions fold; in a dungeon or raid: only its quests (tracked or not, by setting); swords icon by the title: the PvP quest list, PvP quests kept out of the other views. [level] titles coloured by difficulty with (Elite)/(Dungeon)/(Raid)/(PvP), objective lines, the game's quest markers where the client has them; click a title to open the quest, shift-click to untrack, click a marker to point the map arrow; folds to its bar; scrolls past its tallest. Spoken's Play button at the top right of each voiced quest, made and bound through Spoken's own functions (Spoken:DressBoxButton, VoiceOver.QuestOverlayUI). Off in Berry Mode until turned on.
3.8.1: Widgets tab tidied: three sections of the same shape (Personal buffs, Missing class buffs, PvP flag), each with its on / off tick box before its title, a line about it, and its icon size on the right; one row along the bottom for unlock, reset positions and Debug to log. Everything fits inside the window (the PvP section reached below it); a test now checks every tab for that. The missing class buffs pane has its own on / off (off in Berry Mode until turned on).
3.8.0: PvP flag icon (Modules/Widgets/PvP.lua): the game's own PvP icon - your faction's, or the free-for-all one; the modern atlas where the client has it, else the classic texture - while you are flagged, with a countdown while the flag wears off; moved and resized with the other widgets, size slider on the Widgets tab, off in Berry Mode until turned on. Missing class buffs only from group members who can give them: old enough to have learned it (Blessing of Might 4, Trueshot Aura 40), and for a talent buff (Trueshot Aura) seen giving it - their aura on anyone in the group, or a cast of it - remembered by name.
3.7.4: Heal prediction for your own heals on yourself: while you cast one, the segment shows the middle of the spell's tooltip range ("Heals ... for X to Y") instead of the game's number, which overshoots for some spells (Healing Touch rank 6 predicted 826 for a 649-781 heal; measured from screenshots). Cast on someone else, a damage spell, or not casting: the game's number as before.
3.7.3: /skt healtrace: logs each heal you cast - the most the game predicted for it while casting (yours, and all incoming), what landed, the health you were missing, and the share of the prediction that landed. For Healing Touch, which the game over-predicts.
3.7.2: The empty white box after a reload, found from the login report: when a cooldown pane got fewer icons (Blizzard settles its list just after login), the white frames of the icons no longer there stayed up until the next relayout (up to the 5 s safety net). The ring and line pools now hide what was not drawn right after each layout (since 3.6.0 the panes no longer redraw every tick, which used to hide them).
3.7.1: /skt cddebug lists every frame Blizzard has in each cooldown pane (shown, picture, known, active, kept or left out) and each of our icons (spell, picture). /skt cddebug login: two such reports 1 s and 6 s after the next login or reload, saved to the log - for the empty box that shows for a few seconds after a reload.
3.7.0: Action bar tint and resource tint removed (Tint.lua, its 36 Media images, /skr tint, its saved settings); the Action Bar tab is now Mouseover, with the fade and linger times on it. Mouseover checks each bar once, by its area (frame plus buttons, measured once a second) against the cursor, instead of asking every button; smooth steps only while the mouse moves or a bar fades, ten looks a second otherwise. Cooldown panes: each icon set up on its Blizzard frame once (safety check every 2 s), picture and colours set only on change, spell costs kept a second (cleared on spell / form / talent change), target looked up once a frame. Combo points placed and styled only when something changed. The empty slot after login is gone: icons for spells the character has not learned, or with no picture yet, are left out (the spellbook check stopped early on clients without IsPlayerSpell).
3.6.3: Log window fixed: it had no place on screen, so the game never drew it. Level box joined to the bar: it runs on a few pixels under the bar's rounded left end, masked by an inverted copy of the bar mask (Media/PlateMaskInv.tga) so it only fills the bar's corners: the top and bottom lines run straight, the bar's curved edge is the line between them, and nothing sits behind the bar to show through faded plates. With a gap to the bar the box stays square.
3.6.2: Level box ends at the bar's left edge (it reached 8 px under the bar, which showed through faded plates as a short line). Cooldown panes skip icons Blizzard keeps hidden (a spell set up in the Cooldown Manager that the character has not learned), which showed as an empty white frame. /skt cpu opens the log window when done (after the fight if it ends in one). If the log window cannot open, the reason is said in chat.
3.6.1: Report log. /skt cpu and the debug commands (cddebug, platesdebug, platelist, icondebug, totemdebug, buffdebug, boxdebug) now save their output to SKToolsLog (written to SavedVariables/SKTools.lua at /reload or logout) instead of flooding chat; /skt log opens a window with the whole log to select and copy (Select all, Clear log); /skt log clear empties it. The newest 3000 lines are kept. The debug commands open the window; /skt cpu does not (it may finish mid-fight).
3.6.0: Performance. /skt cpu [seconds] times each part of the addon and lists them, slowest first (ms a second, share, calls). Cooldown panes lay out their icons, bars, frames and seams only when something changes (sizes, place, the spells in them, UI scale, a settings change; and every 5 s as a safety net) instead of 10 times a second; contents still refresh 10 times a second. Combo points listen to your own power changes only, not every unit around you.
3.5.3: Heal prediction on the health bar uses the game's heal prediction calculator (as Blizzard's bars do since Midnight): heal absorbs taken off, held to your missing health; the raw incoming number only as a fallback. /skt debug shows both side by side.
3.5.2: Combo points on SKTools plates: the curve a little flatter (radius 48 to 58), and the cluster is held back so no dot level with the kill / loot boxes reaches over them, whatever the combo nudge (the left icons move out with it).
3.5.1: /rl reloads the UI.
3.5.0: Level box moved to the left of the nameplate, with the kill (crossed swords) and loot (bag) counters above and below it. The combo points, Hunter crescent, Shaman totems and the left class-set icons stand past it (combo points drawn on top, clear of the counter icons); the right class-set icons moved in to the bar where the box was. GCD sweep: 85% black with a white line on its moving edge and a white frame round the box while it runs ("GCD sweep darkness" now gcdDark, default 85).
3.4.0: GCD meter moved back into your target's level box as a dark radial sweep that recedes clockwise while your global cooldown runs, the same as SKTools-ESO's skill bars (black, 62% by default: "GCD sweep darkness" slider with the level settings); no countdown numbers. The line and steam on the health bar are gone (Media/GcdSteam1-2.tga removed).
3.3.0: New Keybinds tab: keys for things the game has none for. First: Sound in background on / off (the game's own setting flipped, with a chat line saying which). Click the key box and press a key (Alt, Ctrl, Shift can be held); right-click unbinds, Esc cancels. Saved with your key bindings, and listed in the game's Key Bindings under AddOns too (Bindings.xml).
3.2.3: The centre big icon is centred on the health bar: still square at 1.5x the bar's height, it now overhangs equally above and below (a quarter of the bar's height each way).
3.2.2: Ferocious Bite (the big icon's Bite rule) works in combat: the game hides your energy there, so with 5 combo points Bite is shown through a gate the game itself opens at full energy (a hidden bar from 99 to 100 energy; the icon is clipped to its fill), the way the combo dots work. Shifting Power still needs readable energy.
3.2.1: Cursor glow goes the moment the game hides the cursor: while you turn the camera or steer with the right button, or drag the left one on the world; it fades back when you let go.
3.2.0: Class sets: behind-only skills (Shred, Ravage, Pounce, Backstab, Ambush, Garrote) only light up while you can be behind your target: hidden while it targets you (a mob faces whoever it attacks), and for a moment after the game says "You must be behind your target". Any other skill the game turns down that way is learned and treated the same. "Behind-only skills" switch in the class set settings.
3.1.1: Cursor glow shows on any ground: a dark halo under a bright glow, drawn as colour rather than added light (which washed out on snow, sand and bright spells); a "Dark halo" slider and an optional gentle pulse (Media/CursorShadow.tga).
3.1.0: New Cursor tab. Combat glow: a soft warm halo behind the cursor, following it, fading in when combat starts and out when it ends (or always); size, brightness and colour; shown while the tab is open so changes can be seen (Media/CursorGlow.tga). Alt tooltips: hold Alt as you point at something and its tooltip shows beside the cursor, following it. Both start off in Berry Mode, each with its own switch there.
3.0.2: Bee button clicks open in a window of their own, framed like the settings window with its title plate, closed with the red X at its top (or Esc); the Back button is gone. It closes with the settings window and can be dragged.
3.0.1: Tidy-up: the support for moving over from the old separate addons is gone (the import, the "turn the old addons off" popup, the optional dependencies), and so is the carry-over from the old name; every remaining internal name says SKTools (the Profession DB's table is SKToolsProfessionDB). /sdb, /sm and /skr stay. Old left-overs in the saved settings are tidied away.
3.0.0: Renamed to SKTools: the folder, the .toc, the saved settings (SKToolsDB, SKToolsCharDB), frame names, /sktools (/skt as before) and all the text. Author: Scotskoogen-Chris.
2.30.0: Cooldown icons (Essential, Utility, Tracked buffs, Items): a white frame round each icon, rounded at all four corners, neighbours sharing one line (overlapping by half) with a small dip where corners meet; the picture and the cooldown sweep are rounded too (Media/IconMask3-12.tga), so no square corner shows past the frame. Sizes, grid and snapping unchanged.
2.29.5: Nameplates tab: a "GCD meter" switch where Berry Mode's was; the GCD meter now keeps its own on / off in Berry Mode (off there until turned on). Cooldowns tab: a box left of each pane's title switches that pane on or off on its own (turning the bars off gives Blizzard's resource display and cast bar back).
2.29.4: The Berry Mode check is gone from the Nameplates tab: the berry switch at the bottom of the settings window is the one.
2.29.3: Clearer numbers on the resource display and tracked bars: no outline (drawn unevenly at that size, it clogged the figures), a crisp drop shadow instead, the text set on whole pixels, a touch larger.
2.29.2: GCD meter: nothing of it shows in the level box any more; the line across the health bar has the steam trailing under it (clipped to the bar). The centre big icon can hold the set's own big-icon rule (Ferocious Bite / Shifting Power; Primal Bite in Bear Form), like the left one.
2.29.1: The GCD line runs the length of the health bar only (none in the level box, which keeps its steam). Cast cost on our power bars, as on Blizzard's: while you cast a spell, the end of the fill of the power it costs is picked out in a lighter shade, as long as the cost (works with hidden numbers; channels, paid at the start, show none).
2.29.0: Bee clicks: "Hide / show action bars" (the Action Bar tab's main switch: the bars ticked there hide until hovered, or all show). Nameplates: the GCD line runs the whole plate, from the health bar's left edge across the level box (the steam stays in the box). Class sets: a centre big icon (cb) for every set with skill icons: square, 1.5x the health bar's height, standing on the bar's bottom edge at its middle so half the bar's height shows above it; in the editor drawn under the sample, click to choose its skill, its own sliders to nudge it.
2.28.0: Bee button clicks: every mix of Shift, Ctrl and Alt with the left and the right button can be given an action (Button Box tab, "Bee button clicks..."): the box, release / put back the bee, any settings tab, the Profession DB window, Blizzard's Cooldown Manager, unlock / lock the panes, Berry Mode, reload. The old four clicks are the defaults; the bee's tooltip lists what is set. Long drop-down lists show in two columns.
2.27.1: A fresh install starts with Scotskoogen-Chris's own setup (Starter.lua): nameplates and class sets, cooldown panes and their places, widgets, action bar fading, the Button Box, Profession DB options. Berry Mode is off, and the cooldown panes and widgets are off in it. Left out: window positions, learned data and Profession DB lists. Existing installs keep their own settings.
2.27.0: Healing on its way shows on our health bar as on Blizzard's: a lighter segment from the end of the health fill, as long as the incoming heal, cut off at the bar's end (works with hidden numbers in combat).
2.26.9: Cooldown panes in combat: when the game hides cooldown and buff times (in combat), our icons' spirals are set from the game's own duration objects instead (the buff's while it is up, otherwise the spell's cooldown or next charge), as a spiral won't take hidden times from an addon. Fixes Enrage (and any such spell) showing nothing in combat.
2.26.8: Cooldown pane frames: each frame line is put on a whole screen pixel once the pane is placed (a one-pixel line falling between two pixels could be drawn as none, which lost the right-hand line of the Essential pane).
2.26.7: Cooldown panes follow Blizzard's icons more faithfully: an icon handed another spell or buff lets go of the one it had (which could clear or overwrite it, so a buff such as Enrage could show no time), and starts from that spell's current cooldown or buff time; the swipe is drawn as Blizzard draws it (gold for a buff that is up, dark for a cooldown); Blizzard's "use it now" spell alerts glow round our icons (Media/IconGlow.tga). /skt cddebug lists every tracked spell with its state.
2.26.6: Blizzard's own player cast bar is hidden while our cast bar shows (the cooldown panes on), changed out of combat; a "Hide Blizzard's cast bar" check on the Resource display page turns it back on.
2.26.5: The berry sits a little further up and to the left on its corner.
2.26.4: Smooth cast bar and tracked bars: each fills or drains from its own every-frame update (the cast bar used to move only when all the panes were redrawn, about 30 times a second, and the tracked bars only 10 times a second where Blizzard's numbers can be read). Where cast times are hidden, the game's timer is started once per cast instead of restarted on every redraw.
2.26.3: The Berry Mode check's tooltip reads "A more chill place to start!"
2.26.2: The berry lost its white sticker border and got rounded light-and-shade like the bee; the Berry Mode check has no text (the berry beside it, and its tooltip, say what it is).
2.26.1: A berry on the bottom-left corner of the settings window (80% of the bee's size, as the bee sits on the top-left), with the Berry Mode check beside it; "Settings: account-wide" moved to the bottom centre.
2.26.0: Berry Mode is now a switch for the whole addon (bottom of the settings window, and still on the Nameplates tab). It keeps the nameplates (red), action bar, Profession DB and Button Box; the cooldown panes and the widgets start off in it but have their own Berry Mode on/off, so they can be turned on. New features will start off in Berry Mode the same way. The Blizzard personal resource display module is gone; the Cooldowns tab's second page is now "Resource display" for our own bars: background opacity, left-to-right gradient, cylinder shading, Druid energy bar, and colours for health, mana, energy, rage, focus, other power and the cast bar, which is now pink.
2.25.6: Settings tabs reordered (Button Box, Nameplates, Cooldowns, Widgets, Action Bar, Profession DB, Profiles). The Personal Resource Bars tab is now the "Blizzard's resource display" page of the Cooldowns tab, next to "Cooldown panes" (/skt prd still opens it). New "Open Blizzard's Cooldown Manager" button on the Cooldowns tab, to add or remove what is tracked.
2.25.5: Cooldown pane sizes in grid boxes: the Cooldowns tab's size sliders (bar width, the bar heights, icon sizes, the tracked bars' width and height) count whole grid boxes, shown with their pixels, and while snapping is on every pane is drawn in grid lengths with a pixel taken off its far side, so its far frame lines land on grid lines too.
2.25.4: Cooldown panes move box by box while dragged: the pane follows the cursor in grid steps with its frame lines on the grid lines, so where it shows is where it stays, and one box of cursor movement moves it one box. Snapping to another pane only pulls within 3 pixels of where you drag it (it pulled from 8, a whole box, so a centred pane jumped back unless moved two boxes).
2.25.3: Settings window: the tabs are spread evenly, the same margin on both sides and the same gap between each two (the last one no longer sits too far right). Cooldowns tab: the right column's settings are two to a row, clear of the frame at the bottom.
2.25.2: Snap to grid matches the grid: the grid lines are exactly one screen pixel, starting at their grid position, and a dropped pane's frame lines (left, and along its fixed edge) land on them.
2.25.1: Tracked buffs and tracked bars show only what is up right now: a tracked buff appears when it lands and goes when it falls off (examples still show while the panes are unlocked).
2.25.0: Cooldown panes, frames redone: each pane (or each run of equal-width rows in one) has a frame ring drawn over its content: smooth rounded corner pieces (Media/RingCorner, which also cover the content's square corners, so nothing pokes out and no masks are needed) and edges exactly one screen pixel thick at your UI scale, in the widget frames' silver. The Essential icons are a pane of their own (their size and per-row settings move over). A dropped pane also snaps to other panes: flush against one's top or bottom (the two frames sharing a line) and onto its centre line.
2.24.5: Cooldown panes: outline lines now sit just outside the edges they outline (they straddled them by half a pixel, which left a see-through pixel between the health bar and the line above it); the silver line between the icons and the bars fills the pixel left for it, with the icons above it; the icons' rounded-corner masks are set once instead of being taken off and put back every refresh, which left the icons square; the tracked bars' icons have a frame of their own, so their rounded corners are cut to the icon instead of being stretched over the whole row.
2.24.4: Cooldown panes: the outlines take the buff widget frames' silver, bright at the top and darker towards the bottom; the main block has a silver line between its icons and its health bar, in a pixel left for it.
2.24.3: Cooldown panes: subtler corners, a 2 px radius instead of 3 (outline and masks).
2.24.2: Cooldown panes: the outline is drawn above the icons and bars (they used to cover it), and the icons and bars are cut to the same rounded outer corners with small masks (Media/RoundIcon_*, RoundBar_*), only where the shape has an outer corner. The drag box while unlocked is exactly the pane's visible edge (it had padding, and ignored icon rows wider than the bars), and snapping lines up the pane's left edge with the grid.
2.24.1: Cooldown panes: the health, power, form, cast and tracked bars (and their dark tracks) carry the nameplates' gradient, light at the top and dark at the bottom. Snap to grid: while panes are unlocked a faint grid shows (brighter lines through the middle of the screen); a dropped pane, cooldown or buff widget, snaps to it. Grid size and an on/off switch are on the Cooldowns tab.
2.24.0: Cooldown panes: icons are a fixed size you choose (no longer stretched to fill the width), grown from the centre line; the cast bar runs along the bottom of the main block, below any form bar, only while casting; a thin white outline follows each pane's shape with its outer corners rounded; the resource frame sits on the icon's own edge with a 75% black track.
2.23.1: Lightning Shield is left out of the Tracked buffs pane while its charges show on the nameplate (as the only tracked buff it filled the pane's whole width).
2.23.0: Cooldowns: our own panes for Blizzard's Cooldown Manager, on a new Cooldowns tab. You track spells in Blizzard's Cooldown Manager; its panes are made invisible and ours show them: a main block (the cast bar on top only while casting, the Essential cooldowns, health and power with the percentage left and the value right, and a Druid form's power below), plus Tracked buffs, Utility, Items (on-use trinkets) and Tracked bars panes. Icons mirror the game's cooldowns and stack or charge counts (hidden ones too), turn red out of range, grey with a thin frame in the resource's colour filling clockwise as you build up to the cost, and inactive tracked buffs stay in place, dimmed. Icons per row is a cap: rows spread evenly, sized to fill the pane's width, the shorter rows on top for the block and tracked buffs and at the bottom for Utility and Items; the outline follows the shape. Blizzard's personal resource display is switched off while the block shows. `/skt cddebug` prints what they show.
2.22.0: Lightning Shield pips read from Blizzard's Cooldown Manager: with Lightning Shield among its Tracked Buffs, its icon's copy of the aura (refreshed by the game in combat) says whether the shield is up, and its charge count, hidden in combat, goes straight to the pips. That icon is made invisible (a setting in the Totem timers part). Without it, the hit counting from 2.21.8 is used. `/skt totemdebug` shows which.
2.21.8: Lightning Shield pips count down in combat from the hits you take: in combat the game sends addons no aura changes and refuses to look the shield up, but it does say when you are hit. Each physical hit (wounded, blocked or absorbed) spends a charge, at most one every few seconds (a ball can only fire that often): the wait starts at 3 s and is learned after each fight by checking the real count against the hits taken. `/skt totemdebug` shows the wait and logs the hits.
2.21.7: Lightning Shield pips in combat: the shield's own aura is now asked for by the id it had out of combat, and its (hidden) charge count goes straight to the pips; `/skt totemdebug` also lists the last few aura changes the game reported and whether their ids could be read.
2.21.6: Lightning Shield pips in combat: the game answers "not on you" for the shield in combat even while it is up, which hid the pips; that answer is now only believed out of combat, the pips go when the shield's aura is removed, each change to the shield's aura takes a charge whenever the real count is hidden, and a shield recast mid-fight is matched to your cast.
2.21.5: Lightning Shield pips show only in combat and only while the shield is up (no dark outlines out of combat or with the shield gone). This client shows the shield without a charge count, so charges are now counted: three on casting it, one less each time the game reports a change to the shield's aura (a charge used), hidden when it is removed; a client that does show counts uses those. `/skt totemdebug` reports which it sees.
2.21.4: Lightning Shield charge bars now drop as charges are used in combat: the shield is found by its spell id, each bar is a tiny status bar fed the charge count (the game's bars can show it even while it is hidden from addons), and the count is read from whichever field the client fills (stacks or charges). `/skt totemdebug` prints what the client reports.
2.21.3: Shaman: Lightning Shield charges on the target's nameplate, three short blue bars in the gap between the totem timers and the health bar, one per charge, going dark from the top as charges are used (all dark while the shield is down); shown even with no totems down, can be switched off in the Totem timers part. Widgets tab: a switch to leave your class buff out of the middle (kept per class), for Lightning Shield, which runs out by its charges rather than by time.
2.21.2: buff widgets now clear in combat when you buff someone. The game hides auras from addons in combat, so the panes used to keep what they last knew until combat ended; now they remember each person's buffs and your own casts update them (Mark of the Wild on a party member, Thorns on yourself, Gift of the Wild on everyone). Out of combat the real auras win again.
2.21.1: totem timers show only the totems you have down, laid out by how many: one on the bar's centre line, two either side of it, three as one on the line with one above and one below, four as the chevron (no more dark empty squares).
2.21.0: Shaman class sets: Enhancement, Elemental and Restoration (picked by the talent tree with the most points), each with its own icon slots either side of the level box, and the new totem timers at the bar's left end: Earth, Fire, Water, Air from top to bottom in a chevron (the top and bottom boxes end at the bar's left end, the middle two half a box further out), each the totem you have down with a dark radial countdown; an element with no totem is a dark square, and they hide with no totems down.
2.20.9: the swing strip is pulled in at both ends so its white outline lines up with where the health bar's rounded corners meet its flat top (it used to overhang the bar's ends).
2.20.8: swing timer: the thin white outline now goes round the whole strip (melee and ranged), and the marker is a tall faceted diamond (8 x 18 on the default strip, Media/SwingDiamond.tga) lit from the top left so its centre looks raised; drawn smooth and free of the pixel grid so it glides along.
2.20.7: a very thin (1 px) white outline round the red section of the ranged swing timer, just outside it so the red keeps its height; the pip still passes over it.
2.20.6: the red stand-still section of the ranged swing timer has a gradient: full red at its right edge, darkening towards the left end.
2.20.5: the Hunter crescent's black outline is a little thicker (about 1.6 px on screen), grown outward: it is now drawn below the silver line, so it never covers it (the two were on the same draw level, so the game could draw the black on top).
2.20.4: thinner black outline round the Hunter range crescent on SKTools nameplates (Media/ArcCrescentEdge.tga redrawn at about half the width: roughly 1.2 px on screen at the default size instead of 2.5).
2.20.3: the flight path / vehicle exit button no longer disappears when Action Bar 1 is set to show on mouseover. It sits inside bar 1's frame, so it faded with it; it now ignores the bar's opacity (or, on a client that can't do that, bar 1 stays shown while the button is up).
2.20.2: each buff widget icon sits in its own polished silver frame with slightly rounded corners (Media/BuffFrame.tga), spaced so the frames never touch; the tank shield sits on top of the frame.
2.20.1: fixed dragging the unlocked buff panes: the twice-a-second refresh put a pane back at its saved place mid-drag, so it kept jumping back to the centre. The place is now saved as the pane's centre, so it stays centred where you put it when its size changes.
2.20.0: buff widgets, on a new Widgets tab. Personal buffs: your class buff (Mark of the Wild, Fortitude, Arcane Intellect, a Blessing, Battle Shout...) in the middle, lit while you or anyone in range in your group is missing it, and up to two chosen buffs either side, lit while you are missing them or, for buffs that can go on others like Thorns, while your tank is (a small tank shield on the icon). Missing class buffs: the class buffs your group members could give you that you don't have; hover to see who can cast each. Both show only what is missing, grown out from the centre, and can be unlocked to move and resize. Rebirth moved here from the nameplate icons. `/skt buffdebug` prints what they see.
2.19.6: the right side's skill icons have their own size: drag the white handle on their outer (bottom-right) corner in the Nameplates editor, or use the Icon size slider on the Right icons panel. Until changed it matches the left side; the right big icon grows with it.
2.19.5: fixed a plate layout error from 2.18.5: removing the health value also removed the text size the level number and cast timer use, so setting up each plate stopped partway. Everything laid out after that point was skipped: the swing timer strip, the quest kill/loot counters, the quest-item icon's place and the cast bar's size.
2.19.4: the target plate is found by comparing plate frames (the game's target plate against ours) instead of asking UnitIsUnit, whose answer can be kept secret in combat; that read as "not the target", so in a fight the swing timer, the GCD meter and the target's size and border could all go missing.
2.19.3: removed the combat-log backup for the swing timer: registering for the combat log is a protected action in this client and brought up an "action blocked" warning. The swing timer runs on PLAYER_SWING (read in either order), with Auto Shot as a backup for Hunters.
2.19.2: swing timer fixes. PLAYER_SWING's values are read in either order, or as the swing type alone (the length then comes from your weapon speed); before, any other order than "length, type" was dropped and the timer never moved. Backups if the event never comes: your own white hits and misses in the combat log (where the game lets addons read it) start the melee timer, and Auto Shot going off starts the ranged one. `/skt platesdebug` reports what the swing timer last heard.
2.19.1: fixed elite and rare mobs showing two dragons: the game's own elite marker is now hidden while SKTools' dragon shows, and comes back if you switch ours off. (Built on 2.19.0, so it keeps everything since 2.18.2.)
2.19.0: **Button box.** The box that opens from the bee now holds the bee as one of its buttons: the bee takes the corner of the grid nearest the screen's edge (top right with the minimap top right) and the box opens around it, every button the bee's size (31 px). The bee faces left while the box is open and right again when it shuts. A free-standing (detached) box is as before, sized by its setting.
2.18.5: the health value is gone; the bar shows the percentage only, on its centre line at the right end, one size under the name (10 at the default 11).
2.18.4: in Berry Mode the aggro flash is white: the whole bar flashes bright white and its frame flashes thick white with it, three times (0.15 s up, 0.15 s down), since a red flash does not show on a red bar. Outside Berry Mode the flash is as before.
2.18.3: the health readout (% above, value below) stands either side of the bar's centre line, sized so the two lines keep clear of the bar's border and the white target border (9 on the 28 px bar; never larger than one less than the name).
2.18.2: in Berry Mode, neutral mobs keep their yellow-beige until they turn on someone (in combat, or you on their threat list), then go red; back to beige when they leave combat.
2.18.1: a rare elite shows the gold icon in front of a bigger silver one that frames it (elites: gold; rares: silver).
2.18.0: **Elite dragon by the name.** Elite and rare mobs get the game's elite dragon left of their name, which moves right to make room: gold for elites and bosses, silver for rares and rare elites. Where the game has no such picture, a small winged crest of our own stands in (`Media/EliteGold.tga`, `EliteSilver.tga`). It can be switched off on the Level box panel of the Nameplates tab.
2.17.1: in Berry Mode, a mob someone else has tagged stays grey, as it does outside Berry Mode.
2.17.0: **New defaults and tab order.** Berry Mode leaves enemy players in their class colour (only NPCs turn red). Every skill icon slot in every class set starts empty: choose them in the Nameplates editor. Settings saved before this keep the icons they showed (written down once, on the first login). The mouseover action bars start with every bar unticked as well as the switch off. The Druid energy bar on the Personal Resource Bars tab starts off. Tabs now run: Button Box, Nameplates, Action Bar, Personal Resource Bars, Profession DB, Profiles.
2.16.1: the XP bar and status bar 2 (reputation, honor...) join the mouseover list on the Action Bar tab, each with its own tick box. (The status bar width sliders tried briefly are gone.)
2.15.0: **Action bars on mouseover.** On the Action Bar tab: a switch that hides your action bars until you hover over them, and a tick box per bar (Action Bars 1-8, stance bar, pet bar) to choose which ones. A bar fades in while the mouse is over it and stays a moment after, so you can move between bars. All bars show while you drag a spell or item, in Edit Mode, and while a spell flyout is open. Only the bars' opacity changes, so buttons and key bindings keep working while faded, in combat too. Blizzard's own bars only.
2.14.3: the level number is back to its 2.14.0 look (plain outlined, normal size, no white ring), in colours a little brighter than the game's: red 1/0.2/0.2, orange 1/0.58/0.3, yellow 1/0.9/0.15, green 0.35/0.88/0.35, white for no experience.
2.14.2: the white ring round the level number is half a pixel wide (was one).
2.14.1: the level number is bigger (about half the box's height), in brighter colours, with a thin white ring inside its black border (layered copies of the number, as the game only draws black outlines). The GCD meter no longer depends on the game's "global cooldown" spell: if that gives no answer, it reads the cooldown of the spell you just cast, and failing that guesses (1 s for energy users, else 1.5 s shortened by haste). `/skt platesdebug` says where the GCD came from.
2.14.0: **Level box.** The crossed swords are gone and the level number is centred. It is coloured the way the game does it, by how far the mob is from your level: red 5 or more above you (and ??), orange 3-4 above, yellow within 2, green lower while it still gives experience, and white once it gives none (where the game shows grey). **GCD meter:** while your global cooldown runs, a white line rises through your target's level box from the bottom to the top, with soft steam trailing under it (two drifting layers, `Media/GcdSteam1.tga` and `GcdSteam2.tga`), hidden between GCDs. When the game keeps cooldown numbers from addons in combat, its own timer drives the line. Both can be switched off on the Level box panel of the Nameplates tab; `/skt platesdebug` reports the meter.
2.13.2: Rebirth in an icon slot only lights while someone in your party or raid lies dead (not a released ghost) and you carry its seed (the Classic seed for your rank; for a rank Forever numbers differently, the game's own usable check decides). `/skt icondebug` says who is dead and how many seeds you have.
2.13.1: the skill list now opens above the sample (it was drawn behind it), and a click that twitches a pixel or two still counts as a click; it takes 3 px of movement to start a drag.
2.13.0: **Choose your skill icons.** Each class set (Cat Form, Bear Form, Hunter) now has three stacked icons and a big one on each side of the plate: left of the combo points or crescent as before, and a mirror image to the right of the level box (skills only). In the Nameplates editor, click any icon on the sample to pick its skill from your spell book, or empty it; each set keeps its own choices. On the plates, two filled slots sit where the two-icon stack always did and one sits on the centre line; in the editor every slot is shown and the big icons stand beside their stacks. The defaults are the old layout (Claw / Shred / Bite; Maul / Swipe / Primal Bite; Raptor Strike / Mongoose Bite), with the right side empty. A chosen skill lights when it is usable, in range and off cooldown. The quest-item icon moved above the bar's right end, its bottom level with the debuff row.
2.12.2: a plate that appears shows our bar on its first frame. It used to wait up to half a second for the plate's size to settle, and the game removes and re-adds a plate each time a mob crosses the edge of the screen; on a moving mob that wait ran in full every time, so the bar lagged behind (Questie's icon on the same plate showed at once).
2.12.1: `/skt platelist` lists every nameplate the game has right now (ours or not), what is showing on each, including other addons' frames such as Questie's icon, and the last ten plates added or removed.
2.12.0: **Late nameplates.** An enemy whose plate appeared before the game knew it was hostile (often the first time you meet a mob in an area) was left without our bar until something else woke it, typically action targeting picking it. Plates are now looked at again five times a second and on every soft-target change, and one picked up late shows at once. Setting up a new bar can no longer stop halfway and leave it unshown. `/skt platesdebug` reports how many plates were picked up late and any setup step that failed.
2.11.2: Primal Bite's icon is looked up by its spell id (407995) before it is learned, and its stand-in is the Cannibalize icon the wiki lists for it, so the sample no longer shows Ferocious Bite.
2.11.1: the editor's sample shows each skill's real icon from the game (so Primal Bite is no longer the old Mangle icon). The stand-in used before the skill is learned is now the Ferocious Bite icon.
2.11.0: **Class and subclass drop-downs in the Nameplates editor.** The drop-down beside the top strip now lists classes only (My class, Druid, Rogue, Hunter). A second drop-down in the top left corner of the sample plate picks the subclass: for a Druid, Cat Form or Bear Form, so the sample can show Maul, Swipe and the Primal Bite icon. It only appears for a class with more than one set. Saves from before (which held a set's name) still work.
2.10.0: **Druid Bear Form.** The ready icons become Maul (bottom) and Swipe (top), with Primal Bite as the big icon laid over both, like Bite in Cat Form, shown when it is usable, in range and off cooldown. The combo arc counts Growl's 8 s cooldown: all five red dots while it is ready, the top one goes at 7 s left and one more each second, none from 3 s; during the last three seconds the inner three dots carry a small white dot each, counting 3, 2, 1. Driven by the game's own cooldown timer through step curves, so it works while cooldown numbers are hidden in combat. Role detection scaffold (`ns.ClassSets.Role()`): most talent points in Restoration or Balance, or any in Thick Hide, mark the other Druid roles; their sets are still to come, and the Feral set stands in for them meanwhile.
2.9.0: new defaults taken from a tuned setup: plates at 80%, dark swing strip at 80% opacity, crescent 34 px nudged 3 left, ready icons 19 px (not matched to the level box) with a 2 px gap, combo points 4 px left, quest-starter icon 46 px on Blizzard plates, button box 3 per row. Existing saved settings are untouched; Reset buttons land on these.
2.8.0: the ready icons are per class. Druid in Cat Form: Claw (bottom) and Shred (top), with the Bite/Shifting Power finisher. Hunter: Raptor Strike (bottom) and Mongoose Bite (top), left of the range crescent; an icon shows when the game says the skill is usable, the target is in its range and it is off cooldown. Other classes are added in `STACKS` in `Modules/Nameplate/Feral.lua`.
2.7.0: **swing timer** on your target's plate: a thin strip above the health bar (bar width only, under the debuffs) with a pip that travels with each swing. Melee runs left to right; ranged runs right to left, with the last 0.5 s in red at the left end. Driven by WoW Forever's own `PLAYER_SWING` event. Settings: click the strip on the sample plate.
2.6.0: the Nameplate and Plates tabs are one tab, **Nameplates**, built around a sample plate. Click a part (health bar, level box, cast bar, debuffs, quest marks, combo points, Claw/Shred icons, Bite icon, range crescent) to see only that part's settings. Drag a part to move it; drag the white square on its corner to resize it. The **Class set** drop-down picks which class's extras are on the sample: Druid (Feral), Rogue or Hunter. In the game each character shows its own class's set. New sets are added with `ns.ClassSets.Register` in `Modules/Nameplate/Designer.lua`. **Berry Mode** (2.5.0) makes every enemy bar red; the aggro flash still plays.
2.4.1: two plate sizes, normal and your target (120%, white frame). Plates that are neither your target nor the action-targeting (soft) target are 70% opaque (Other plates opacity); the soft target is solid.
2.3.0: plates default to 50% overall size, and the level box reaches back under the bar so the bar sits on top of it (the white target frame is on the bar only; the box grows with the bar when you target).
2.2.0: plates are drawn at 75% overall (Overall size slider), the level box joins the bar, neutral enemies are a soft yellow-beige, and combo points appear when combat starts (Only in combat, in the Combo options).
Plates, the red aggro bar, the debuff row and the combo/crescent/feral overlays on plates only apply to enemies. Friendly players and NPCs keep Blizzard's plate (2.1.1).
Aggro and debuffs (2.1.0):
- The bar turns red while the mob has you as its target, and flashes three times when it gets on you.
- Your own debuffs sit above the bar, left-aligned. They blink during their last three seconds; auras with no end never blink.
- Blizzard's crowd-control icon sits over the right end of the cast bar, whether or not the mob is casting. Blizzard's own buff and debuff rows are hidden (switchable).
