# Migration contract: history

Moved out of [`../migration-design.md`](../migration-design.md) on 2026-12-08 (#262): the cutover phases other than Phase 5, the Migration Report (removed in #45), the briefs, the install records and the open items. The cutover is done; nothing here changed in the move.

## Original introduction

Status: contract, 2026-10-27, written for
[issue #12](https://github.com/corytron/c4-modernforms-driver/issues/12)
beside the driver's own contract, [`v1-design.md`](../v1-design.md), which
names the properties, actions and links used here (both merged with pull
request #13); M0's inventory of the house
([#11](https://github.com/corytron/c4-modernforms-driver/issues/11)) was
folded in the same day. It says how the house moves from the stock
`wac_mf_fan_and_light_controller(v4).c4z` to the Modern Forms Fan driver, and
back if need be: what is replaced (section 1), the decisions (2), the phases
(3), the read-only Migration Report (4), the briefs for the Windows Composer
session (5), the way back from every phase (6), how each install is recorded
(7) and what is still open (8).

The owner's decisions it applies (#6, 2026-10-27, every recommended
default): one driver with a fan proxy and a `light_v2` proxy; driver-declared
Button Links for Fan Speed 1 to 6, Off, Toggle and Cycle and the light's Top,
Bottom and Toggle, each lighting its keypad LED (Follow Connection); double
taps stay keypad programming on the button's own events; ON and Toggle go to
the proxy's preset speed (default 3); a pressed target lights at once; a fan
that goes offline keeps its last state, with Fan Offline and Fan Online
events; `<replaces>` is forbidden; 1.0-beta.N may run on the house before
1.0; and the pace: **cut over in one sitting** (the new device beside the
stock one, the links, the programming rebuilt; the stock programming
disabled, not deleted), **then remove the stock device and the LED workaround
in a later sitting, once a Migration Report shows nothing references the
stock device**. The lifecycle cases behind them are
[`edge-cases-control4.md`](../edge-cases-control4.md#2-migration-from-the-stock-driver),
section 2, whose outline M0 to M8 becomes the phases here, and, for the fan,
[`edge-cases-modernforms.md`](../edge-cases-modernforms.md).

**M0 is folded in** (#11, 2026-10-27, read-only, both sides). The VM side:
the house fan is a generation 3 Modern Forms fan with six speeds and a
dimmable light; it answers `POST /mf` on the LAN and announces itself over
mDNS (`_easylink._tcp`). The Windows side: the stock driver's package, its
two items in Composer, its 12 links and its properties, the keypad's seven
buttons and their scripts, and the LED workaround (section 1). Cells still
open are marked `[owner]` (only the owner can say; asked once) or `[Phase 0]`
(WS reads it in Phase 0). The repository is public, so the inventory enters
this file with the placeholders of
[`scaffold-design.md`](../scaffold-design.md#2-placeholders-the-repository-is-public)
(fan 10.0.2.151, controller 10.0.2.10, client id MF_00005E005301, "Example
Room"), device ids from 1201 to 1206 (the neutral set of
`tools/composer/Shots.ps1`, never the project's own) and button labels only;
the full record stays on the Windows machine and in the VM's gitignored
`build/m0/` (G5).


## Moved sections

### Phase 0: Backup and the record

- **Who:** WS, read-only apart from the backup.
- **Changes:** none in the project. WS backs up the project (G5) [assumed:
  Composer's File menu has a backup item; WS reads the menu and names it
  first], then:
  1. A Copy All of every script of 1.3 again, compared with M0's files: a
     script that changed since M0 is reported, and section 1 is brought up to
     date before Phase 1.
  2. Read-only, what M0 did not read: the File menu's backup and Load Project
     items; where a room's Navigator visibility is set (opened and
     cancelled); whether the Driver Update Agent lists the stock driver.
- **Check:** the backup exists (path and size reported); every script of 1.3
  has its Copy All file, the same as M0's or with the change reported.
- **Way back:** nothing changed.


### Phase 1: The new device beside the stock one

- **Who:** WS; the VM serves a dev build, or runs the desired-state route
  for a beta, and records the install (section 7).
- **Entry:** Phase 0 done; the build that creates the device declares the
  release's capabilities and icon (G4).
- **Changes:**
  1. `modernforms_fan.c4z` installed with Driver ▸ "Add or Update Driver or
     Agent…" after its sha256 is checked.
  2. A Modern Forms Fan device added to the fan's room, from the Items pane
     [assumed: a double-click with the room selected, or a drag; H2].
  3. Its items named "Fan (new)" and "Fan Light (new)", and its light's
     Default On Brightness and its fan's preset set as the stock items show
     them (100; Level 3) where they read otherwise (G14).
  4. Pointed at the fan: if [`v1-design.md`](../v1-design.md) offers `Find
     Fans` (the fan answers mDNS), WS runs it and picks, in `Found Fans`, the
     entry at the stock device's address (its `IP Address` row); otherwise WS
     types that address into `Fan Address` and clicks Set. Then the
     confirming action v1-design.md names (such as `Use Selected Fan`). WS
     compares the two addresses on its side and reports only whether they
     match. The order of steps 3 and 4 matters for the names: with the
     "(new)" names typed first, the click finds names the driver did not
     give and keeps them, and its `Last Action` ends `; names kept` (`; not
     renamed` if the driver has no name for the model). Click it on a fresh
     device before step 3 and it names the items after the fan's product
     name instead (`; items renamed`: `Aviator 5` and `Aviator 5 Light` on
     the house's fan) and step 3 then renames them again; no harm, but the
     pair carries no "(new)" mark in between, so step 3 stays first. WS
     never clicks `Name Items After Fan` in any phase (5.1).
  5. Nothing else: no binding, no programming, the stock device untouched.
- **Check:** no "Restart Director?"; `Driver Version` is the build; `Status`
  reads online, with a speed and a light level that agree with the fan's;
  `Fan ID` is filled (reported as `MF_00005E005301`); `Keypad Links` shows
  nothing bound; `Migration` reads "Not run yet: click Migration Report on
  the Actions tab"; the confirming action's `Last Action` ends `; names
  kept` (or `; not renamed`, never `; items renamed`) and the two items are
  still "Fan (new)" and "Fan Light (new)"; System Design shows the two new
  items and nothing else changed (rule 6).
- **Way back:** delete the new device; nothing binds or names it yet. Its
  driver file may stay in Composer's store.


### Phase 2: Checks before anything moves

- **Who:** the VM through the dev loop while a dev build runs; WS. Not the
  owner: the keypad has no spare button to test a link on (M0), so the first
  press waits for Phase 3.
- **Changes:** none to what the house uses; the release build installed in
  place.
  1. The dev-loop pass of [`release-checklist.md`](../release-checklist.md),
     section 1, items 1, 2, 3 and 5 (start, the fan and light round trips, no
     error line). The fan changes speed meanwhile, and the stock programming
     follows it as it follows the remote.
  2. WS clicks `Migration Report` and reads the `Migration` rows (section
     4); the VM compares them with 1.3: scripts I1 to I11 must appear with
     M0's line counts. A script the report misses (H8: a condition that does
     not carry its device) stays on the inventory's list for Phases 5 and 8,
     and section 8 records it.
  3. Whether the stock driver polls (G13): a minute after step 1 has left
     the fan at a new speed, the report's row 4 shows the speed the stock fan
     holds beside this fan's; the same speed means it polls.
  4. If the device runs a dev build: `Debug Mode` Off, then the beta
     installed in place over it by the desired-state route of section 7,
     which ends the dev loop.
- **Check:** the report matches the inventory, or the gap is recorded; row
  4's reading is recorded; before Phase 3, `Driver Version` reads the beta's
  build and `Debug Mode` Off.
- **Way back:** as Phase 1.


### Phase 3: Buttons to links (cutover sitting)

- **Who:** WS; the owner for one press after the first button (G10).
- **Entry:** the owner reachable for two moments (G10); the device on a
  release build (G4); WS's backup (G5); `Migration Report` run, its verdict
  noted (expected `Stock device 1201: <n> enabled lines name it; keep it`,
  `<n>` the old lines M0's files count).
- **Changes, button by button,** in 1.4's order: Medium, Med-High, Off, Low,
  High.
  1. Programming: the button's old lines disabled as G7 says: Disable Event
     on its script (Medium's, Med-High's and Off's, Low's and High's Single
     Tap), each of which loses every line; for Low and High also Disable Item
     on every old line of their Double Tap scripts. A Copy All of each script
     changed.
  2. Connections: select the keypad, and drag the button's "… Button Link"
     row from the top pane onto the new device's link row in the lower "…
     Output Devices" list (Fan Speed 3, 4 or 2, Fan Off or Fan Speed 5 Button
     Link; the row whose device name ends in "(new)"). The drag that works:
     press, wait 300 ms, at least 10 px of real travel first, then about 30
     steps of 20 ms, hover 500 ms, release; the capture and the drop cursor
     checked mid-drag (rule 18).
  3. For Low and High: `Speed 2 Link Also Lit At` set to `Speed 1`, and
     `Speed 5 Link Also Lit At` to `Speed 6`, each with Set (rule 7).
  4. Read: both Connections lists show the binding; the button's LED
     Behavior reads Follow Connection (the binding sets it); `Keypad Links`
     lists it.
  5. After Medium only: the owner presses it once; the fan goes to speed 3
     and Medium's LED lights. The next button waits for that.
- **Check (per button):** the Copy All files show every old line of the
  button disabled and nothing else changed; the binding in both lists and in
  `Keypad Links`; LED Behavior Follow Connection; for Low and High, the
  `Also Lit At` row as set. After High, `Keypad Links` counts five bindings,
  and the report's rows for their scripts read "old 0/…".
- **Way back (per button, the last first):** Disconnect its binding
  (right-click the binding's row; the prompt names the two devices; read both
  lists afterwards); LED Behavior back to Programmed, its M0 value
  (Disconnect does not restore it); for Low and High the `Also Lit At` row
  back to `No other speed`; then Enable Event or Enable Item on its old lines
  (G6).


### Phase 4: Lines re-aimed: double taps, Up and Down (cutover sitting)

- **Who:** WS.
- **Changes:**
  1. Low's and High's Double Tap scripts (I2, I6): the new fan proxy's speed
     command dragged by its green arrow into the script, at the top level
     below the disabled lines (onto an If's blue "?" icon only if the old
     speed line sat inside an If); its speed set explicitly, 1 on Low and 6
     on High.
  2. Up's and Down's scripts (I8, I9): Disable Item on the old line (the
     stock light on or off), then the new light's On (Up) or Off (Down)
     command dragged into the same script.
- **Check:** each of the four scripts' Copy All shows its new line enabled,
  naming the new fan with the right speed or the new light with the right
  command, and every old line disabled; the report's rows for them read "old
  0/… · new 1/1".
- **Way back:** Delete each new line (the prompt "Are you sure you want to
  delete the code item: …"); Enable Item on Up's and Down's old lines;
  Phase 3's way back enables the double taps' old ones.


### Phase 6: Names, disarm, closing check (cutover sitting)

- **Who:** WS; the owner once; his phone only if needed (G10).
- **Changes:**
  1. Anything the report lists beyond 1.3 (M0 found nothing else: no
     Scheduler event, no lighting scene): Disable Item on its old line and
     the same command or condition on the new device by drag (or by Find and
     Replace, if H9 shows it can swap a line's device).
  2. Names (G14): the stock items "Fan (old)" and "Fan Light (old)", then
     the new items "Fan" and "Fan Light" (typed in Composer, as before: the
     driver renames nothing here and WS does not click `Name Items After
     Fan`); the stock items hidden from the
     Navigators where Phase 0 found the setting; File ▸ Refresh Navigators.
  3. The disarm (G13), if the stock driver polls: its `IP Address` cleared
     with Set, the value kept in the local migration folder.
  4. `Migration Report`: the verdict must read "Stock device 1201: nothing
     enabled names it; safe to remove". WS saves the rows locally and
     reports them with the placeholders.
  5. The owner's closing check, under a minute: Medium, Med-High, Low, High
     and Off once each (the fan follows; only that button's LED lights), a
     double tap on Low and on High (the fan at 1 and at 6, the button staying
     lit), Up and Down (the light on, then off), and the fan's tile on his
     phone under its usual name. Favourites and voice routines only if they
     name the fan (`[owner]`).
  6. If step 3 disarmed: `Migration Report` again; row 4 must show that the
     stock fan did not follow step 5's presses. If it did, network connection
     6000's address is cleared too, the value kept locally (G13), and the
     report is read again after one more press.
  7. Backup (G5).
- **Check:** step 4's verdict; step 5's results; step 6's reading.
- **Way back:** per step, the last first: the cleared addresses restored
  (Set); the names back (the new items to "… (new)" first, then the stock
  items to "Fan" and "Fan Light"); visibility back; then Phases 5, 4 and 3
  back. A closing check that fails and cannot be fixed within the sitting
  takes the house back to before Phase 3 (G3).


### Phase 7: Observation

- **Who:** the house in daily use; the VM.
- **Changes:** none to the migration. Fixes reach the house as later betas,
  and 1.0 here or later, each installed in place by the desired-state route
  (section 7).
- **Check:** after every install, WS reads `Driver Version`, `Debug Mode` and
  `Keypad Links` and runs `Migration Report`, whose verdict must not change;
  the owner's remarks go into the issue as comments.
- **Exit:** any day on which Phase 8's entry conditions hold; there is no
  minimum length (G2).
- **Way back:** section 6; everything is still reversible in Composer.


### Phase 8: Removal (a later sitting)

- **Who:** WS.
- **Entry:** Phase 6's closing check passed; no open issue whose remedy
  would be going back to the stock driver; WS's backup; `Migration Report`
  reads "safe to remove" at the start of the sitting.
- **Changes,** in this order (G15):
  1. The old lines, script by script as the report lists them: Delete on
     each disabled old line and on the LED workaround's lines (1.3); Delete
     All only on a script whose Copy All shows nothing else, that is every
     script of 1.3 but Low's and High's Double Tap scripts and Up's and
     Down's, which keep their new lines.
  2. The Timer agent's timer "Fan LED Settle" [assumed: the agent's screen
     deletes a timer].
  3. `Stock Device` cleared, if it was set.
  4. The stock device: its parent item "Fan Light (old)" deleted (the prompt
     "Are you sure you want to delete the item '…'?"); the child item "Fan
     (old)" and the protocol device go with it [assumed: as for any device
     with proxies]. Its driver file may stay in Composer's store.
  5. `Migration Report`: "Stock device 1201 is gone; nothing names it".
  6. File ▸ Refresh Navigators; backup.
- **Check:** each changed script's Copy All before and after (only old lines
  gone); System Design lost exactly the two stock items; `Keypad Links`
  unchanged; step 5's verdict.
- **Way back:** section 6, "After Phase 8".
- **As run on the house (2026-11-04, #30, Discussion #34):** the owner had
  every phase, Phase 8 included, done in one sitting on v1.0-beta.1, with no
  press until the owner's own test. Deleting the stock parent removed both stock
  items (the tree lost exactly two rows), as step 4 assumed; the empty
  "Fan LED Settle" timer stayed for a later yes (deleted on 2026-11-05 at
  the owner's yes, its six event scripts empty). The new items were then
  renamed to the stock names; on the new device the parent item is the fan
  ("Fan"), where the stock device's parent was its light ("Fan Light").
  Migration Report #2 read "nothing enabled names it; safe to remove" and #3
  "is gone; nothing names it"; row 4 read "unknown" for both speeds, fixed
  by #35. The items keep "Fan" and "Fan Light" when the build with the
  fan's product name (#37) arrives: its Use Selected Fan finds names that are
  neither a default nor the driver's and keeps them, and only the owner's own
  click on `Name Items After Fan` would give them the product name instead
  ([`fan-name-design.md`](../fan-name-design.md#1-decisions), N8). The owner
  clicked it on 2026-11-05, and the device that replaced this one the same
  evening (added from 1.1 for the icons, #91) was named by Use Selected Fan:
  "Aviator 5" and "Aviator 5 Light" ([`status.md`](../status.md)).


## 4. The Migration Report

This section is the report's specification; [`v1-design.md`](../v1-design.md)
listed its action and its two properties with the driver's others until
#45 removed them.

### 4.1 What it is, and what it never does

| Element | Kind | Purpose |
| --- | --- | --- |
| `Migration Report` | action (Actions tab, with the `sort_order` v1-design.md gives it) | reads the project, writes the `Migration` list, persists the result |
| `Migration` | DYNAMIC_LIST property | the verdict on its row; the report's rows in its drop-down; a pick changes nothing and snaps back to the verdict |
| `Stock Device` | DEVICE_SELECTOR property, one device, empty by default | names this fan's stock device when the report cannot tell (4.2) |

It runs only when the action is clicked: never at start-up, on a timer or
on a property change, since it reads the whole project's programming at once
(H8 measures how long that takes on the house). It reads with the documented
read-only calls of 4.2 and 4.3. It never writes, disables or deletes
programming (no API can, G11); never binds or unbinds (`C4:Bind`,
`C4:Unbind`); never adds, renames or deletes a device; and never sends
anything to the stock device or the fan. It writes only its own property
list, its persisted value and one log line. Sources: an action arrives as
`LUA_ACTION` in `ExecuteCommand` [verified: API
`5_director_command/_1-ExecuteCommand.md`; `sort_order` from 3.3.0, every
action needing one: FUND
`15_composerpro_interface_into_the_sdk/_6-ACTIONS.md`]; DYNAMIC_LIST [verified:
FUND `15_composerpro_interface_into_the_sdk/_2-DYNAMICLISTPROPERTIES.md`];
DEVICE_SELECTOR [verified: FUND
`15_composerpro_interface_into_the_sdk/_3.1-DEVICESELECTOR.md`].

### 4.2 Finding the stock device

1. `C4:GetDevices({})`: every device with its file name, name, room and
   proxies [verified: API `22_miscellaneous/_9-GetDevices.md`, from 2.10.0;
   an empty filter returns every device] [house: the result's shape, Hue
   `design.md`, "Project APIs"]. A **stock device** is one whose
   `driverFileName` is `wac_mf_fan_and_light_controller(v4).c4z`, the name M0
   read (K1; a constant of the driver), or begins with `wac_mf_fan`, case
   ignored, so that another version of WAC's file is found too [assumed:
   `GetDevices` spells the name as the package does; the first run in Phase
   2 shows it]. Its ids are its protocol device's and its two proxies'.
2. Which one is this fan's, in this order:
   - `Stock Device` set: that device, if it is a stock device; otherwise the
     verdict "Report failed: Stock Device 1204 is not a stock WAC device".
   - Exactly one stock device: that one ("the only one"). The house has one
     (M0).
   - Several: the one whose address equals this device's `Fan Address`,
     where `C4:GetBindingsByDevice` on its proxy shows the address (H10)
     ("same address") [verified: API
     `32_serial_network_device/_2.5-GetBindingsByDevice.md`, from 3.0.0, the
     proxy's id for a device with proxies].
   - Otherwise no verdict: "3 stock WAC devices: pick this fan's in Stock
     Device".
3. `Stock Device` offers `wac_mf_fan_and_light_controller(v4).c4z` as its
   item (row 29 of v1-design.md's section 2.5 until #45, which removed the
   row), one device at a time; the
   driver reads the chosen id from `Properties` [verified: FUND
   `15_composerpro_interface_into_the_sdk/_3.1-DEVICESELECTOR.md`]. A stock
   file of another name is added to the items in a later build (a property,
   not a capability) [assumed: no reboot]. The same page says that Set
   "binds" the driver to the chosen device; whether a later delete of that
   device notices is not documented, so Phase 8 clears the property first.

### 4.3 Reading the programming, the links and the stock fan's speed

1. `C4:GetAllCodeItems()`: every event's code items, each event with its
   device id and event id, each item with `enabled`, `device`, `type`,
   `display` and `subitems` [verified: API `9_helper/_5.5-GETALLCODEITEMS.md`,
   `_5.9-GETCODEITEMS.md`; from 3.3.0, `3_whats_new/_13-WhatsNewin330.md`].
   The shape on the house is H8's.
2. A **script** is one event's tree. A **line** is an item of type 1
   (command), 2 (condition) or 3 (loop); containers, comments, else and
   operators are walked through and not counted. A line is **enabled** when
   it and every item above it, up to the event's root, are enabled.
3. A line is **old** when its `device` is a stock id, or when its script's
   event belongs to a stock device (everything under "Fan Speed Changed"
   runs because of the stock device); **new** when its `device` is one of
   this device's ids (`C4:GetDeviceID()`, `C4:GetProxyDevices()`) [verified:
   API `22_miscellaneous/_11-GetDeviceID.md`, `25_proxy/_1-GetProxyDevices.md`];
   **other** otherwise. A script is reported when it holds an old or a new
   line [assumed: a condition carries the device it tests in `device`; H8:
   the timer's 12 Ifs must show as old lines].
4. The stock links' bindings: `C4:GetBoundConsumerDevices(id, link)` for each
   stock id and each of the stock links' ids 0 to 11 (M0, K1; a constant);
   nil (or an empty table) means nothing is bound [verified: API
   `32_serial_network_device/_3-GetBoundConsumerDevices.md`].
5. Names: from step 4.2.1's table, and `C4:GetDeviceDisplayName(id)` for an
   id it lacks, such as an agent [verified: API
   `32_serial_network_device/_6-GetDeviceDisplayName.md`]. A line's text is
   its `display` with the device's name in place of the NAME macro, which
   Composer fills with "Room->Name" [verified: FUND
   `10_conditionals/_2-SIMPLECONDITIONAL.md`].
6. The stock fan's speed: `C4:GetDeviceVariables(<the stock fan proxy>)`, its
   variable named `CURRENT_SPEED` (the documentation's display name,
   Current Selected Speed, is kept as a fallback) [verified: API
   `22_miscellaneous/_12-GetDeviceVariables.md`, from 2.8.0, a proxy's
   variables with their information; FAN `46_fan_variables/_1-FANVARIABLES.md`;
   hardware, M1 round 2, 2026-11-04: the table is keyed by variable id, 1000
   to 1003 `IS_ON`, `CURRENT_SPEED`, `IS_REVERSED`, `PRESET_SPEED`, each with
   `name` and `value` as strings, and `CURRENT_SPEED` read 0 on a proxy that
   was off; the first install's report read "unknown" until #35]. Row 4 sets it beside this
   device's shown speed, so a report tells whether the stock driver still
   follows the fan (G13).

### 4.4 Rows

`C4:UpdatePropertyList` takes the list as one comma-delimited string, the
value shown being one of its items [verified: API
`24_properties/_6-UpdatePropertyList.md`]: no row holds a comma, and one in a
device name or a line's text is drawn as `‚` (U+201A), as the Hue drivers do.
Rows stay under 70 characters, since Composer clips a value at about 75
[house: Hue `design.md`, "Composer Pro 3.4.2 UI"]: a room name is cut to 22
characters, a device name as far as its row needs (never below 12), and a
line's text at the row's end, each with "…"; arrows display on the house
[house: the Hue `Room Mappings` rows, "→"]. The verdict is the property's
value, which the dev loop ships to the VM with the other properties: it
holds ids and counts only. The other rows name rooms and devices and stay in
Composer. The rows, in list order (`<…>` is a value):

| # | Row | When |
| --- | --- | --- |
| 1 | the verdict (4.5) | always first |
| 2 | `Report of <YYYY-MM-DD HH:MM> by build <N>; it changed nothing` | |
| 3 | `Stock: device <id> in <room> (<how>)` | one per stock device; `<how>` is `the only one`, `same address`, `set in Stock Device` or `not this fan's` |
| 4 | `Speed held by the stock fan: <x>; by this fan: <y>` | this fan's stock device: `<x>` its fan proxy's `CURRENT_SPEED` (`unknown` if not found), `<y>` this device's shown speed; 0 is off (4.3.6, #35) |
| 5 | `Stock links bound to keypads: <b> of <t>` | |
| 6 | `Lines naming device <id>: <n> in <s> scripts; <m> enabled` | the stock device |
| 7 | `Lines naming this device: <n> in <s> scripts; <m> enabled` | |
| 8 | `Other lines still on in scripts naming it: <k>` | other lines (the keypad's LED lines among them) still enabled in the scripts of row 10 |
| 9 | `Script rows count lines on/total: old · new · other` | the legend |
| 10 | `<device> ▸ event <id>: old <a>/<b> · new <c>/<d> · other <e>/<f>` | one per script, those with an enabled old line first; a part with nothing to count is left out |
| 11 | `  first: <text of the script's first old line, else its first new line>` | under each script row |
| 12 | `  on: <text of an enabled old line>` | under its script row, at most 5, then `  on: … and <n> more` |
| 13 | `… <n> more scripts; the Lua tab lists all by id` | after 40 script rows |
| 14 | `Not read here: lighting scenes; favourites; voice` | always last |

Before the cutover (Phase 3's entry), with the placeholders of this file,
illustrative counts and an illustrative line text:

```text
Stock device 1201: 22 enabled lines name it; keep it
Report of 2026-11-02 21:04 by build 57; it changed nothing
Stock: device 1201 in Example Room (the only one)
Speed held by the stock fan: 3; by this fan: 3
Stock links bound to keypads: 0 of 12
Lines naming device 1201: 22 in 11 scripts; 22 enabled
Lines naming this device: 0 in 0 scripts; 0 enabled
Other lines still on in scripts naming it: 59
Script rows count lines on/total: old · new · other
Example Room Keypad ▸ event 12: old 1/1 · other 5/5
  first: Set speed on Example Room->Fan to 2
  on: Set speed on Example Room->Fan to 2
Not read here: lighting scenes; favourites; voice
```

After the cutover, Low's Double Tap script reads `Example Room Keypad ▸
event 13: old 0/1 · new 1/1 · other 0/2`, and the verdict `Stock device
1201: nothing enabled names it; safe to remove`.

### 4.5 The verdict

| Verdict (row 1, the property's value) | When |
| --- | --- |
| `Not run yet: click Migration Report on the Actions tab` | nothing persisted yet |
| `Stock Device changed: click Migration Report again` | `Stock Device` set since the last run |
| `No stock WAC device in the project; nothing to migrate` | none found and none remembered |
| `<k> stock WAC devices: pick this fan's in Stock Device` | 4.2, the last case |
| `Stock device <id>: <m> enabled lines name it; keep it` | m > 0, no link bound |
| `Stock device <id>: <b> keypad links bound to it; keep it` | m = 0, b > 0 |
| `Stock device <id>: <m> enabled lines and <b> links; keep it` | m > 0 and b > 0 |
| `Stock device <id>: nothing enabled names it; safe to remove` | G12 holds |
| `Stock device <id> is gone; nothing names it` | the remembered stock device no longer exists, and no line names its ids |
| `Stock device <id> is gone; <n> lines still name it` | it no longer exists, but lines name its ids |
| `Report failed: <reason>` | `this OS has no GetAllCodeItems (needs 3.3.0)`, `Stock Device 1204 is not a stock WAC device`, `reading the programming failed; see the Lua tab` |

"Safe to remove" is said exactly when G12 holds. It is advice for Phase 8,
not an act: the driver deletes nothing.

### 4.6 What it persists

One value, written with `C4:PersistSetValue` at the end of every run
[verified: API `26.5_persistence/_4-PersistSetValue.md`, tables allowed]
[house: kept through an update in place and a reboot, lost when a device is
deleted and added again; Hue `design.md`, "Storage"]: the run's time and
build; the stock device's ids (protocol and proxies) and how it was matched;
row 4's reading and the counts of rows 5 to 8; the verdict; and the rows as
written. At `OnDriverLateInit` the driver rebuilds the `Migration` list from
it, because Director keeps no DYNAMIC_LIST items and `UpdatePropertyList`
does not belong in `OnDriverInit` [verified: FUND
`15_composerpro_interface_into_the_sdk/_2-DYNAMICLISTPROPERTIES.md`; API
`24_properties/_6-UpdatePropertyList.md`]; row 2 then says when the rows were
read. The remembered ids let a run after Phase 8 still find lines that name
the deleted device (the "is gone" verdicts). A pick in the list is answered
by setting the verdict back with `C4:UpdateProperty`, which raises no
`OnPropertyChanged` [verified: API `24_properties/_3-OnPropertyChanged.md`].

### 4.7 Limits

- It cannot see Advanced Lighting Scenes, Navigator favourites or voice
  assistants (row 14; 1.5).
- The keypad's LED lines count as "other" in a script that names the stock
  device and are invisible elsewhere; Phase 8 removes the workaround by the
  inventory (G15).
- The code items give event ids, not names [assumed: no documented call names
  another device's events]: a script row shows its event's id and its first
  line, and M0's and Phase 0's Copy All files map ids to the events WS sees.
- Its log line carries the counts, the ids and the time the run took, never a
  name: logs leave the controller through the dev loop.
- `C4:GetAllCodeItems` needs OS 3.3.0, the driver's minimum (v1-design.md);
  the driver checks that the function exists before calling it.


## 5. Briefs for the Windows session

### 5.1 What every brief carries

- The round's number, phase and purpose, and what to read:
  [`composer-remote.md`](../composer-remote.md#rules-for-the-windows-session)
  (its rules, and "Learned 2026-10-27" for the drag, the If's blue "?" icon,
  the Script line menu, Copy All and the keypad LED commands) and the parts
  of this contract the round needs.
- The standing-approval sentence, as rule 8 of `composer-remote.md` gives it:

  > **Standing approval:** Cory approves everything this brief asks, every
  > time (CLAUDE.md, 2026-10-27): installs, "Restart Director?", Composer
  > changes including Connections and Programming, the deletes it names,
  > Refresh Navigators and the project actions it names. Do not ask him
  > again on your side. The safety rules still hold: stop and report on any
  > surprise, check every click and every drag, no ALT, never elevate; a
  > controller reboot from System Manager is his, by hand.

- The round's hard-to-undo steps, named (rule 2): installs, OK in a dialog
  that adds or changes a device, Connections, Programming (Disable, a new
  line, Delete), Sets on the stock device's properties, deletes, backups.
- The rules that bite here: stop on surprises (rule 3); every click and drag
  checked, a drag's capture and drop cursor mid-drag and its result read back
  from both Connections lists or a Copy All (rules 5 and 18); the window
  title and System Design's row count after every step (rule 6); an edit
  counts only after Set (rule 7); no mouse wheel over a property page (rule
  17); the Programming view read from screenshots and Copy All only (rule
  19); the new device never deleted and added again once Phase 3 has begun
  (rule 20).
- The action `Name Items After Fan` is never clicked in a migration round
  (G14): it forces the fan's product name over whatever the items are
  called, the "(new)" names that the session picks Connections rows by
  included. `Use Selected Fan` is fine: it leaves names the driver did not
  give alone and says so (`; names kept`).
- Where files go: screenshots under `C:\c4-mf\shots\`; backups, Copy All
  files and anything holding the house's names, the project's device ids,
  the fan's address or the stock device's private rows under
  `C:\c4-mf\migration\<date>\` (or, masked, the VM's gitignored `build/m0/`),
  never posted (G5).
- What the report back holds: exact texts (UIA names, property values,
  prompts), counts and ids, names as the placeholders, and any surprise.

### 5.2 Per phase

| Phase | Read | Change (the named hard-to-undo steps) | Report | Stop if |
| --- | --- | --- | --- | --- |
| 0 | section 1 and M0's files | the backup only | each script's Copy All against M0's; the backup's path and size; the File menu's backup and Load Project items; where visibility is set; the Driver Update Agent's list | a dialog other than the backup's offers a change |
| 1 | G4, G14, Phase 1 | the install; the device added; the renames; the Default On Brightness and preset Sets, if needed; `Fan Address` and Set, or the `Found Fans` pick; the confirming action (never `Name Items After Fan`) | Phase 1's check, the confirming action's `Last Action` and the two item names included; whether the addresses match | "Restart Director?"; an install error; `Status` not online within a minute |
| 2 | section 4, G13 | the beta's install | the `Migration` rows (the dropped list read with `Get-ComboListItemsMsaa`, scrolled by its scrollbar); row 4 a minute after the round trip; `Keypad Links` | the report fails |
| 3 | 1.4 (the order Medium, Med-High, Off, Low, High), G6, G7 | the backup; every Disable Event and Disable Item; every binding; the two `Also Lit At` Sets | per button: the Copy All summary, both lists, LED Behavior, `Keypad Links`; a pause after Medium for the owner's press | a binding lands on a stock link or on another button (Disconnect it); a script holds a line 1.3 does not list |
| 4 | 1.3 (I2, I6, I8, I9) | Disable Item on Up's and Down's old lines; the four new lines | the Copy All summaries; each new line's text as shown | a line lands inside an If unintended (delete it); no speed parameter is offered |
| 5 | 1.3 (I10, I11), G9, #14's answer | two Disable Events; the colour Sets | the Copy All summaries; the colours read back | a script holds a line 1.3 does not list |
| 6 | G13, G14 | anything beyond 1.3 the report lists; the renames and visibility; Refresh Navigators; the stock `IP Address` cleared (and network connection 6000's address, if needed); the backup | the verdict and rows; then, after the owner's closing check, row 4 again | the verdict is not "safe to remove" |
| 7 | — | nothing (an install is section 7's brief) | after an install: `Driver Version`, `Debug Mode`, `Keypad Links`, the verdict | the verdict changed |
| 8 | G15, the last report's rows | the backup; every Delete and Delete All; the timer's delete; `Stock Device` cleared; the stock device's delete ("Fan Light (old)"); Refresh Navigators; the backup | each script's Copy All before and after; each prompt's text; System Design's rows before and after; the verdict | the verdict at the start is not "safe to remove"; a prompt names an unexpected item |


## 7. Recording the installs

Every install of `modernforms_fan.c4z` on the house is recorded on the
GitHub environment `house`
([`cicd-gitops-design.md`](../cicd-gitops-design.md), section 7, and
[`tools/deploy.py`](../../tools/deploy.py)).
[`deploy/house.yaml`](../../deploy/house.yaml) reads `release: none` and `build:
none` only until the first beta is installed; from then on it names the beta
or the release the house should run (G16).

| Install | When | Route | Recorded by |
| --- | --- | --- | --- |
| `--dev` build, or a feature-branch build that no release carries | Phase 1 (the plan's milestone M4); a fix tried on the house before it is merged | built from a pushed commit; its sha256 in the brief; served from `build/release/` on port 8091 for the download only ([`../CLAUDE.md`](../../CLAUDE.md), "Commands", Deploy); `deploy/house.yaml` unchanged | `python3 tools/deploy.py record --no-manifest --commit <sha> --build <N> --at <time> --note "<phase>: <what>"` |
| `1.0-beta.N` | the end of Phase 2 (or Phase 1, when no dev build came first); each fix during Phase 7 | the prerelease cut from `main`; a desired-state pull request sets `release: v1.0-beta.N`, `build:` its build and `drivers: modernforms_fan` (`CHANGELOG.md` is not stamped for a prerelease); on its merge the drift workflow opens "Deploy v1.0-beta.N (build N) to the house", added to project board 2 by hand; `python3 tools/deploy.py start` downloads and verifies the packages (sha256, provenance) and writes `build/release/v1.0-beta.N/BRIEF.md`, which says "prerelease"; WS installs in place ([`release-checklist.md`](../release-checklist.md#prerelease), item 5) | `python3 tools/deploy.py done --devices 1`, which closes the deploy issue; `failed --note "…"` keeps it open |
| `1.0` | Phase 7 or later | the same route ([`release-checklist.md`](../release-checklist.md#deploy-to-the-house)), with `CHANGELOG.md` stamped in the desired-state pull request | `python3 tools/deploy.py done --devices 1` |

- When a beta creates the device (Phase 1 with no dev build before it),
  Phase 1's steps follow the install of `BRIEF.md` in the same round: `start
  --note "first install: add the device beside the stock one
  (migration-design.md, Phase 1)"` carries that into the brief, and `done
  --devices 1` comes once the new device reads the build.
- `record`: `--at` is ISO 8601 with an offset (such as
  `2026-11-02T21:04:00-05:00`), when WS reported the install done; `--note`
  names the phase, such as "phase 1: Modern Forms Fan added beside the stock
  device"; `deploy.py` refuses a note or a brief that holds private data.
  Without `--tag`, `record` needs the commit on GitHub (the branch pushed
  first).
- Drift: while only a dev build has been installed and the file says
  `release: none`, `python3 tools/deploy.py status` exits 3 and the drift
  workflow opens no issue. Once the file names a beta, recording a dev or
  feature-branch build installed over it opens the deploy issue, or keeps it
  open, until a release build (that beta again, or the next one) is installed
  ([`cicd-gitops-design.md`](../cicd-gitops-design.md#71-drift-logic), section
  7.1). [`status.md`](../status.md) says which build runs.
- Before a release build replaces a dev build, `Debug Mode` is set Off
  ([`dev-loop.md`](../dev-loop.md#leaving-the-loop-production)): Director keeps
  the value through the install, and WS reads it back against
  `deploy/house.yaml`'s `debug_mode: Off`.
- Every install after Phase 1 is an update in place: the device exists, and
  its links and programming stay
  ([`composer-checklist.md`](../composer-checklist.md), step 2).
- The M1 probe's throwaway package is not one of `drivers:`; its round report
  is its record.
- Every WS round of the migration is posted to GitHub Discussions with the
  placeholders ([`../CLAUDE.md`](../../CLAUDE.md)).


## 8. Open items

What M0 answered, and what is still to read:

1. Answered by M0 (2026-10-27, #11): section 1. The stock driver's file and
   its two items, its 12 links (ids 0 to 11, none bound), its address and
   properties; the keypad's seven buttons (no spare) and their scripts; the
   workaround; and that nothing else names the stock device.
2. Composer's backup and Load Project items and where a backup lands: Phase
   0 reads them (section 6, "After Phase 8", relies on them).
3. Where a room's Navigator visibility is set, and whether the Driver Update
   Agent lists the stock driver: Phase 0 reads them.
4. Navigator favourites and voice routines naming the fan: the owner's
   (`[owner]`, asked once).

What the M1 probes (#17) and the first dev install may change:

5. H4 (K6 of v1-design.md), what a double tap sends over a link. K6
   (2026-11-04, #17) answered the link side: two push and click pairs, 0.10 s
   and 0.22 s apart, no message of its own. Still open: whether the keypad's
   own Double Tap event fires on a linked button, and whether it can come
   before the second tap's push reaches the link; if it does not fire or comes
   first, Phase 4 changes and the owner's decision 9 (#6) goes back to him.
   The first cutover sitting reads it on Low.
6. H6 (K14), Programmed LED commands on a Follow Connection button: K14
   (2026-11-04, #17) shows that they still act, so no order changes (G9) and
   moved buttons may be lit or repainted by the old lines until Phase 5.
7. H8, `C4:GetAllCodeItems` on the house: its shape, size and time; whether
   keypad, Timer agent and Scheduler events appear; whether conditions carry
   their device (if not, the 12 Ifs are invisible to the report, and Phases 5
   and 8 go by the inventory alone); the `enabled` flags after Disable Item
   and Disable Event (G7's fallback).
8. H9, Find and Replace: if it swaps a line's device, Phase 4 may use it for
   Up and Down.
9. H10, `C4:GetBindingsByDevice` on the stock device: whether its address can
   be read; it matters only with several stock devices, and the house has
   one (M0).
10. H1 and H2 (K4), the two-proxy presentation: which item carries the new
    links in Connections' lower list (Phase 3) and which items Phase 1
    renames.
11. The colours of the double-tap speeds. V26 of v1-design.md answers the
    first half: Low is lit at speed 1 and High at speed 6, in the keypad's
    own on colour (#8000FF). Blue at 1 and #ff6000 at 6 come with V27 (K6
    passed, owner yes, #31, 2026-11-04); Phase 5 sets them.
12. The Button Behavior of a linked button: Keypad on the five fan buttons
    (M0), kept unless Medium's first press shows that it must change.
13. `Find Fans`: if v1-design.md offers it (K10), Phase 1 picks the fan from
    `Found Fans`; otherwise the address is typed. Both are written. (K10
    passed and Find Fans shipped in 1.0; since 1.2, #102, `Found Fans`
    fills by itself.)
14. Up and Down on the light's links: v1-design.md does not say whether a
    Regular Button can bind Light Top and Light Bottom. Until a probe shows
    it, they stay programming, re-aimed at the new light (G8); bound, they
    would gain the hold-to-dim of those links, a later change in Composer
    only. **Settled by K19** (2026-11-04, G8): both have Button Link rows,
    and the house binds Up to Light Top and Down to Light Bottom
    ([`status.md`](../status.md)).
15. Which address the stock driver uses, its `IP Address` property or
    network connection 6000's: Phase 6, step 6 shows it (G13).

