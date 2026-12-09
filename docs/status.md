# Status of the Modern Forms fan driver (2026-12-08)

What runs on the house, what is open and what stands decided. Where a contract and this page disagree about the present, this page and the code win. Release history, the long account of the cutover and the keypad, and the per-release house notes: [`archive/status-history.md`](archive/status-history.md) (a snapshot of 2026-11-15); what every release changed is [`CHANGELOG.md`](../CHANGELOG.md).

## What runs on the house

### The release

**1.13 "Maker Hooks", build 290**, installed in place 2026-12-08 (deployment 8397469772, success, "Driver Version 290 on 2 devices", no controller reboot; build 284 the hour before): a relay kept on by Control4 programming keeps its last verdict while that programming cannot be read, so one failed read no longer ends a pause (#269); the LED pause decides on a fresh scan of the room at sunset and when set back from Never (#268), and Breeze gusts stay within 30 keypad messages a second when timers fire late (#266); all three were found by the GPU sims nightsim and ledsim. It keeps 1.12's behaviour (#247): the LED pause leaves out by itself the lights that Control4 programming keeps on (`Pause Leaves Out` shows them); the house's two always-on relays are kept on by Composer programming (#248, `docs/keep-on-design.md`). `deploy/house.yaml` and the environment `house` agree (`python3 tools/deploy.py status`).

### Controller, devices and names

- Controller OS 3.4.3, Composer Pro 3.4.2 on the Windows machine.
- One Modern Forms Gen 3 fan with its light: one device, two items, the fan (parent: every property, action, the Documentation tab) and its light, named after the fan. Status online, Preset Level 3, Default On Brightness 100. A second device, the Breeze fan (`modernforms_breeze_fan.c4z`, speeds Breeze 1 to 3), was added by Add Breeze Fan on 2026-11-08 and is bound to the fan's `Breeze Switch` output.

### Settings

| Where | Row | Value |
| --- | --- | --- |
| Fan item | `Follow Address Changes` | On |
| | `Poll Interval (s)` | 15 |
| | `Light Min On (%)` | 10 (since 1.8, #195; a first setting, the first glow was not measured) |
| | `Keypad Links` | `7 of 13 links bound; LED settings shown` (`; LED animations paused: room dark at night` while paused, 1.11) |
| | `Speed 2 Link Also Lit At` | Speed 1 |
| | `Speed 5 Link Also Lit At` | Speed 6 (every other `Speed N Link Also Lit At`: No other speed) |
| | `Speed LED Colors` | Per speed (since beta.3) |
| | `Speed 1 LED Color` to `Speed 6 LED Color`, `Speed LED Off Color` | Speed 1 `0,0,255`; Speeds 2 to 5 `128,0,255` (the keypad's own `#8000FF`); Speed 6 `255,96,0`; off `0,0,0` |
| | `Breeze LED Animation` | Gusts |
| | `Breeze LED Bottom` | Highest speed (High is the lowest speed button, checklist step 64) |
| | `Breeze LED Step (ms)` | 120 |
| | `Breeze LED Night Brightness (%)` | 50 |
| | `Speed LED Animation` | Speeds 2 to 5 |
| | `Speed LED Rest (s)` | 5 (the owner's choice, and the default since 1.7) |
| | `Pause LED Animations` | Room lights off after sunset (the default, 1.11; `Pause LED Animations Below` 10 until 1.10) |
| | `Pause Ignores Lights` | empty since 1.12 (#247): the two always-on relays are left out by themselves, because Composer programming keeps them on (#248) |
| | `Pause Leaves Out` | both relays, "kept on by Control4 programming" |
| | `Debug Mode` | Off on both devices (`deploy/house.yaml`) |
| | Preset Level (the fan's settings page) | Level 3 |
| Light item | Default On Brightness | 100 |
| | Default Brightness Rate | 3 s (since 2026-11-09, Discussion #160) |
| | Click Rates Ramp Up and Ramp Down | 3 s each, live since a controller reboot between 2026-11-09 and 2026-11-12 (Discussion #199) |
| | Hold Ramp Rates | 5 s each (unchanged) |

All 22 keypad LED rows are shown (21 before #240), since the keypad is bound to Fan Speed 2
to 5 (#178).

### The keypad and its neighbours

- The bedroom keypad dimmer is bound to the driver's links: Low to Fan Speed 2, Medium to 3, Med-High to 4, High to 5, Off to Fan Off, Up to Light Top, Down to Light Bottom. The fan buttons are on Follow Connection in their own colours; no button is bound to Fan Breeze (no steady LED while Breeze blows). Low's Double Tap sets Level 1 and High's Level 6. The old LED scripts and the settle timer are gone; they change only via [`migration-design.md`](migration-design.md).
- Its Status LED curve is shared with the two Control4 switches beside it (night floor 0, Dark Room below 10, Bright Room above 50, "all dark", Discussions #199 and #205); the ambient-light binding of 1.9 was disconnected on 2026-11-14 (#233). A neighbouring keypad dimmer has Min On 10 since 2026-11-12.
- Way back: the project backup and every script's Copy All from before the cutover are on the Windows VM (private data); re-add the stock driver and paste the scripts back, or load the backup.

## Open

Every open piece of work is an issue (`gh issue list --state open`). Checks on the house never run or still being read (none blocks a build; each result goes into its closed issue as a comment):

- **#233 and #240, the pause at night:** not yet seen. The driver counts 6 lights in the fan's room (the two always-on relays are left out since 1.12, #247); with all off after sunset the chase and gusts should stop (`Keypad Links` reads `; LED animations paused: room dark at night`) and return when a light comes on.
- **#195, Light Min On:** the first glow was not measured; 10 is a first setting.
- **#141, the light fades:** probes FP0 to FP7 and H1 to H5 of [`light-fades-design.md`](light-fades-design.md#7-on-the-house) and checklist section K have not run; one at a time with the owner watching.
- **#159, the chase:** check 4 (a Breeze press between chases) not watched. **#137, Breeze LEDs:** checklist steps 66 to 71 open. **#17:** K8's three taps in the Control4 app never run. **#39:** the router form of checklist step 45 (a) and step 46 (a firmware change) not run.

## Release history

One paragraph per release (1.0 "Arrakis" to 1.12 "Gom Jabbar", with issues; 1.13 "Maker Hooks" in [`CHANGELOG.md`](../CHANGELOG.md) and Discussions), the prereleases and the cutover, and the work before the first build: [`archive/status-history.md`](archive/status-history.md#release-history). The release list is [`CHANGELOG.md`](../CHANGELOG.md).

## Decided, not open

From 2026-10-27 (#6; specification [`v1-design.md`](v1-design.md), cutover [`migration-design.md`](migration-design.md)):

- Two packages: the **Modern Forms Fan** driver (`modernforms_fan.c4z`, one device per fan, fan proxy plus `light_v2` proxy, its own Button Links with keypad LEDs) and, since 1.3, the **Modern Forms Breeze Fan** driver (`modernforms_breeze_fan.c4z`), added by the fan's action Add Breeze Fan.
- Minimum OS 3.3.0, checked at run time; Gen 1 to 3 fans with six speeds (the Breeze fan three).
- WAC's API License Agreement: the project stays off it and builds on the public open-source clients and its own read-only measurements ([`design.md`](design.md#method)).
- The migration was one cutover sitting with the stock programming disabled, then the stock device and the LED workaround removed (done 2026-11-04).
- Every X.Y has a codename in `.github/codenames.json`, and every release's notes open with what it means (#192).
- Control4 is the source of truth: automations live in Control4 programming, not in the Modern Forms app.
