# Migration from the stock WAC driver (contract)

> **Retired by [#45](https://github.com/corytron/c4-modernforms-driver/issues/45)
> (2026-11-04).** The house's cutover is done (deploy issue #30, the round in
> Discussion #34). The Migration Report (section 4), the `Migration` and
> `Stock Device` properties and `fan/migration.lua` were removed from the
> driver; another house moves by hand, as
> [the manual's "Moving from the stock WAC driver"](../src/modernforms_fan/www/documentation.html#ch11)
> says. This document stays as the record of how the house was cut over;
> what it says of the report describes the builds before #45.
>
> **Later changes that touch this record** (2026-11-13, #213): the Fan
> Cycle link stops at 6 since 1.1 (#77; section 1.2); the house's items are
> named after the fan, "Aviator 5" and "Aviator 5 Light", since 2026-11-05
> (Phase 8's last paragraph); the keypad's Up and Down are bound to the
> light's Top and Bottom links (section 8, item 14). [`status.md`](status.md)
> says how the house is set up today.

Intro paragraphs (status, the owner's decisions applied, M0 folded in) are in [the archive](archive/migration-design-history.md#original-introduction). Sections: what is replaced (1), the decisions G1 to G16 (2), the phases (3: only Phase 5, the LED workaround off, stays here), going back (6).

**Markers.** [verified: …] names a primary source: `API`, `FUND`, `XML`,
`KPD` and `FAN` are Snap One's DriverWorks references under
`~/c4-tools/reference/` (`docs-driverworks-api`,
`docs-driverworks-fundamentals`, `docs-driverworks-xml`,
`docs-driverworks-proxyprotocol-keypad`, `docs-driverworks-proxyprotocol-fan`,
each `source/includes/`), paraphrased, never quoted. [house: …] is a
measurement on this house (OS 3.4.3, Composer Pro 3.4.2), in
[`composer-remote.md`](composer-remote.md) or the Hue project
([corytron/c4-hue-driver](https://github.com/corytron/c4-hue-driver)); "M0
(K1)" to "M0 (K3)" is M0's report in #11, its checks named as in
[`v1-design.md`](v1-design.md), section 11. [assumed] is not seen yet;
section 8 names what settles it. The probes H1 to H13 are those of
[`edge-cases-control4.md`](edge-cases-control4.md#7-probes-in-order), section
7, and T1 to T9 those of
[`fan-proxy-research.md`](fan-proxy-research.md#8-hardware-tests).

**Words.** The *stock device*: the device running the stock driver, its
protocol device 1201 with two proxies, the fan 1202 ("Fan" in Composer) and
the light 1203 ("Fan Light"). The *new device*: the Modern Forms Fan device
with its fan and light proxies (1204, 1205 and 1206). A *script*: the
programming under one event; a *line*: one item of it. *Old lines* name the
stock device or belong to the LED workaround; *new lines* name the new
device. (The report counts only the first kind of old line as "old" and the
workaround's LED lines among "other", 4.3.) The *LED workaround*: the LED
lines of the keypad's scripts, the stock fan's "Fan Speed Changed" script,
and the Timer agent's 1 s one-shot timer "Fan LED Settle" with its 12-If
Expires script. *WS*: the Windows Composer session
([`composer-remote.md`](composer-remote.md)). *The VM*: the coordinator's
session on this machine. The *milestones* M0 to M5 are the plan's (#6); the
*phases* 0 to 8 are this contract's; the *decisions* are G1 to G16.

## 1. What the migration replaces

The stock device stays in the project until Phase 8: what names it is
disabled in the cutover sitting and deleted in the removal sitting. The
tables below are M0's inventory (#11); the Migration Report's first run
(Phase 2) must find the same scripts.

### 1.1 The stock device and the fan

| What | On the house | Source |
| --- | --- | --- |
| Driver file | `wac_mf_fan_and_light_controller(v4).c4z`, 62,677 bytes; its `driver.xml` says version 5 (2020-08-10) and declares no minimum OS; its `driver.lua` is encrypted (`jit` 1). The report looks the stock device up by this name (4.2), and `Stock Device` offers it | M0 (K1) |
| Its items in Composer | two: **"Fan Light"**, the `light_v2` proxy (binding 5000, declared first), the parent item, which carries every driver property and action and the Documentation tab; and **"Fan"**, the fan proxy (binding 5001, class `FAN`), a child row under it that shows only the proxy's Preset Level ("Level 3") | M0 (K1, K2) |
| The light's settings | Default On Brightness 100; click rates 0.25 s up and 0.75 s down; default rate 0.75 s | M0 (K2) |
| How it reaches the fan | a static IP on its network connection 6000 (TCP), no SDDP, and an `IP Address` property. Its Lua is encrypted, so whether it polls the fan cannot be read; M0 saw the Timer agent's timer run once with no command sent, which suggests it does (G13 decides by a reading) | M0 (K1, K3) |
| Its properties | Debug Level, Debug Mode, IP Address, Client ID, Device Name, Firmware Version, MAC, Fan Type, Fan Motor Type, Owner, Federated Identity, Main MCU Firmware Version: the fields of the fan's own device information, several of them private (G5) | M0 (K3) |
| Its actions | 11, Reboot among them; the migration uses none | M0 (K3) |
| Its links | 12 BUTTON_LINK outputs of the driver's own (no `proxy_fan_speed_connections`), without `proxybindingid`: Top 0, Bottom 1, Light Toggle 2, Fan Off 3, Fan Speed 1 to 6 on 4 to 9, Toggle Preset 10, Cycle Speed 11. Both items list all 12 under Control Outputs; none is bound, and pressing a bound button did nothing (tested 2026-10-27). The 13 counted before M0 was one too many | M0 (K1, K2); [`status.md`](status.md) |
| Automatic updates | whether the Driver Update Agent lists it `[Phase 0]`; only drivers in Control4's online database update that way | F32 of [`edge-cases-control4.md`](edge-cases-control4.md) |
| The fan | generation 3, six speeds, a dimmable light; `POST /mf` on the LAN; mDNS `_easylink._tcp`. Every stock speed has a new link of the same number, and the light becomes the new `light_v2` proxy | M0, VM side |

### 1.2 The links, old and new

Nothing moves from the stock links, which are bound to nothing; the table
says which new link takes over a button's script (ids and names:
[`v1-design.md`](v1-design.md), section 2.4).

| Stock link (id) | New link (id) | A press on the new link | Bound today |
| --- | --- | --- | --- |
| Top (0) | Light Top (200) | on at Default On Brightness; a hold brightens | none |
| Bottom (1) | Light Bottom (201) | off; a hold dims | none |
| Light Toggle (2) | Light Toggle (202) | toggles; a hold dims up or down | none |
| Fan Off (3) | Fan Off (300) | off | none |
| Fan Speed 1 to 6 (4 to 9) | Fan Speed 1 to 6 (301 to 306) | that speed | none |
| Toggle Preset (10) | Fan Toggle (307) | off when on; on at the preset speed (3) when off | none |
| Cycle Speed (11) | Fan Cycle (308) | one speed up, wrapping from 6 to 1 (V11 of v1-design.md; since 1.1, #77, it stops at 6) | none |

### 1.3 Programming that names the stock device

One row per script, as M0 read them (Copy All files with the project's own
ids, kept in the VM's gitignored `build/m0/`, which also give each script's
line count). "Names it as" is how the Migration Report sees the script (4.3);
"Phase" is where it changes. Nothing else names the stock device: no
Scheduler event, and the Advanced Lighting Scenes hold no loads (M0).

| # | Script (device ▸ event) | Today | Names it as | LED workaround | After the migration | Phase |
| --- | --- | --- | --- | --- | --- | --- |
| I1 | Keypad ▸ Low, Single Tap | the stock fan to speed 2; lights Low, darkens the other four | command | its LED lines | Low bound to Fan Speed 2 (302), also lit at speed 1 | 3, 8 |
| I2 | Keypad ▸ Low, Double Tap | the stock fan to speed 1; Low's LED blue | command | its LED lines | a new line: the new fan to speed 1 | 3, 4, 8 |
| I3 | Keypad ▸ Medium | the stock fan to speed 3; lights Medium, darkens the others | command | its LED lines | bound to Fan Speed 3 (303) | 3, 8 |
| I4 | Keypad ▸ Med-High | the stock fan to speed 4; lights Med-High, darkens the others | command | its LED lines | bound to Fan Speed 4 (304) | 3, 8 |
| I5 | Keypad ▸ High, Single Tap | the stock fan to speed 5; lights High, darkens the others | command | its LED lines | bound to Fan Speed 5 (305), also lit at speed 6 | 3, 8 |
| I6 | Keypad ▸ High, Double Tap | the stock fan to speed 6; High's LED #ff6000 | command | its LED lines | a new line: the new fan to speed 6 | 3, 4, 8 |
| I7 | Keypad ▸ Off | the stock fan off, with its LED lines | command | its LED lines | bound to Fan Off (300) | 3, 8 |
| I8 | Keypad ▸ Up | the stock light on | command | no | a new line: the new light on | 4, 8 |
| I9 | Keypad ▸ Down | the stock light off | command | no | a new line: the new light off | 4, 8 |
| I10 | Stock fan ▸ Fan Speed Changed | restarts the Timer agent's 1 s one-shot "Fan LED Settle" | event of the stock device | yes | nothing | 5, 8 |
| I11 | Timer agent ▸ Fan LED Settle, Expires | 12 Ifs on the stock fan's speed, repainting the five LEDs | conditions (H8) | yes | nothing | 5, 8 |
| I12 | Timer agent: the timer "Fan LED Settle" itself | not a script | — | yes | deleted | 8 |

### 1.4 The keypad, button by button

The keypad sits on a dimmer in the fan's room. Its seven buttons are all in
use, so there is no spare, and no Connections link reaches the fan (M0).

| Button | Today | LED today | Button Behavior | New link | `Also Lit At` | Lines after | LED after |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Low | Single Tap: speed 2; Double Tap: speed 1, LED blue | Programmed, on #8000FF | Keypad | Fan Speed 2 (302) | `Speed 2 Link Also Lit At`: `Speed 1` | Double Tap: the new fan to speed 1 | Follow Connection; lit at 2 and at 1 |
| Medium | speed 3 | Programmed, on #8000FF | Keypad | Fan Speed 3 (303) | — | none | lit at 3 |
| Med-High | speed 4 | Programmed, on #8000FF | Keypad | Fan Speed 4 (304) | — | none | lit at 4 |
| High | Single Tap: speed 5; Double Tap: speed 6, LED #ff6000 | Programmed, on #8000FF | Keypad | Fan Speed 5 (305) | `Speed 5 Link Also Lit At`: `Speed 6` | Double Tap: the new fan to speed 6 | Follow Connection; lit at 5 and at 6 |
| Off | fan off | Programmed, on #800000 | Keypad | Fan Off (300) | — | none | lit while the fan is off |
| Up | the fan light on | none | Regular Button | none (G8) | — | the new light on | none |
| Down | the fan light off | none | Regular Button | none (G8) | — | the new light off | none |

A lit button shows the keypad's own on colour: #8000FF on the four speed
buttons, at their second speed too, and #800000 on Off. Blue at speed 1 and
#ff6000 at speed 6 come back with v1-design.md's V27 (#31, from beta.2; G9). Phase 3
moves the buttons in this order: Medium (the one the owner presses first),
Med-High, Off, Low, High.

### 1.5 What the report cannot see

| What | Today | Redone by | Phase |
| --- | --- | --- | --- |
| Advanced Lighting Scenes | they hold no loads (M0): nothing to redo | — | — |
| The stock items' Navigator visibility | where it is set `[Phase 0]` | WS | 6 |
| Navigator favourites and voice assistants' lists or routines naming the fan | `[owner]` | the owner, only if any | 6 |
| The names the family uses | "Fan" and "Fan Light" | WS (G14) | 6 |

## 2. Decisions

**G1. Beside, never instead.** The new device is added beside the stock
device. Nothing converts a device: its proxies are fixed when it is created,
and an update may neither change them nor remove connections, so the stock
device cannot be moved to another driver file [verified: FUND
`14_updating_released_drivers/_2-DRIVERUPDATECONSIDERATIONS.md`]. `<replaces>`
is never declared, in any build: once the new driver loads, Director would
remove the stock driver from the project and from Composer's driver store,
without warning, and the way back with it [verified: XML
`15_common_xml/_33.5-replaces.md`] [owner, #6]. Reusing the stock file's name
to pass as its update is forbidden too: its proxies and connections would
have to match, and it would impersonate WAC's driver
([`light-structure-research.md`](light-structure-research.md#24-replacing-the-stock-driver-any-option)).

**G2. Two sittings; nothing waits on the calendar.** Phases 0 to 2 happen on
any earlier days and change nothing the house uses. The **cutover sitting**
runs Phases 3 to 6 in one go. Phase 7 (observation) has no minimum length.
The **removal sitting** (Phase 8) comes on any later day on which its entry
conditions hold. Basis: [owner, #6, item 13]; disable before delete
([`edge-cases-control4.md`](edge-cases-control4.md#1-five-rules-behind-the-decisions),
rule 4); no test waits longer than about a minute
([`../CLAUDE.md`](../CLAUDE.md), "No long test waits"), so the removal waits
for the report's verdict and the closing check, not for a soak period.

**G3. Two stopping points.** Between sittings the house is left only where
every button is wholly old or wholly new and the LED workaround matches:
after Phase 2 (all old, the new device idle beside the stock one) or after
Phase 6 (all new, the workaround off). A surprise inside Phases 3 to 6 ends
the round with a report (rule 3 of
[`composer-remote.md`](composer-remote.md#rules-for-the-windows-session)); the
VM then resolves it within the sitting, or WS goes back to the state before
Phase 3 (section 6). Basis: a half-moved keypad mixes two drivers and two LED
mechanisms
([`edge-cases-control4.md`](edge-cases-control4.md#23-both-drivers-on-one-fan),
section 2.3).

**G4. The cutover runs on a release build.** The new device may be created
and checked with a `--dev` build through the dev loop (the plan's milestone
M4), but Phase 3 starts only when the device runs a release build, 1.0-beta.N
or 1.0, installed in place. Basis: a dev build is never the production
driver, and a dev package carries the dev key ([`../CLAUDE.md`](../CLAUDE.md),
"Commands"). The build that creates the device already declares the release's
capabilities and icon, since a device keeps the capabilities it was created
with until a controller reboot and its icon for good (D25 and D27 of
[`edge-cases-control4.md`](edge-cases-control4.md#3-driver-life)). So no
install in this contract needs a reboot, and one that makes Composer ask
"Restart Director?" stops the round (rule 10 of
[`composer-remote.md`](composer-remote.md#rules-for-the-windows-session)).

**G5. A backup before every change; the house's names stay off GitHub.** WS
backs up the project at the start of Phase 0, of the cutover sitting and of
the removal sitting, and at the end of Phases 6 and 8, and saves every script
it will change as a Copy All file, with screenshots, in
`C:\c4-mf\migration\<date>\` on the Windows VM; masked screenshots and Copy
All files with the project's own ids may also be kept in the VM's gitignored
`build/m0/`, as M0's are. Those files hold room, device and project names,
the project's device ids, the fan's address and the stock device's private
rows (Owner, Federated Identity, MAC, Client ID, Device Name): they never
reach the repository, an issue or a Discussion. Reports there carry counts,
kinds and the placeholders. Basis: rules 4 and 5 of
[`composer-remote.md`](composer-remote.md#rules-for-the-windows-session) (a
backup before any round that changes the project; texts with the
placeholders); [`scaffold-design.md`](scaffold-design.md#2-placeholders-the-repository-is-public).

**G6. Disable before bind; unbind before enable.** Per button, its old lines
are disabled before its link is bound, and going back unbinds before it
enables, so a press never reaches the fan through both drivers. Disabled
lines stay until Phase 8. Basis:
[`edge-cases-control4.md`](edge-cases-control4.md#23-both-drivers-on-one-fan),
section 2.3 (a press that runs the old script and the new link sends two
commands; speeds flap) and section 1, rule 4.

**G7. Disable Event only for a script that loses every line.** A script all
of whose lines go (a Single Tap script that only sets the stock fan's speed
and paints LEDs; "Fan Speed Changed"; the timer's Expires) is disabled with
Disable Event; any other with Disable Item on exactly its old lines, top-level
items first (disabling an If greys its children). Low's and High's Double Tap
scripts and Up's and Down's are of the second kind: Phase 4 adds a line to
each, and a line added under a disabled event would not run [assumed]. If H8
shows that Disable Event leaves no trace in the code items' `enabled` flags,
Disable Item on every top-level line replaces it, so that the report can see
it. Basis: the Script line menu
([`composer-remote.md`](composer-remote.md#learned-2026-10-27-connections-and-programming-by-synthetic-drag)).

**G8. Single taps become links; double taps and the light's two buttons stay
programming.** Medium, Med-High, Off, Low and High are bound to the new links
that do what their scripts did (1.4), and those scripts go. Low's and High's
double taps are rebuilt on their own Double Tap events, aimed at the new fan
proxy: speed 1 on Low, speed 6 on High. A link acts on the press, so a double
tap first sets the single-tap speed and the Double Tap line then corrects it;
the driver coalesces the two (the latest wins). Low's link is also lit at
speed 1 and High's at speed 6 (`Speed N Link Also Lit At`), so each stays lit
through its double tap. Up and Down, Regular Buttons without an LED, keep
their programming, re-aimed at the new light. **K19 (2026-11-04, #17) now
shows that both have Button Link rows**, so they can bind to the light's Top
and Bottom links instead (v1-design.md §5.4); a link gives them no LED
(section 8, item 14). Which of the two Phase 4 does is the cutover sitting's
call; the default here stays the programming until the owner says bind. Basis: [owner, #6, items 2 and
9]; acting on the press [verified: KPD
`62_keypad_button_link_bindings/_1-KEYPADBUTTONLINKBINDINGS.md`]; V12 and V26
of v1-design.md; H4 (section 8, item 5).

**G9. The LED workaround goes off in one step, after the last button.**
While Phases 3 and 4 move the buttons, the workaround stays on: it keeps
painting the buttons not yet moved, and it paints the fan's settled speed,
which is what the moved buttons' links show [assumed: the 12 Ifs paint each
speed's buttons as the links light them; M0's Copy All shows them]. At worst
a moved button flickers a second after a change, if Programmed LED commands
reach a Follow Connection button at all (H6, K14 of v1-design.md). Phase 5
then disables "Fan Speed Changed" and the timer's Expires script and sets
each moved button's colours again: the double taps turn Low blue and High
#ff6000, and since the "Set LED On" and "Set LED Off" commands choose a
button's colours [house: composer-remote.md, "Learned 2026-10-27"], one of
those may be left as a button's colour. A linked button then shows the
keypad's own colours: #8000FF on the four speed buttons, also at speed 1 on
Low and at speed 6 on High, and #800000 on Off. Blue at speed 1 and #ff6000
at speed 6 come back with v1-design.md's V27 (K6 showed a keypad taking
colours over a link; the owner asked for today's behaviour, #31); Phase 5
then sets `Speed LED Colors` to `Per speed`. Phase 8 deletes the scripts and
the timer. Basis: [owner, #6] (the workaround is removed with the stock
device, in the later sitting); V26 and V27 of v1-design.md;
[`edge-cases-control4.md`](edge-cases-control4.md#23-both-drivers-on-one-fan),
section 2.3.

**G10. The owner's hands: two short moments, no reboot.** One press and a
glance at its LED after the first binding (Medium, in Phase 3: the keypad has
no spare button for an earlier test, M0), and one round of presses at the end
of the cutover sitting (Phase 6), each under a minute; his phone only if the
fan is among his Navigator favourites or in a voice routine (`[owner]`, asked
once). The cutover sitting is scheduled when he can give those two moments.
No controller reboot (G4); everything else is WS's or the VM's. Basis:
[`../CLAUDE.md`](../CLAUDE.md) (ask only when something needs his hands, such
as a keypad test; no manual steps otherwise);
[`edge-cases-control4.md`](edge-cases-control4.md#26-migration-checklist-outline),
section 2.6.

**G11. The Migration Report measures progress.** A driver action that reads
the project and changes nothing (section 4): it finds the stock devices by
their driver file name, uses `Stock Device` only when it cannot tell which is
this fan's, counts the lines that name the stock device and how many of them
are enabled, and keeps its last result across restarts. It runs on a click
only. No API writes, disables or deletes programming: the only code-item
functions read [verified: API `9_helper/_5.5-GETALLCODEITEMS.md` and
`_5.9-GETCODEITEMS.md`, the only ones in API that name code items]. So the
driver cannot do the migration and never tries; Connections and Programming
stay WS's work
([`edge-cases-control4.md`](edge-cases-control4.md#24-decisions), section 2.4).

**G12. When the stock device may go.** "Safe to remove" needs all of: the
stock device is identified (4.2); no enabled line names it, a line being
enabled only if it and every item above it up to its event are enabled; no
keypad is bound to any of its links. The keypad's LED lines, which name only
the keypad, do not block the verdict; Phase 8 removes them by the inventory
(G15). Basis:
[`edge-cases-control4.md`](edge-cases-control4.md#24-decisions), section 2.4;
each item's `enabled`, `device` and `subitems` [verified: API
`9_helper/_5.9-GETCODEITEMS.md`].

**G13. The stock device is disarmed after the cutover, if its encrypted
driver keeps polling.** Two pollers add load to the fan's small network
stack, which is reported to freeze under polling
([`modernforms-api-research.md`](modernforms-api-research.md#8-limits-and-fragility);
P7 of
[`edge-cases-modernforms.md`](edge-cases-modernforms.md#2-power-and-reachability)).
The stock driver's Lua is encrypted, so whether it asks the fan by itself is
seen, not read: the Migration Report shows the speed the stock fan proxy
holds beside this fan's (4.4, row 4), and when the stock one follows a change
made by the new device, the stock driver polls (Phase 2 reads it first).
Without a reading, M0's observation (the timer ran once with no command sent)
counts as polling. At the end of Phase 6 WS clears the stock device's `IP
Address` property (Set) and keeps the value in the local migration folder; a
report after the owner's closing check must then show the stock fan no longer
following. If it still follows, the driver uses the address of its network
connection 6000 instead [assumed: the Lua being encrypted, which of the two
it uses is unknown], and WS clears that one in Connections the same way. The
way back restores what was cleared. Basis:
[`edge-cases-control4.md`](edge-cases-control4.md#23-both-drivers-on-one-fan),
section 2.3 ("disarm"); M0 (K1, K3).

**G14. Names and settings.** In Phase 1 the new device's items are named
after their stock counterparts with " (new)": "Fan (new)" and "Fan Light
(new)". They also take the stock items' settings the family notices, where
theirs read otherwise: the light's Default On Brightness (100) and the fan's
preset (Level 3, the new driver's default 3, V11 of v1-design.md). In Phase 6
the stock items become "Fan (old)" and "Fan Light (old)" first, and the new
items then take "Fan" and "Fan Light", so no two items ever share a name;
File ▸ Refresh Navigators follows. The driver leaves all of these names
alone: since #37 Use Selected Fan names the two items after the fan's
product name only while both still carry the names a new device is created
with or the names the driver itself wrote, and the "(new)" names and the
family's "Fan" and "Fan Light" are neither, so the confirming click ends `;
names kept` and changes nothing; the action Name Items After Fan would force
the product name over them, so no brief clicks it (5.1)
([`fan-name-design.md`](fan-name-design.md#1-decisions), N4 and N8). Basis:
in Connections' lower list and in
Programming both devices offer the same links and commands, and WS picks by
name ([`composer-remote.md`](composer-remote.md), the helper module);
[`edge-cases-control4.md`](edge-cases-control4.md#26-migration-checklist-outline),
section 2.6, step M6, and U7; M0 (K2) for the settings.

**G15. Delete by the list, never by the device.** Phase 8 deletes the
disabled old lines first, script by script, then the timer, then the stock
device. Delete All only on a script whose Copy All shows nothing but old
lines; a script that holds a new line (Low's and High's Double Tap scripts,
Up's and Down's) loses its old lines one Delete at a time. Basis: what
Composer does with programming that names a deleted device is not documented,
and the keypad's LED lines name only the keypad, so a device delete would
leave them behind
([`edge-cases-control4.md`](edge-cases-control4.md#22-what-names-the-stock-device-today-and-who-redoes-it),
section 2.2); the prompts of Delete and Delete All [house:
composer-remote.md, "Learned 2026-10-27"].

**G16. Betas take the GitOps route; `release: none` lasts only until the
first one.** Every 1.0-beta.N, like 1.0 itself, reaches the house through a
desired-state pull request that sets [`deploy/house.yaml`](../deploy/house.yaml)
to it (`release: v1.0-beta.N` and its build), the deploy issue the drift
workflow then opens, `tools/deploy.py start` with its brief, and `deploy.py
done` (section 7). `release: none` holds only until the first beta is
installed; it is not kept until 1.0. Only a `--dev` build, or a
feature-branch build that no release carries, is recorded after the fact
with `deploy.py record --no-manifest --commit SHA`. Basis: decided for #12
(2026-10-27), following
[`cicd-gitops-design.md`](cicd-gitops-design.md#10-from-release-none-to-the-first-install),
section 10, step 2, and
[`prerelease-design.md`](prerelease-design.md#4-the-house), section 4; `start`
verifies every package's sha256 and provenance before a deployment exists,
and the deploy issue stays open while the house is off its desired state
([`cicd-gitops-design.md`](cicd-gitops-design.md#71-drift-logic), section
7.1).

## 3. Phases

| Phase | What | Who | When | Outline step |
| --- | --- | --- | --- | --- |
| 0 | Backup and the record | WS (read-only, a backup) | before the first install | M0 |
| 1 | The new device beside the stock one | WS; the VM records the install | the plan's milestone M4 | M1 |
| 2 | Checks before anything moves | the VM (dev loop), WS | after Phase 1 | M2 (M3 moves to Phase 3: no spare button) |
| 3 | Buttons to links | WS; the owner once | cutover sitting | M4 |
| 4 | Lines re-aimed: double taps, Up and Down | WS | cutover sitting | M4 (Q3) |
| 5 | The LED workaround off | WS | cutover sitting | M4 |
| 6 | Names, disarm, closing check | WS; the owner once | cutover sitting | M5, M6 |
| 7 | Observation | the house; the VM | no minimum length | M7 |
| 8 | Removal | WS | removal sitting | M8 |

"Outline step" is the step of
[`edge-cases-control4.md`](edge-cases-control4.md#26-migration-checklist-outline),
section 2.6. Each phase gives who, what it changes, its check (every step of
it under a minute: a read in Composer or a press) and its way back; section 5
turns the phases into briefs and section 6 collects the ways back.

### Phase 0: Backup and the record

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 1: The new device beside the stock one

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 2: Checks before anything moves

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 3: Buttons to links (cutover sitting)

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 4: Lines re-aimed: double taps, Up and Down (cutover sitting)

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 5: The LED workaround off (cutover sitting)

- **Who:** WS.
- **Changes:**
  1. Disable Event on the stock fan's "Fan Speed Changed" script (I10) and on
     the Timer agent's "Fan LED Settle" Expires script (I11). The timer
     itself stays until Phase 8.
  2. The colours (G9). By default, the keypad's own: each moved button's on
     colour set back to M0's on the keypad (#8000FF on Low, Medium, Med-High
     and High; #800000 on Off), its off colour left as it is. If V27 ships
     and the owner said yes (#14): on the new device `Speed LED Colors` set
     to `Per speed`, with `Speed 1 LED Color` blue, `Speed 2 LED Color` to
     `Speed 5 LED Color` #8000FF and `Speed 6 LED Color` #ff6000.
- **Check:** the Copy All files of both scripts show every line disabled;
  the colours read back as set; the report's rows for I1 to I11 show no line
  on but the four new lines ("old 0/…", "other 0/…"). The LEDs the
  workaround painted last stay until the fan's next change; the closing
  check's presses refresh them.
- **Way back:** Enable Event on both scripts; the colours back to M0's
  record.

### Phase 6: Names, disarm, closing check (cutover sitting)

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 7: Observation

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### Phase 8: Removal (a later sitting)

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

## 4. The Migration Report

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.1 What it is, and what it never does

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.2 Finding the stock device

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.3 Reading the programming, the links and the stock fan's speed

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.4 Rows

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.5 The verdict

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.6 What it persists

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 4.7 Limits

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

## 5. Briefs for the Windows session

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 5.1 What every brief carries

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

### 5.2 Per phase

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

## 6. Going back

Before Phase 8 every step is undone in Composer, newest first, by WS under
the standing approval; the owner is needed only for a press that confirms
it.

| From | Undo, newest first | Check |
| --- | --- | --- |
| Phase 0 | nothing changed (the backup and the local files stay) | — |
| Phase 1 | delete the new device (nothing binds or names it) | System Design as after Phase 0 |
| Phase 2 | the beta stays, or the device goes as from Phase 1 | as Phase 1 |
| Phase 3 | per button, the last first: Disconnect its binding (read both lists); LED Behavior back to Programmed (Disconnect does not restore it); the `Also Lit At` rows back to `No other speed`; Enable Event or Enable Item on its old lines | each Copy All equals M0's file; no binding left; the verdict's count as before Phase 3 |
| Phase 4 | Delete each new line (the double taps, Up and Down); Enable Item on Up's and Down's old lines | Copy All |
| Phase 5 | Enable Event on "Fan Speed Changed" and on the timer's Expires; the colours back to M0's | Copy All; the colours |
| Phase 6 | the cleared addresses restored (`IP Address`, and network connection 6000's if it was cleared), from the local record, with Set; names back, the new items to "… (new)" first; visibility back; Refresh Navigators | names and verdict as before Phase 3; row 4 shows the stock fan following again |
| Phase 7 | as from Phase 6, then 5, 4 and 3 | the verdict's count is Phase 2's |
| Back to the stock driver | the rows above from Phase 6 down to Phase 1; the new device deleted last, once the report's row 7 reads 0 lines, or kept unused | the stock programming runs; the LEDs follow as before |
| After Phase 8 | load the backup taken at the start of Phase 8 [assumed: Composer's Load Project replaces the controller's project, every later change included]; or rebuild: the stock driver's device added again in its room, its address set, each script pasted back from the Copy All files [assumed: Paste takes Copy All's XML]; no link to rebind (M0 found none bound) | the report finds a stock device again (with new ids, if rebuilt); the old scripts run |

This is the way back that the 1.0 prereleases promise
([`prerelease-design.md`](prerelease-design.md#7-a-prerelease-before-the-first-release)).
When going back for good deletes the new device, a desired-state pull
request sets `release: none` and `build: none` again; with an install
recorded, the drift run then reports drift without an issue
([`cicd-gitops-design.md`](cicd-gitops-design.md#9-automation-decisions),
section 9). A device kept unused leaves the desired state as it is.

The driver's own naming (V28 of [`v1-design.md`](v1-design.md)) adds no row
to this table. It renames only on a click, the migration never clicks
`Name Items After Fan`, and in Phase 1's order `Use Selected Fan` finds the
names the session typed and changes nothing, so the driver has renamed
nothing that a way back would have to undo: Phase 6's "the new items to
"… (new)" first" stands as written.

## 7. Recording the installs

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).

## 8. Open items

Moved to the archive: [archive/migration-design-history.md](archive/migration-design-history.md).
