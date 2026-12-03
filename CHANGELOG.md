# Biggus changelog

## 1.2.2

**Fixed**
- Report posts to guild chat again. The game now lets an add-on post only while it handles your click, and Biggus sent its lines a moment later ("Interface action failed because of an AddOn"). All lines now go out with the click, through the client's current chat function.
- A report now goes out as one or two messages, its lines joined with " · ", so they can no longer arrive out of order.
- If the game still refuses (a boss fight, keystone or PvP match locks chat for add-ons), Biggus says so, and you can press Report again straight away instead of waiting 30 seconds.

## 1.2.1

**UI**
- Items of Interest: the add row no longer runs into the Report button, and its help text moved to the footer instead of wrapping beside the Add button.
- Most Wanted: hover a killer's Victims for all of them, with how often, where they kill, and their race, class and level. On World PvP, hover *Got (Most Wanted)* for everyone a guildie paid back.

## 1.2.0

**New**
- **Head to head**: the Loot tab's new *Head to head* button opens a grid of who rolls against whom. Each cell is the row's record against the column: its left half Need, its right half Greed, blue when the row wins more, red when it loses more, and faint while there are only a few rolls. Click a name to light their row and see their Need and Greed totals, their *Nemesis* and their *Favourite victim*. Hover a cell for the exact record. It follows the window's time range.
- A head-to-head roll is a blue or epic in a guild run where guildies picked the same (Need against Need, Greed against Greed): the winner beats each of the others. They are recorded from this version on and shared with guildies who have it.
- **Items of Interest**: a new tab where each guildie keeps a list of up to 20 items they're looking for, with how many they need or *many*. Shift-click an item into the box on the tab, say how many, and Add; right-click one of yours to take it off. Only items you can trade count: bind-on-pickup and quest items are refused.
- Hovering an item anywhere shows which guildies want it and how many: *Biggus wanted by Pelle (5), Hans (many)*. The lists are shared with guildies who have Biggus. `/biggus want [item] 5` and `/biggus unwant [item]` work too, and the tab's Report button posts the most wanted items to guild chat.

**UI**
- The tabs are as wide as their names, and the time range and Report buttons moved down beside the info line, to make room for the new tab.

## 1.1.0

**New**
- **Loot details**: hover a name on the Loot tab for a panel with their loot in depth: drops looted, Need and Greed rolls won, their average Need and Greed roll, a luck verdict, and the last 10 blues and epics they won on a roll, with the roll and where. Click the name to keep the panel open.
- Average rolls count every Need and Greed roll guildies make in guild runs, on any item, won or not. They are recorded from this version on, and shared with guildies who have it.
- Items on the Loot tab and in the panel show their tooltip on hover. Shift-click one to link it in chat.
- **World PvP** (was Avengers): counts every killing blow guildies land on enemy players in the open world, not only on Most Wanted players. Kills is the total: it includes their avenger kills. Revenge on the Most Wanted list is now its *Avenger* column, and *Guild Avenger* stays a title, next to the new *Apex Predator* and *Alliance's / Horde's Nightmare*. The enemies' names aren't kept. Guild member tooltips show their kills. `/biggus pvp` opens the tab.

**Changed**
- **Most Wanted** is a short, current list: the top 20 killers with a guild kill in the last 30 days, ranked by all their guild kills. When more are active, the 1-kill names with the oldest kill drop off first. The tab no longer has a time range button.

## 1.0.2

**Fixed**
- Loot and roll wins were never recorded on WoW Forever. Its loot roll messages start with a [Loot] tag, its item links use a different colour code, and it reads item data through a newer function; Biggus now handles all three. Drops, roll wins (including the short *(Need - 46) Won:* lines) and the bank's item values are counted again, with or without the full stop Forever leaves off your own "You receive loot" lines.

## 1.0.1

**New**
- **Won epics and blues**: the Loot tab's new *Won E / B* column counts every epic and blue a guildie wins on a Need or Greed roll in a guild run, whoever they rolled against. Need and Greed wins, *Dice Lord* and *Needs Everything* now count all of these wins, not only wins over other guildies.
- `/biggus rollcheck` shows what Biggus can see of loot rolls, to find out why one was not counted.

**Fixed**
- Roll wins were not counted. Newer clients only print the winner in chat, so Biggus now reads who rolled Need and Greed from the game's loot roll history.

**UI**
- The settings window wraps long setting names and grows to fit them, instead of letting the text run past its edge.
- The Loot tab's columns were rearranged around the new *Won E / B* column, and its footer explains it.
- Guild member tooltips show roll wins on their own line: epics and blues won, and the Need / Greed split.

## 1.0.0
- First public release on CurseForge.
- Guild chat reports and the *Luckiest* loot title use your own guild's name, so Biggus fits any guild.

## 0.7.0
- **Roll wins**: the Loot tab counts each guildie's Need and Greed rolls won over other guildies (only rolls where at least one other guildie also rolled). New titles *Dice Lord* and *Needs Everything*, and a Dice Lord line in the loot report.
- **Blues**: blue drops get their own chat line too, and the Loot tab calls them Blues.
- Loot and roll lines are read correctly when the game shows player names in colour or as links.

## 0.6.1
- Biggus now keeps to Blizzard's add-on rules and WoW Forever's restrictions, checked in the game:
  - Sharing sends at most one message a second and waits whenever the game locks addon messages down (in instances and fights).
  - Guild chat reports have a 30-second cooldown.
  - The savings goal's name, the only text you type that Biggus sends, goes as a logged message so it can be reported like chat.
- Most Wanted only counts the last 30 days on tooltips and warnings, and a new setting turns Most Wanted and Avengers off.
- Fixed: sharing could stop sending entirely on Forever's live realms.

## 0.6.0
- New **Avengers** tab: guildies who killed or helped kill someone on the Most Wanted list, with titles like *Guild Avenger* and *Bounty Hunter*.
- Wanted players' tooltips show how often guildies paid them back.

## 0.5.0
- New **Most Wanted** tab: enemy players who killed a guild member, read from your death recap, with the zone of the kill.
- Hovering an enemy player shows whether they're on the list; targeting one prints a warning.
- `/biggus deathcheck` shows what your last death recap contained.

## 0.4.2
- Runs are shared second-hand, so they keep spreading after the people in them log off.

## 0.4.1
- Safety: data is only taken from guild members, every value is checked, shared bank entries are checked against the real bank log, and `/biggus block` and `/biggus forget` remove a player's data.

## 0.4.0
- Sharing now uses hidden whispers (WoW Forever refuses addon messages in the guild channel), and copies catch each other up on what they missed.
- The bank history, the bank's gold and the savings goal are shared too.
- Two-part names ("Muliens Bubbleskull") are handled properly.
- `/biggus sync` shows whether sharing works.

## 0.3.0
- First release: guild bank leaderboard with titles, the savings goal, dungeon runs with guild members, a death counter, loot envy, a minimap button, tooltips and settings.
