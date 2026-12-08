# v1 contract: history, basis and moved sections

Moved out of [`../v1-design.md`](../v1-design.md) on 2026-12-08 (#262) so the contract stays small. Nothing here changed in the move.

## Original header (before the move)


> **Status (2026-11-13, #213).** The contract 1.0 was built from, kept as
> written, with dated notes where a later release changed it. Still true:
> one driver with a fan proxy (six speeds, Level 1 to Level 6) and a
> `light_v2` proxy, Gen 1 to 3 fans, minimum OS 3.3.0, the transport, the
> state model, the report rules and the driver's own Button Links. Changed
> since: 1.1 the Fan Cycle link stops at 6 (#77, V11) and the driver's own
> icons (#78, V24); 1.2 the driver finds fans by itself, Find Fans gone
> (#102, V30), and Breeze in Control4 (#111, V31); 1.3 fan mode or Breeze
> mode and the Breeze fan (#121, V32); 1.4 the Breeze animation on the keypad
> LEDs ([`breeze-leds-design.md`](../breeze-leds-design.md), #137); 1.5 the
> light fades and `click_rates` True ([`light-fades-design.md`](../light-fades-design.md),
> #141; V14, V19, §4.7); 1.6 the speed chase
> ([`speed-leds-design.md`](../speed-leds-design.md), #159); 1.7 the keypad LED
> rows shown only while a speed link is bound
> ([`keypad-leds-visibility-design.md`](../keypad-leds-visibility-design.md),
> #178); 1.8 `Light Min On (%)` ([`min-on-design.md`](../min-on-design.md),
> #195); 1.9 connection 500 and `Pause LED Animations Below`
> ([`ambient-pause-design.md`](../ambient-pause-design.md), #207), both
> withdrawn in 1.11, which pauses the LED animations while every light in
> the fan's room is off after sunset, with `Pause LED Animations`
> ([`room-dark-pause-design.md`](../room-dark-pause-design.md), #233). So the lists
> of §2.5 (properties), §7.2 (Last Action), §9.1 (modules) and §12 (dev
> commands) are longer today: `driver.xml`, `fan/texts.lua` and
> [`dev-loop.md`](../dev-loop.md) hold the current ones, and
> [`status.md`](../status.md) says what runs on the house.

> **Since 1.10 (#214, 2026-11-13).** The security review's hardening.
> §3.1 and §3.2: every request names `Accept-Encoding: identity` beside
> `Content-Type` (`wire.HEADERS`), since Director's own default asks for
> compressed answers. §3.3 and §9.12: a body over 16 KB
> (`wire.MAX_BODY_BYTES`, was 64 KB) or nested deeper than 8
> (`wire.MAX_DEPTH`) is `json`, refused before it is decoded; the
> transport also aborts an answer over 16 KB or with a `Content-Encoding`
> other than identity before Director has gathered it, and a 3xx is never
> followed (`C4:url` would follow it by itself): it is a failed request.
> §9.1: Composer's actions reach `dispatch.actions` only as `LUA_ACTION`; a
> bare command of the same name runs only a programming command of that
> name, never an action, and every action and command waits for late
> init. `ExecuteCommand` carries no sender, so this is no authentication.
> See [`SECURITY.md`](../../SECURITY.md#security-review-2026-11-13-214).

Status: contract, 2026-10-27 (#12). Written before any driver code, from
the owner's decisions of 2026-10-27
([#6](https://github.com/corytron/c4-modernforms-driver/issues/6): every
recommended default, 1.0 codename "Arrakis"), the five research notes of #2
and the read-only M0 checks of the house fan
([#11](https://github.com/corytron/c4-modernforms-driver/issues/11), VM
side, 2026-10-27). It is the specification the M3 build agents build
against. Where it is silent, the research decides: the fan's interface
[`modernforms-api-research.md`](../modernforms-api-research.md) (MFR), the
fan proxy and links [`fan-proxy-research.md`](../fan-proxy-research.md) (FPR),
the light and the structure
[`light-structure-research.md`](../light-structure-research.md) (LSR), the
lifecycle policy [`edge-cases-modernforms.md`](../edge-cases-modernforms.md)
(ECM) and [`edge-cases-control4.md`](../edge-cases-control4.md) (ECC). Where
they disagree with this file, this file wins. The house's cutover from the
stock WAC driver is [`migration-design.md`](../migration-design.md#3-phases)'s
(V16).
The fan's product name and the naming of the two Composer items after it
(V28, #37, 2026-11-04) are [`fan-name-design.md`](../fan-name-design.md)'s.
Following the pinned fan to a new address by itself (V29, #39, 2026-11-04)
is [`address-follow-design.md`](../address-follow-design.md)'s.
Finding fans by itself, with the Find Fans action removed (V30, #102,
2026-11-07), is [`auto-discovery-design.md`](../auto-discovery-design.md)'s.
Breeze in Control4, with the companion package `modernforms_breeze.c4z`
for the Navigators (V31, #111, 2026-11-07), is
[`breeze-design.md`](../breeze-design.md)'s; fan mode and Breeze mode, never
both, with the Breeze fan `modernforms_breeze_fan.c4z` in place of the
switch (V32, #121, 2026-11-07), is its section 11.

**Status key**, as in [`design.md`](../design.md) ("Method"): **VERIFIED**
names its primary source (an SDK file, the house, M0, or `aiomodernforms` /
Home Assistant code as MFR cites it); **ASSUMED** names the check of
[section 11](#11-hardware-checks-before-the-first-install) that settles it.
SDK files are paraphrased, never quoted; WAC's documents are never copied
(V15). Placeholders only ([`scaffold-design.md`](../scaffold-design.md),
section 2): fan `10.0.2.151` (a second fan `10.0.2.152`), MAC
`00:00:5e:00:53:01`, client id `MF_00005E005301`, "Example Room".

| Key | Where (below `~/c4-tools/reference/`, each `source/includes/`) |
| --- | --- |
| API | `docs-driverworks-api` |
| FUND | `docs-driverworks-fundamentals` |
| XML | `docs-driverworks-xml` |
| FAN | `docs-driverworks-proxyprotocol-fan` |
| LV2 | `docs-driverworks-proxyprotocol-lightv2` (notifications under `35_Light_v2_protocol_notifications.5_Light_v2_protocol_notifications/`, written `35/` below) |
| KP | `docs-driverworks-proxyprotocol-keypad` |
| PP | `docs-driverworks-proxyprotocol` |
| HUE | the owner's Hue project (`~/projects/c4-hue-driver`, read-only): measurements on this house, OS 3.4.2 / 3.4.3 |
| M0 | the read-only checks of 2026-10-27 in #11. The VM's, of the house fan: Gen 3 (ESP32, ESP-IDF 4.0.4), firmware 02.00.0052, six speeds, a dimmable light kit; answers in 0.25 to 0.39 s (one TCP connect of 1.36 s); `HTTP/1.1 200` with only `Content-Type: application/json` and `Content-Length`, keep-alive honoured; the light's level kept while it is off; the fan announces itself over mDNS. The Windows session's (K1–K3), of the stock driver and the keypad: the stock package's proxies, capabilities and links, its two items in Composer, its properties and actions, and the keypad's seven buttons ([section 11](#11-hardware-checks-before-the-first-install), [section 5.4](../v1-design.md#54-the-house-keypad)) |

**Items M1 may still change are marked M1?** at the place they apply and
listed in [section 16](#16-what-m0-and-m1-may-still-change). Both halves of
M0 have arrived and are folded in: the VM's on 2026-10-27, the Windows
session's (the stock driver's `driver.xml`, its Composer presentation, its
properties and the keypad) later the same day.


## Decisions V1 to V32 with basis and marks

| # | Decision | Basis | Mark |
| --- | --- | --- | --- |
| V1 | **One driver** `src/modernforms_fan/` → `modernforms_fan.c4z`, Composer name "Modern Forms Fan", with two proxies: the fan proxy on binding 5001, **declared first and `primary`**, and a `light_v2` proxy on 5002. The first-declared proxy is the parent item in Composer and carries the driver's properties, actions and Documentation tab (K2), so Status, Fan Address and every row of §2.5 sit on the fan; the light is its child, with the light_v2 settings page. Kept after M0 although the stock driver declares its light first and so has "Fan Light" as the parent and "Fan" as a child (§2.2 says why). One Lua instance is the only thing that talks to the fan. | #6 decision 1; LSR §2.2; FUND `8_proxies_and_proxy_types/_1-SINGLEANDMULTIPROXIES.md`, `11_connections/_5-PROXYBINDINGMULTIPLE.md`; XML `15_common_xml/_32-proxy.md`; K1, K2 | VERIFIED-doc: several proxies, one binding each, the binding in every command. VERIFIED-house (K1, K2): one driver with a `light_v2` and a `fan` proxy runs on this house; the fan proxy's XML name is `fan`, its class `FAN`; the first-declared proxy is the parent and carries the driver's rows; a child item shows its own proxy's settings. ASSUMED (K4): that `primary` agrees with the order (the fan has both), and that the light as a child shows its settings page. If K4 fails: [section 2.8](../v1-design.md#28-if-the-two-proxy-probe-fails). **Since #111 (V31):** a second package, `modernforms_breeze.c4z`, whose devices talk only to the fan driver; the fan device keeps its two proxies and stays the only thing that talks to the fan. |
| V2 | **The driver's own Button Links**: light Top/Bottom/Toggle on 200–202, fan Off 300, Speed 1–6 on 301–306, Toggle 307, Cycle 308. Each takes `DO_PUSH`/`DO_CLICK`/`DO_RELEASE` and sends `MATCH_LED_STATE`. `proxy_fan_speed_connections` is **not** declared; K5 records how it behaves for a later version. Ids 203–209 and 309–319 stay free for later links (connections can only ever be added). **Since #111 (V31):** 311 is **Fan Breeze**; 309, 310 and 312–319 stay free. | #6 decision 2; FPR §3, §6, §7; KP `62_keypad_button_link_bindings/_1-KEYPADBUTTONLINKBINDINGS.md`; FUND `14_updating_released_drivers/_2-DRIVERUPDATECONSIDERATIONS.md` | VERIFIED-house: the mechanism on the Hue Light (HUE `docs/keypad-design.md`, "Hardware findings"); the stock driver declares its own 12 links the same way, ids 0–11 without `proxybindingid`, and **no** `proxy_fan_speed_connections`, and Composer lists all 12 under both of its items (K1, K2). ASSUMED (K6): that a press arrives on a fan-proxy driver's link (the stock's links were dead in its own Lua). M1?: `proxybindingid` on the links (K4). |
| V3 | **Minimum OS 3.3.0** in `driver.xml`, and a run-time check of `C4:GetVersionInfo()`: on an older controller the Status says so and the driver runs on. | #6 decision 3; LSR §3; LV2 `3_whats_new/_12-WHATSNEWIN330.md` (the brightness target); KP `3_whats_new/_20-WhatwasNewinOS3.md` (Button Linking); API `35_url/_10-Post.md` (3.0.0); FUND `14_updating_released_drivers/_1-UPDATINGRELEASEDDRIVERS.md` (the tag is documented as an auto-update gate only); API `5_director_command/_2-GetVersionInfo.md` | VERIFIED-doc. VERIFIED-hardware (K9, 2026-11-04, #17): Composer Pro refuses to add a package whose minimum is above the controller's OS (an "Incompatible Driver" dialog, no device created), so the XML tag gates installs; the run-time check stays as the second line (an update over an installed driver was not tried). |
| V4 | **Gen 1–3 fans with six speeds** (`POST /mf`). A Gen 4 fan (HTTP 404 on `/mf`, then `fan_g4` from `/device`) is refused with a Status and never sent a command. | #6 decision 4; MFR §1, §4; ECM H2, H7 | VERIFIED: AIO's generation detection (MFR §1); M0: the house fan is Gen 3 with six speeds. |
| V5 | **Adding a fan**: the owner types `Fan Address`; the driver pins the fan's identity (client id and station MAC) at first contact; a different fan at that address gets nothing until **Use Selected Fan** accepts it; a new address of the pinned fan is followed when the owner types it or picks it, and, **since #39 (2026-11-04), by itself** when the pinned fan's own multicast DNS answer names it and one read-only read there shows the pinned fan (V29); another fan is never taken by itself; no subnet scan, ever. **Find Fans** (an mDNS query) is in v1: K10 passed on the house (V5a). **Since #102 (2026-11-07)** the Find Fans action is gone: the driver asks the same query by itself, at every load and, while no fan is pinned, on a backing-off schedule, keeps `Found Fans` current, and a pick there takes the fan at once; a different fan picked on a pinned device still waits for Use Selected Fan (V30). | #6 decision 5; #39; #102; M0 (mDNS); ECM N1–N10, Q3; ECC D18–D20 | VERIFIED: `clientId` in every answer (M0; MFR §2.4). See V5a and V29. |
| V5a | **mDNS from a driver, verified in part.** Documented: a dynamic network binding (`C4:CreateNetworkConnection`, API `32_serial_network_device/_1-CreateNetworkConnection.md`, from 1.6.0, needing no XML connection), `C4:NetConnect` with the IP type `UDP` or `MULTICAST` (`_23-NetConnect.md`), `C4:NetPortOptions` with `MIRROR_UDP_PORT` (`_25-NetPortOptions.md`), `C4:SendToNetwork` (`_20-SendToNetwork.md`) and `ReceivedFromNetwork` (`_15-ReceivedFromNetwork.md`; its sender parameter only from 4.0.0). Not documented: which group a `MULTICAST` connection joins, which local port it binds, and whether a datagram from another address (the fan's answer) reaches `ReceivedFromNetwork`. A UDP server (`33_server_sockets/_2-CreateServer.md`) receives from any sender, but its send to an address is documented only from 4.0.0 (`_6-ServerSend.md`); `C4:SendBroadcast` (`_18-SendBroadcast.md`) broadcasts, which is not mDNS. Hence K10. Adding Find Fans later costs only Lua, a property and an action: no connection, no capability, no reboot. Since #39 the same query also runs without a click, in the follower's windows, for the pinned fan's MAC only (V29); until #102 those windows never wrote `Found Fans`. **Since #102** no click asks the query any more: the driver asks it by itself at every load and, while no fan is pinned (or `Fan Address` is not a usable address), on its scheduler's ladder (V30); the list is fed by every window, the scheduler's and the follower's alike, and the follower never acts on the list or the pick ([`auto-discovery-design.md`](../auto-discovery-design.md#1-decisions), AD6, AD10). | M0; API as named; #39; #102 | VERIFIED: the calls exist. VERIFIED-hardware (K10, 2026-10-27, #17): on OS 3.4.3 a `MULTICAST` and a `UDP` (`MIRROR_UDP_PORT` off) dynamic binding to 224.0.0.251:5353 each sent the query and received the fan's answers, the first 0.17 s later (§11.1); the Gen 3 answer's TXT record carries the MAC. ASSUMED until seen on the house: the follower's use of it ([`address-follow-design.md`](../address-follow-design.md#5-assumed-until-seen-on-the-house), K20 to K22). |
| V6 | **Transport**: `C4:url():Post()` to `http://<address>/mf`, one request in flight per device, commands before reads, 250 ms between the end of one request and the start of the next. Every body is built from an allow-list; a received shadow is never sent back. | #6 decision 6; MFR §2.3, §10, §11; API `35_url/*`; [section 3](../v1-design.md#3-transport) | VERIFIED-doc for the API; M0 for the answers; the gap ASSUMED (K13). |
| V7 | **Polling**: every `Poll Interval (s)` while idle (10 to 120, default 15), every 2 s for 20 s after any change, backing off 10, 20, 40, then 60 s on failures; offline after 3 failures in a row. | #6 decision 6; ECM P1, Q4; MFR §8 (Home Assistant moved from 5 s to 15 s because fans froze) | VERIFIED: HA's 15 s (MFR §5). The rest is policy. |
| V8 | **State model**: per field a confirmed value, an in-flight value and a wanted ("dirty") value; the shown state is wanted over in flight over confirmed. Sequence numbers and an epoch on every request; the command's own answer is the authority; a read that contradicts a just-commanded value is believed only when the next read agrees (2.5 s settle); bursts coalesce, latest wins; Control4's commands are always sent, even when they equal the confirmed state. | #6 decision 6; MFR §6; ECC R2, R3, R5; ECM S7, S8, S11 | Policy; the fan-side causes of disagreement ASSUMED (K16). |
| V9 | **Report rules R1–R9** of ECC §5.1, unchanged: one notification per real change, never older after newer, confirmed values only, no `ON`/`OFF` notifications to the fan proxy. | #6 decision 6; [ECC §5.1](../edge-cases-control4.md#51-the-report-contract); FAN `42_fan_protocol_notifications/_1-CURRENTSPEED.md`, `_4-ON.md`; LV2 `35/_10.2-LIGHTBRIGHTNESSCHANGED.md` | VERIFIED-doc for the messages; VERIFIED-hardware (K8, 2026-10-27, #17): `ON` with the fan at speed 2 moved `CURRENT_SPEED` to 3, the preset, so it is never sent (§11.1). |
| V10 | **Keypad LEDs show the pressed target at once** (`MATCH_LED_STATE` fires no programming) and are corrected when the fan answers otherwise or the request fails. | #6 decision 7; ECC C13, R4 | VERIFIED-house: `MATCH_LED_STATE` on driver links (HUE `docs/keypad-design.md`, "Keypad LEDs"; `docs/design.md`, "Keypad and scene dimmer: verified on hardware"). |
| V11 | **ON and Toggle turn the fan on at the preset speed**: 3, changed with Designate Preset and persisted. ON on a running fan changes nothing. The proxy's `CYCLE_SPEED_UP`/`DOWN` step from the shown speed and stop at 6 and at 1, never off; the **Fan Cycle** link steps up and stops at 6 too (the owner's answer, 2026-11-05, #14 item 2, #77; it wrapped 6 → 1 until 1.0). | #6 decision 8; FAN `41_fan_proxy_commands/_1-ON.md`, `_3-TOGGLE.md`, `_4-DESIGNATEPRESET.md`, `_6-CYCLESPEEDUP.md`, `_7-CYCLESPEEDDOWN.md`; FAN `43_fan_capabilities/_4-presetspeed.md`; ECC Q4 | VERIFIED-doc: wrapping and stopping are the driver's choice. The link's stop at 6 is the owner's choice (#77); Lua only. |
| V12 | **Double taps stay keypad programming** on the button's own events; a fan link acts on every push. No per-button tap, double-tap or colour machine in v1. A button whose double tap sets another speed still lights at that speed: V26. | #6 decision 9; KP `62_keypad_button_link_bindings/_1-KEYPADBUTTONLINKBINDINGS.md` (multi-press over links is newer; older drivers ignore it); ECC C10 | ASSUMED (K6): what a double tap sends over a link. |
| V13 | **Fan offline** (power cut at the wall, Wi-Fi gone, a stuck module): keep the last state marked not current, the `Online` variable 0, **Fan Offline** once; when it answers again, report what the fan says, **Fan Online** once, and re-send nothing. A command while offline is tried once and dropped. | #6 decision 10; ECM P1–P3, P8, Q1, Q2; ECC R7, R8, U3; LV2 `35/_15-ONLINECHANGED.md` | VERIFIED-doc for the light's `ONLINE_CHANGED`; the fan proxy has no online notion (FPR §1.4). |
| V14 | **The light turns on at Default On Brightness** (top tap, Toggle from off, `ON`, a Navigator's on). No fades: every target is one level sent at once; a hold steps the level at most every 500 ms. "On at a new level" is the level first, then `lightOn`, never one body. **Superseded by [`light-fades-design.md`](../light-fades-design.md) (#141, 2026-11-09): the light now fades by stepping its level (LF-D1 to LF-D8, LF-D19); "on at a new level" and the turn-on at Default On Brightness stand.** | #6 decision 11; LSR §1.2–§1.6, Q1; MFR §2.3, §9; ECM S3, S4; M0 (the level is kept while off) | VERIFIED: AIO's level-then-on order (MFR §2.3); M0. ASSUMED (K12): a level sent while off does not switch the light on. |
| V15 | **WAC's API License Agreement is not entered.** Every field the driver reads or writes is verified by `aiomodernforms` / Home Assistant code (as MFR cites it) or by M0; WAC's documents are at most corroboration and nothing of them is copied. | #6 decision 12; MFR "Licensing and provenance" | — |
| V16 | **Migration**: a house moves from the stock driver by hand, the new device beside the stock one until the stock device is deleted (the manual's "Moving from the stock WAC driver", §14); `<replaces>` is never declared. **The Migration Report was removed in #45 (2026-11-04)**, with the **Migration** and **Stock Device** properties and the module `fan/migration.lua`: the first builds carried them for the house's one cutover, which is done, and a shipped driver gathers no one-off facts about one house (the owner's rule, #45). [`migration-design.md`](../migration-design.md) remains the record of the house's cutover. The report's stored verdict is deleted at late init (§8). | #6 decision 13; #45; ECC §2.1, D24; XML `15_common_xml/_33.5-replaces.md` | VERIFIED-doc: `<replaces>` deletes the named driver's devices without warning. |
| V17 | **1.0 codename "Arrakis"** (in `.github/codenames.json`); every 1.0 build and beta keeps it. | #6 decision 14 | — |
| V18 | **Direction**: `can_reverse` True and `SET_DIRECTION`/`TOGGLE_DIRECTION` written as `fanDirection`, **if** K11 shows the house fan stays on Wi-Fi after a direction write; otherwise `can_reverse` False and the direction is shown only. Settled before the first install (a static capability). | MFR §8 (a field report of a model dropping off Wi-Fi on every direction write), §9; ECM S5; FAN `43_fan_capabilities/_1-canreverse.md`; K1, K3 (the stock driver declares `can_reverse` True and offers Winter Mode and Summer Mode actions) | M1?: K11, still before the first install: the stock's actions show WAC writes the direction, not that nobody's fan dropped off Wi-Fi doing it. |
| V19 | **Light capabilities**: as the Hue Light, minus colour, with `click_rates` False (taps are immediate, as V14 needs) and `reduced_als_support` True (the light may join Advanced Lighting Scenes; a static choice that is free to keep and costs a reboot to add later). The stock driver differs: `click_rates` True (250 to 1000 ms; the house's light shows 0.25 s up, 0.75 s down) and `has_leds` False (K1, K2); so the light's settings page loses its click rates and gains LED colours. Default On Brightness keeps the house's 100 (K2). **Superseded by [`light-fades-design.md`](../light-fades-design.md) (#141): `click_rates` is True from release 1.5 (LF-D3), with `click_rate_min` 0 and `click_rate_max` 86 400 000; the capability costs one controller reboot; `reduced_als_support` stands.** | LSR §1.2; LV2 `5_light_v2_capabilities/_11-CLICKRATES.md`, `22-REDUCEDALSSUPPORT.md`; LV2 `45_Light_V2_advanced_lighting_scene/_1.3-REDUCEDALSSUPPORT.md`; K1, K2 | VERIFIED-house: the Hue Light's set; the stock's `reduced_als_support` True (K1). |
| V20 | **Private fields** (`owner`, `federatedIdentity`, `deviceName`, `SSID`, `BSSID`, `timezone`, the `schedule` blob) are dropped on receipt: never stored, shown or logged. The client id and MAC are stored, shown in Composer rows only, and appear in log lines only as their last four hex digits. Unlike the stock driver, whose rows show Owner (an e-mail), Federated Identity and Device Name (K3). | ECM rule 8, V6; MFR §2.4; M0 (the private list); K3 | — |
| V21 | **Persistence**: the identity, the fan's model and firmware, the last online flag and the preset speed with `C4:PersistSetValue`; the fan's state is not persisted. The `Fan ID` row doubles as the identity's copy in the project file. | FUND `24_persisting_driver_data/_1-PERSISTINGDRIVERDATA.md`; API `26.5_persistence/_3-PersistGetValue.md`, `_4-PersistSetValue.md`; ECC D9, D10; HUE `docs/design.md` "Storage" | VERIFIED-house: values survive an update and a reboot. ASSUMED (parked to the first restore): a driver-written read-only row is in a project backup. |
| V22 | **The fan's own automations are shown, not fought**: `Fan Automations` lists a schedule, away mode, adaptive learning and running sleep timers; `Last Change By` names who changed the fan when it was not Control4 (Gen 3 `userData`); **Turn Off Away Mode** and **Turn Off Adaptive Learning** are offered as clicks. Schedules and timers are not cleared in v1. | ECM A1–A7, §9; MFR §2.3 (the allow-list), §11 row 11; `CLAUDE.md` (Control4 is the source of truth) | VERIFIED: the fields (AIO, MFR §2.2; M0 shows all of them on the house fan). ASSUMED (K16): what `userData` says for the remote. |
| V23 | **Reboot Fan** action (`{"reboot":true}`), a click only, never automatic; up to 2 minutes of silence afterwards counts as rebooting, not offline. Not a programming command (every command is forever once released). | MFR §2.3, §11 row 10; ECM P4, P6; ECC §5.2 | VERIFIED: AIO `reboot()` (MFR §2.3); the fan's behaviour after it ASSUMED (K18). |
| V24 | **No custom icons in v1**: the two proxies show Control4's own fan and light icons, which a device keeps for good from its creation. An owner who wants custom icons says so before the first install. **Since #78 (the owner's answer, 2026-11-05):** the driver's own icons, a fan and a fan light drawn by `tools/make_icons.py` at 16 and 32 px, on the device (`<small>`, `<large>`) and on each proxy (`small_image`, `large_image`, `image_source="c4z"`); a device created by build 73 or earlier, the house's among them, is expected to keep Control4's. The Breeze switch (V31, #111) has its own icons from its first build. | HUE `docs/design.md` "Composer Pro 3.4.2 UI" (builds 125 and 135); ECC D25 | VERIFIED-house: the icon rule. |
| V25 | **Programming surface**: events 1 Fan Offline and 2 Fan Online (3 reserved for a later "Changed Outside Control4"); one variable, `Online`; one conditional, `BOOL_ONLINE`; no programming commands of the driver's own. **Since #111 (V31):** events 4 Breeze Started and 5 Breeze Stopped, a second variable `Breeze`, a second conditional `BOOL_BREEZE` and four programming commands for Breeze, the driver's first (§2.7, §2.9). | ECC §5.2, F2, F24; API `36_variable/_1-AddVariable.md`, `7_event/_4-FireEventByID.md`; FUND `10_conditionals/_4-USINGTHETESTCONDITIONFUNCTION.md`, `_8-XMLINABOOLEANTYPECONDITIONAL.md` | VERIFIED-doc. |
| V26 | **A speed link can light at one more speed.** Each of the six speed links has a setting, `Speed N Link Also Lit At` ("No other speed" by default, or one of the six speeds): the link's LED is then lit while the fan runs at its own speed *or* at that one. This closes the gap [`migration-design.md`](../migration-design.md#8-open-items) item 11 found: today the house's Low button (single tap speed 2) is lit at speed 1, its double tap, and the High button (single tap 5) at speed 6 (K1–K3, §5.4); with one Follow Connection link per button and V12 they would be dark there. On the house: `Speed 2 Link Also Lit At` = `Speed 1`, `Speed 5 Link Also Lit At` = `Speed 6`. It is an LED rule, not a tap machine: the double tap stays the keypad's programming. In the keypad's own on colour, one colour per button (V27 for more). | #6 decisions 2, 7, 9; the coordinator's question of 2026-10-27 | VERIFIED: which state a link's `MATCH_LED_STATE` carries is the driver's to choose (KP `62_keypad_button_link_bindings/_1-KEYPADBUTTONLINKBINDINGS.md`: the notification says only whether the on or the off colour is active); the message works on this house's keypads (HUE `docs/design.md`, "Keypad and scene dimmer: verified on hardware": a switch's LEDs follow a scene device). |
| V27 | **A colour per speed only if the keypad takes colours over the link and the owner wants them.** The link protocol has the driver's `BUTTON_COLORS` notification (on and off colour, 6-digit hex) and the keypad's `REQUEST_BUTTON_COLORS` asking for it (KP `62/_1`, VERIFIED-doc), and `common/device.lua` already sends it on the light links. Not documented, and never seen on the house: that a keypad applies colours received this way, and again each time they change while the button is bound. If K6 shows both, and the owner says yes (FPR §7 item 8: per-link colours "only if T6 shows the keypad adopts them and the owner wants them"), the build carries `Speed LED Colors` and a colour per speed (§2.5): a speed link lit at speed s is first sent the on colour of s, reproducing today's blue at 1 and `#ff6000` at 6, which programming paints over the buttons' own `#8000FF` (§5.4). Otherwise v1 sends no colours on the fan links and each linked fan button shows the colours set on the keypad itself: an **open item for the owner** ([section 17](#17-open-items-for-the-owner)). Adding the rows later costs no capability, connection or reboot. | #6 decision 9; FPR §5, §7 item 8; KP `62/_1`; `src/common/device.lua` (`send_button_colors`, after Snap One's `c4hook_light_v2.lua`) | VERIFIED-hardware (K6, 2026-11-04, #17): the house keypad applies `BUTTON_COLORS` over a link. **Shipped (2026-11-04, #31):** the owner asked for the keypad to match how it is today, which includes blue at speed 1 and `#ff6000` at 6; the default stays `Keypad's own`. |
| V28 | **The fan's product name, and naming the two items after it** (#37, 2026-11-04; the contract is [`fan-name-design.md`](../fan-name-design.md#1-decisions), N1 to N9). The name is looked up by the exact `fanType` in a table shipped with the driver (`fan/names.lua`: no prefix, family or fuzzy match, no guess; an unknown model has no name) and shown in `Fan Model` (§7.3). The driver renames its fan item and its light item (`<Name>` and `<Name> Light`, ASCII, at most 19 characters for `<Name>`) on two clicks only: **Use Selected Fan**, when it leaves a fan pinned (L2, L3, L4), *guarded*: only while both items still carry a shipped default name or the name the driver last wrote and Director confirmed (`mf_names`, §8), else both stay and the line ends `; names kept`; and the new action **Name Items After Fan** (§2.6), *forced*: both items whatever they are called, from the stored pin and model so also while the fan is silent, refused without a pin or a known name, idempotent. Nothing else renames: not start-up, late init, an update, a restore, a poll, a new address typed in `Fan Address` (the first contact included), a firmware or light-kit change, and never after the app's `deviceName` (V20). Two fans of one model get the same name: no suffix, number or room. The job runs from a timer, not inside the click, and reads the names back before it records them. On the house the items keep "Fan" and "Fan Light" (N8). Row D15 of [`edge-cases-control4.md`](../edge-cases-control4.md) is changed to match (N9). | #37, the owner's request of 2026-11-04; [`fan-name-design.md`](../fan-name-design.md), [`edge-cases-rename.md`](../edge-cases-rename.md), [`fan-names-research.md`](../fan-names-research.md); API `22_miscellaneous/_32-RenameDevice.md`, `22_miscellaneous/_25.2-SafeUsageTable.md` (unsafe before late init), `32_serial_network_device/_6-GetDeviceDisplayName.md` | VERIFIED-doc: the calls and their limits (ECR RF1 to RF3). VERIFIED-house: the Hue drivers renamed a proxy with `C4:RenameDevice` on this house (ECR RF6). ASSUMED until the first click on the house ([`fan-name-design.md`](../fan-name-design.md#5-assumed-until-the-first-click-on-the-house)): the call on the fan proxy of a two-proxy device, an open Composer repainting its tree, Navigators following without File » Refresh Navigators. |
| V29 | **Following the pinned fan to a new address by itself** (#39, 2026-11-04; the contract is [`address-follow-design.md`](../address-follow-design.md#1-decisions), F1 to F9). The device is pinned to a fan, not an address. When the model's phase is offline (three failed polls, about 45 s), foreign, gen4 or notfan, while `Follow Address Changes` is On (§2.5), `Fan Address` is not empty, the pin has a MAC and the typed address is not pending, the follower (`fan/follow.lua`, §9.14) asks the network for the pinned MAC with the Find Fans query (V5a) in windows: the first 2 s after arming plus a per-device slot of up to about 25 s, then 30 s, 1, 2, 5, 10 min, then every 15 min, each ±20 %. A heard entry with the pinned MAC in its TXT record, SRV port 80 and a private (RFC 1918) or link-local address other than the current one (at most 3 a window) is read once, read-only (`queryStaticShadowData`); only an answer with the pin's client id and MAC moves the device: the model adopts the address as Use Selected Fan's "moved" path does (new epoch, `mf_identity`, phase waiting), then the driver rewrites `Fan Address` and writes L30 (§7.2). Programming sees one Fan Offline / Fan Online pair; no new event, variable or command. A typed `Fan Address` wins until the pinned fan has answered there (typing the pin's own address back resumes); an empty one stops everything; a fourth follow within an hour is refused (L31, once). Never a subnet scan, another fan, a public address, a match by name, model or address, or an announcement acted on without the read. The read checks identity, it does not authenticate (SECURITY.md). | #39, the owner's request of 2026-11-04; [`edge-cases-address.md`](../edge-cases-address.md) (ECA); ECM N1, N3, Q3; ECC D19; K10 | VERIFIED-hardware (K10): the query and the TXT MAC on the house's Gen 3 fan. VERIFIED-code: the specs of `follow.lua`, `discovery.candidates`, `model:follow` and `fan_driver_spec` (address-follow-design 4). ASSUMED until seen on the house ([`address-follow-design.md`](../address-follow-design.md#5-assumed-until-seen-on-the-house), K20 to K22): Gen 1/2 answer a query as Gen 3 does (their announcement layout is a fixture, ECA E4), the fan re-announces after a lease change, about 100 windows a day are harmless, a driver-written `Fan Address` survives a restart. One network segment only: multicast DNS does not cross routers. |
| V30 | **Finding fans by itself; the Find Fans action removed** (#102, 2026-11-07; the contract is [`auto-discovery-design.md`](../auto-discovery-design.md#1-decisions), AD1 to AD10). The driver keeps `Found Fans` current with V5a's query (`_easylink._tcp.local` on binding 6001) and no click: one window at every load (late init + 3 s + the device's slot of 3.5 s per device id mod 8 + 0 to 0.5 s) and, while no fan is pinned (or `Fan Address` is not a usable address), again 30 s, 1, 2, 5 and 10 min after the previous window closed, then every 15 min, each ±20 %, never sooner than 30 s after any window of the device closed (`fan/search.lua`, §9.10). A pinned device searches only at load; while the follower is armed its windows feed the list and no second schedule runs; a pinned device with an empty `Fan Address` opens no window at all, not even at load. One list (`fan/found.lua`), fed by every window whoever opened it, keyed by MAC, keeps each fan at the address of its latest answer until three windows in a row that sent their query missed it; its first item and value is a summary (`This device's fan answered; no other fan found` and the others of the contract's section 3.1), then the pinned fan first and the others by instance (§7.3). A search writes the list and the log, never Last Action, and never pins, reads, renames or adopts a listed fan, fills `Fan Address`, scans a subnet or asks the internet. A pick takes the fan at once through Use Selected Fan's path (the same results, `Fan Address` write and guarded rename, V28); a different fan picked on a pinned device reads nothing and waits for Use Selected Fan (L32). The Find Fans action and its command go, with no alias in a release build and no "Search again" row (a dev build has the signed `Dev Search`); S2 and L21 change, L8 to L10 go, L32 is new (§7.1, §7.2). No variable, event, programming command, connection or capability is added, nothing new is persisted, and the update needs no reboot. | #102, the owner's request of 2026-11-07 (as the Hue driver's bridge detection does); [`auto-discovery-design.md`](../auto-discovery-design.md), [`edge-cases-discovery.md`](../edge-cases-discovery.md) (EDC), [`auto-discovery-research.md`](../auto-discovery-research.md) (ADR); K10 | VERIFIED-hardware (K10): the query and its answers on the house's Gen 3 fan. VERIFIED-code: the specs of `search.lua`, `found.lua`, `discovery.lua`, `texts.lua` and `fan_driver_spec` (auto-discovery-design 8). ASSUMED until seen on the house (auto-discovery-design 9, H1 to H3): five actions after the install in place; `Found Fans` filled 40 s after it with Last Action untouched; a pick of the house fan gives L4. Parked: the seek cadence over hours, an open Composer drop-down while the list changes, an OS 4.x controller, a second device of this driver on the house. |
| V31 | **Breeze in Control4, and a companion switch for the Navigators** (#111, 2026-11-07; the contract is [`breeze-design.md`](../breeze-design.md#1-decisions), BZ1 to BZ12). "Breeze blows" means the fan reports `wind` true **and** `fanOn` true; that one value drives the read-only variable `Breeze` (order 2, after `Online`, seeded from the new persisted `mf_breeze`, §8), the events Breeze Started (4) and Breeze Stopped (5), the conditional `BOOL_BREEZE` "Breeze is on" (id 1), the LED of the new link 311 Fan Breeze (§5.1) and the companion's tile; `Status` keeps the raw flag (S5: ` Breeze 2`, ` Breeze set`). The driver's first programming commands: Breeze On, Breeze Off, Toggle Breeze and Set Breeze Strength (`STRENGTH` 1, 2, 3; §2.9). The model gains a fourth command group, `breeze` (`wind`, `wind_speed`; §4.1), with exactly four bodies (§3.1); Breeze On with the fan off is the fan on at the preset, then `{"wind":true}` (two requests, the fan first); a speed, Off, Toggle or Cycle sends only its own fields, never a hidden `{"wind":false}`, and what the answer shows about `wind` is reported; the gust guard (§4.5): while the confirmed `wind` is true, a read whose only change is `fanSpeed` is not told, not "outside" and opens no fast window; an answer is "command" for every group it changed. The fan tile cannot show Breeze, so the Navigators get a **companion package** `modernforms_breeze.c4z`: one on/off `light_v2` proxy, added only by the new action **Add Breeze Switch** (sort order 7, §2.6) into the fan item's room, named once after the fan item plus " Breeze", bound on the new provider control binding 400 (class `MODERNFORMS_BREEZE`, §2.4), lit while Breeze blows, one tap toggles (§9.15). A fan without Breeze (no `wind` key) is sent nothing about Breeze: the commands and a 311 press are refused (L33), the switch too (L38); the commands stay listed. Last Action gains L33 to L40 (§7.2), `Keypad Links` counts 13 (§7.3). No capability changes and nothing is re-created: the fan device is updated in place with no reboot. The fan's own behaviour in Breeze was not measured (BZ5, the owner's call of 2026-11-07): the design works whatever the fan does, because the driver reports what the fan answers. **Changed by #121 (V32):** the fan runs in fan mode or in Breeze mode, never both; the main fan device shows fan mode only; a speed, ON, Toggle or Cycle now adds `wind = false` while it is shown and Off clears it (BZ7 superseded); Breeze On from a stopped fan sends the breeze body first and starts the fan at its confirmed speed (BZ6 superseded); Breeze Off and Toggle Breeze stop the motor in Breeze mode; the companion is the Breeze fan, a fan proxy in a new package, and the action is Add Breeze Fan. | #111, the owner's request of 2026-11-07 (the Navigators first); [`breeze-design.md`](../breeze-design.md), [`edge-cases-breeze.md`](../edge-cases-breeze.md) (ECB, BC1 to BC36), [`breeze-research.md`](../breeze-research.md) (BRR); FAN every page (no mode, preset mode or extras, ECB BE1); FUND `14_updating_released_drivers/_2-DRIVERUPDATECONSIDERATIONS.md` (no proxy added to an installed device, ECB BE4); API `9_helper/_0.1-AddDevice.md`, `9_helper/_1-bind.md`, `32_serial_network_device/_19-SendToDevice.md`; XML `35_commands_xml/` | VERIFIED-doc: the fan proxy has no place for a mode; commands, events, variables and conditionals may be added in an update (ECB BE9). VERIFIED-house: a `light_v2` device added by another driver with `C4:AddDevice`, bound with `C4:Bind` and shown on the owner's phone after Refresh Navigators (the Hue bridge, ECB BE6); commands added in an update with no reboot (ECB BE11). VERIFIED-code: the fields `wind` (boolean) and `windSpeed` (1 to 3) and the four bodies (AIO, BRR §1, §4). ASSUMED (BZ5; the house checks BR1 to BR6 were skipped): `fanSpeed` during gusts, whether `{"wind":true}` alone starts a fan, whether Off keeps `wind`, whether a speed command keeps Breeze, a strength alone, the direction during Breeze. ASSUMED until seen on the house ([`breeze-design.md`](../breeze-design.md#9-on-the-house-after-the-release-install-windows-session) section 9; ECB BN1 to BN5): the programming lines after the update, the switch and its binding, the switch on the phone and a touch screen. |
| V32 | **Fan mode and Breeze mode, never both; the Breeze fan** (#121, 2026-11-07; the contract is [`breeze-design.md`](../breeze-design.md#11-13-ornithopter-fan-mode-breeze-mode-and-the-breeze-fan-121) section 11, BF-D1 to BF-D15; the cases are [`edge-cases-breeze-fan.md`](../edge-cases-breeze-fan.md), BF1 to BF106). One motor, three states: stopped (`fanOn` false), fan mode (`fanOn` true, `wind` not true) and Breeze mode (`fanOn` and `wind` true: "Breeze blows", BZ1). **The main fan device shows fan mode only** (`fan/mode.lua`, new, §9.1): `CURRENT_SPEED` is the speed in fan mode and 0 when stopped or in Breeze mode, so the fan proxy's own events (turned off, speed changed) and variables (Is On, Current Selected Speed) follow fan mode and fire when Breeze starts or ends; links 301 to 308 light from fan mode only, 300 only while the motor is stopped, 311 in Breeze mode (§5.1); `DIRECTION` is held while Breeze blows and told after (BF-D14); S5 reads `Breeze 2` without a speed in Breeze mode (§7.1). **A fan-mode command ends Breeze** (supersedes BZ7): ON, TOGGLE to on, SET_SPEED 1 to 6, the two CYCLEs and links 301 to 308 decide "on" from fan mode (in Breeze mode ON and TOGGLE start fan mode at the preset, Cycle up gives 1, Cycle down nothing) and add `wind = false` while the shown `wind` is true; **the main Off stops the motor** (OFF, SET_SPEED 0, TOGGLE to off, link 300) and adds `wind = false` while it is shown. **The Breeze side's off** (Breeze Off, Toggle Breeze and link 311 to off, the Breeze fan's OFF, SET_SPEED 0 and TOGGLE to off) stops the motor and clears `wind` in Breeze mode, only clears a stored `wind` on a stopped fan, and does nothing in fan mode (supersedes the 1.2 meaning of Breeze Off). **Breeze on** (Breeze On, link 311 and Toggle Breeze to on, the Breeze fan's ON and SET_SPEED N) wants `wind = true` (with `wind_speed = N` for a Breeze speed), from stopped also `fan_on = true` at the confirmed speed, the preset when unknown (supersedes BZ6); Set Breeze Strength still sends the strength alone. **Request order** (BF-D6, BF-D13; §4.3): with `fan_on = false` the fan request goes first, otherwise the breeze request, so the motor never starts in the wrong mode; the second only after the first is answered with success; a new want re-plans the pair from its target; a read between the two is held as Control4's own change. **The companion is a new package**, `modernforms_breeze_fan.c4z` ("Modern Forms Breeze Fan"), because an installed device cannot change its proxy type: one fan proxy on 5001, `discrete_levels` 3, `speed_names` `Breeze 1,Breeze 2,Breeze 3`, `can_set_preset` and `can_reverse` False, no `proxy_fan_speed_connections`, no light, on the same consumer binding 1 of class `MODERNFORMS_BREEZE` (connection 400 keeps its name and class, §2.4). Its tile shows the confirmed strength in Breeze mode and 0 otherwise, only from state messages, and keeps its last value while the fan device is unavailable (a fan proxy has no offline). `MF_BREEZE_STATE` gains `STRENGTH`, `MF_BREEZE_SET` an optional `STRENGTH`, and `MF_BREEZE_CYCLE {STEP}` is new (§9.15). The action is renamed **Add Breeze Fan** (sort order 7, §2.6), refused while any companion is bound, with L41 for a 1.2 switch; L36 to L40 say "Breeze fan" (§7.2). `src/modernforms_breeze/` leaves the tree; its package stays on the v1.2 release. Programming items keep their names and ids, no connection or fan-device capability changes, and the update needs no reboot. | #121, the owner's request and his observation on the house fan of 2026-11-07 (one mode at a time); breeze-design section 11; edge-cases-breeze-fan; FUND `14_updating_released_drivers/_2-DRIVERUPDATECONSIDERATIONS.md` (no proxy type change in an update, BF1); FAN `43_fan_capabilities/` (the static capabilities), `42_fan_protocol_notifications/` (no online notification), `45_fan_events/_1-FANEVENTS.md` | VERIFIED-owner: one mode at a time, on the house fan (2026-11-07). VERIFIED-doc: a proxy type cannot change in an update; the fan proxy cannot show offline. ASSUMED until seen on the house (BF-D12; [`composer-checklist.md`](../composer-checklist.md) steps 57 to 63): the new device's place on the Navigators and its wording in Programming, a Navigator sending Off for a tile that already shows off (BF82), what the remote's power button does to `wind` (BF98), the direction during Breeze (BZ5 (f)). |

## Moved sections

### 7.2 Last Action

| Id | After | Text |
| --- | --- | --- |
| L1 | first contact pinned a fan | `Learned fan MF_00005E005301 (Gen 3) at 10.0.2.151` |
| L2 | the pinned fan at a typed or picked new address | `Same fan MF_00005E005301, now at 10.0.2.152` |
| L3 | Use Selected Fan re-pointed | `Now using fan MF_00005E005302 (was MF_00005E005301)`; with no fan pinned before, `Now using fan MF_00005E005302 at 10.0.2.151` |
| L4 | Use Selected Fan, already this fan here | `Already using fan MF_00005E005301 at 10.0.2.151` |
| L5 | Use Selected Fan, no answer | `No fan answers at 10.0.2.151; nothing changed` |
| L6 | Use Selected Fan, Gen 4 or not a fan | `10.0.2.151 is not a Gen 1 to 3 Modern Forms fan; nothing changed` |
| L7 | Use Selected Fan with nothing to use | `Nothing to use: pick a fan in Found Fans, or enter Fan Address` (since #102 the only form; until then a build without Find Fans would have written `Nothing to use: enter the fan's address in Fan Address`) |
| L8 | Find Fans found some | **removed by #102** with the action (V30); was `Found 2 fans: pick one in Found Fans, then Use Selected Fan` (`Found 1 fan: pick it in Found Fans, then Use Selected Fan`) |
| L9 | Find Fans found none | **removed by #102** (V30); was `No Modern Forms fan answered on this network` |
| L10 | Find Fans could not send | **removed by #102** (V30); was `Find Fans could not send its query on this controller`; the list's summary says it now (§7.3) |
| L11 | Reboot Fan sent | `Reboot sent to the fan's Wi-Fi module at 14:02` |
| L12 | Reboot Fan while offline | `Reboot not sent: the fan is not answering (power it off for 10 s)` |
| L13 | Reboot Fan, unset, foreign, Gen 4 or not a fan | `Reboot not sent: no fan of this device answers at 10.0.2.151` |
| L20 | Reboot Fan while rebooting | `Reboot already sent at 14:02; waiting for the fan` |
| L21 | Use Selected Fan or a pick, the picked fan not at its address any more | `The fan at 10.0.2.151 is not the one picked; searching again` (since #102, when it pokes one search, V30; until then `...; Find Fans again`) |
| L14 | Turn Off Away Mode done | `Away mode turned off (the Modern Forms app can turn it on again)` |
| L15 | it was off already | `Away mode is already off` |
| L16 | Turn Off Adaptive Learning done | `Adaptive learning turned off (the Modern Forms app can turn it on)` |
| L17 | it was off already | `Adaptive learning is already off` |
| L18 | either, not online | `Not changed: the fan is not answering` |
| L19 | either, the answer still shows it on | `The fan did not take it; it still reports away mode on` (`... adaptive learning on`) |
| L22 | Name Items After Fan renamed | `Items named Aviator 5 and Aviator 5 Light` |
| L23 | Name Items After Fan, nothing to change | `Items already named Aviator 5 and Aviator 5 Light` |
| L24 | the model has no name | `No name known for fan type 9999-5-120; items not renamed` (the type cut to 14 characters) |
| L25 | the fan type is not read yet | `Fan type not read yet; try again in a moment` |
| L26 | the items' ids were not found | `Items not renamed: this device's items were not found` |
| L27 | Director did not confirm the names | `Rename not confirmed; check the item names in Composer` |
| L28 | Name Items After Fan, no fan pinned | `Nothing to name the items after: no fan is set up yet` |
| L29 | Name Items After Fan, a naming is pending | `Naming in progress; try again in a moment` |
| L30 | the follower moved the device to the pinned fan's new address (V29) | `Followed fan MF_00005E005301 to 10.0.2.152 (was 10.0.2.151)` |
| L31 | the flap guard refused a fourth follow within an hour, written once (V29) | `Fan MF_00005E005301 moved 3 times in an hour; not following` |
| L32 | a different fan picked in `Found Fans` on a pinned device: nothing read, the pick kept for Use Selected Fan (V30) | `Picked MF_Fan_005302: click Use Selected Fan to switch to it` (the instance cut at its start so the line stays at or under 70) |
| L33 | a Breeze command, a 311 press or a Breeze switch's tap, and the fan has no Breeze (V31) | `Breeze not available: this fan reports no Breeze` |
| L34 | Set Breeze Strength with a strength that is not 1 to 3 (V31) | `Breeze strength 5 refused: use 1, 2 or 3` |
| L35 | a Breeze command refused for another reason (V31) | the contract's rule: the refusal line a proxy command writes for that reason, with "Breeze" as the command; no proxy command writes one, so the line is `Breeze not sent: ` and the reason in the words of the rows that name it, for example `Breeze not sent: another fan answers at Fan Address` |
| L36 | Add Breeze Switch added and bound the switch (V31); since #121 Add Breeze Fan (V32) | `Breeze switch added: Aviator 5 Breeze`; since #121 `Breeze fan added: Aviator 5 Breeze` |
| L37 | Add Breeze Switch, a switch already bound on 400 (V31); since #121 a Breeze fan (V32) | `A Breeze switch is already connected: Aviator 5 Breeze`; since #121 `A Breeze fan is already connected: Aviator 5 Breeze` |
| L38 | Add Breeze Switch, the fan has no Breeze (V31) | `No Breeze switch added: this fan reports no Breeze`; since #121 `No Breeze fan added: this fan reports no Breeze` |
| L39 | Add Breeze Switch, no fan pinned (V31) | `No Breeze switch added: set up the fan first`; since #121 `No Breeze fan added: set up the fan first` |
| L40 | Add Breeze Switch, Composer refused the device or the binding (V31) | `No Breeze switch added: install modernforms_breeze.c4z first`; since #121 `No Breeze fan added: install modernforms_breeze_fan.c4z first` |
| L41 | Add Breeze Fan, and the companion bound on 400 is a 1.2 switch (its driver `Modern Forms Breeze`; since #121, V32) | `Delete the old Breeze switch first: Aviator 5 Breeze` |

L30 and L31 are V29's
([`address-follow-design.md`](../address-follow-design.md#24-fantextslua-changed-after-37s-l22-to-l29),
2.4; texts keys `followed` and `follow_refused`): at most 70 characters with
15-character addresses (exactly 70 with a `WAC_` id). The follower writes no
Last Action for a window that found nothing, and no new Status text: the
owner reads S7 (or S11 to S13), then S4 at the new address, then S5.

L33 to L40 are V31's ([`breeze-design.md`](../breeze-design.md#5-texts-fantextslua-piece-c),
section 5): at most 70 characters with the placeholders; L36 and L37 name
the switch as the fan item's name plus " Breeze", cut to fit. Since #121
(V32, breeze-design BF-D10) L36 to L40 say "Breeze fan" and L41 is new; L41
names the bound 1.2 switch the same way. A Breeze
command that succeeds writes nothing, as every proxy command.

L42 to L45 came with later contracts: L42 `Breeze LEDs need Speed LED
Colors set to Per speed` ([`breeze-leds-design.md`](../breeze-leds-design.md)
section 2, 1.4), L43 `LED chase needs Speed LED Colors set to Per speed`
([`speed-leds-design.md`](../speed-leds-design.md) SL-D9, 1.6), L44 and L45, the
keypad LED rows shown or hidden by a binding
([`keypad-leds-visibility-design.md`](../keypad-leds-visibility-design.md)
KL-D7, 1.7).

L32 and the new L21 are V30's ([`auto-discovery-design.md`](../auto-discovery-design.md#1-decisions),
section 5; texts key `picked_wait`). A pick that takes a fan writes Use
Selected Fan's L2, L3 or L4 and their rename suffix; L5 and L21 after a
pick or Use Selected Fan poke one search. No search writes Last Action, in
any mode: what the searches found is the `Found Fans` row and the log
(§7.3).

L22 to L29 are V28's
([`fan-name-design.md`](../fan-name-design.md#23-fantextslua-changed), 2.3; the
cases are ECR 5.5). Use Selected Fan writes its L2, L3 or L4 at once, as
before; when the rename job ends (about 2 s later) it writes the same line
again with one suffix: `; items renamed` (both items renamed), `; names kept`
(the guard declined: an item carries a name that is neither a shipped default
nor the driver's own), or `; not renamed` (no name for the model, the model
not read yet, the items not found, Director did not confirm, or a naming was
pending); no suffix when the names already matched. L3 in its form with
"was" plus the longest suffix is 66 characters; L2, L3 and L4 plus the
longest suffix stay at or under 70 even with a 15-character address.

Every Last Action is also logged with `log.always` (as `dev.result` does).
The rename job adds one always-on line per run (the item ids, the old and the
new names; Debug Mode adds the lookups). The old names are the owner's own
words, so a `--dev` build's redactor should withhold them (the coordinator's
call, ECR 5.5), and anything posted to GitHub gets the placeholders.


### 9.12 As built (M3, #26)

The modules were built to the interfaces above by separate agents; where the
build differs or adds, this is the list (the code and its specs are the
detail). Nothing here changes a decision of section 1.

- **model.lua**: `m:on_idle()` (the transport's `on_idle` calls it) and
  `m:request(req, cb)` (Dev Request, only when online and idle) are added; the
  phase `detail` carries `online` (what the Online variable and the light's
  `ONLINE_CHANGED` take) and `event` (`"online"` or `"offline"`: what fires
  Fan Online and Fan Offline), so `driver.lua` only applies them. Settled
  reports are told while online, or by the contact that ends a gap (R7, 6.2),
  and settled events come before the phase event on coming back online. The
  backoff after the k-th failure is 10, 20, 40 and then 60 s (3.4 read
  literally); 9.11's "reads every 60 s" is the steady state. A command on the
  wire when the address changes, Use Selected Fan runs, a reboot starts or the
  model stops is dropped and logged, not re-sent; a Reboot Fan not yet sent is
  cancelled if Use Selected Fan comes first.
- **wire.lua**: `wire.state` clamps (speed above 6 to 6, a level of 0 while on
  to 1, above 100 to 100) and lists what it changed in `st.adjusted`;
  `wire.decode` drops the private keys (`owner`, `federatedIdentity`,
  `deviceName`, `SSID`, `BSSID`, `timezone`, `certificateId`, `FrCodes`) and
  refuses a body over 64 KB. `wire.ipv4` rejects leading zeros.
- **transport.lua**: a 404 on `/mf` is `err = "http"` with `code = 404` (the
  model decides on the Gen 4 probe, not the transport); a request given up by
  `set_address` or `stop()` frees the slot and its late answer is dropped; the
  callback runs with the slot already in its gap, so a `send` from inside it is
  `"busy"` and `on_idle` follows 250 ms later.
- **fanproxy.lua**: with the fan state unknown, `ON` counts as off (goes to the
  preset) and Toggle, Cycle and Toggle Direction are refused (`"unknown"`); a
  refused `DESIGNATE_PRESET` is not stored but `PRESET_SPEED` with the kept
  preset is still sent, so the Preset Level page snaps back.
- **links.lua**: `send` takes the kind (`"COMMAND"` for `MATCH_LED_STATE`,
  `"NOTIFY"` for `BUTTON_COLORS`); the click rule is per link and shared by the
  keypads on it; the nine links are lit whether or not a keypad is bound.
- **light.lua**: ON always goes to Default On Brightness (the level-then-on
  two-step is the model's); the third argument of `light:phase` is read as the
  kit word only when it is a boolean, else from `model:info()`; `device.lua`'s
  existing `dev.on_end_hold` hook is used.
- **discovery.lua**: the query id is 0 (RFC 6762) and the class QM; `find`'s
  `cb(list, err)` takes `err` `"open"`, `"timer"` or `"send"` (all L10); a
  second `find` while one runs joins its window; the instance, address and
  firmware are checked and bounded (at most 64 fans per window).
- **common/**: `dispatch.binding` raises on a non-numeric id; once a binding
  has a handler table, `dispatch.proxy` no longer serves it (shadowed, not
  merged).
- **texts.lua**: `Fan Automations` with every item active is 84 characters in
  7.3's long forms, so past 72 characters `away mode` and `adaptive learning`
  read `away` and `learning`; S9 with a 15-character address and a date is
  exactly 75; texts for degenerate input (`?`, `fan unknown`) are the module's
  own.
- **driver.lua**: `Found Fans` has a first row, `Pick a fan`, that is no pick
  (the list's default row would otherwise count as one; since #102 that
  first row is the searches' summary, V30); a pick is cleared
  after Use Selected Fan; the V27 rows (21 to 28 of 2.5) are in
  `driver.xml` since #31 (the colour rows are read together by `apply_colors`, `r,g,b` to hex); `can_reverse` is True (K11).


### 9.13 `fan/names.lua` and `fan/rename.lua` (V28, #37)

Added after the M3 build (#37, 2026-11-04) and numbered after 9.12 so that no
earlier section moves. The contract is [`fan-name-design.md`](../fan-name-design.md#2-modules-section-9-style-of-v1-designmd),
sections 2.1 and 2.2; the interfaces are repeated here so that this section
stays complete, and where the two differ that file wins. The decisions are V28;
the cases behind the guard, the job and the texts are
[`edge-cases-rename.md`](../edge-cases-rename.md) section 5.

**`fan/names.lua`** (pure: no Director):

```lua
local names = require("fan.names")
names.TABLE              -- [fan_type] = name: FNR Appendix B's 75 entries, each with a comment naming its family
names.DEFAULTS           -- { { fan = "Modern Forms Fan", light = "Modern Forms Fan Light" } }: every pair a build shipped
names.valid(name) -> bool          -- ECR 5.4: ASCII letters, digits, space, hyphen; 1 to 19 chars; no leading or
                                   -- trailing blank; not ending in " Light"
names.lookup(fan_type) -> name|nil -- trimmed exact match; nil for nil, "", unknown, or an entry that fails valid()
names.light(name) -> name .. " Light"
```

At load every table entry is checked with `valid()`; one that fails is dropped
(fail closed), and the spec checks that none does. `names.DEFAULTS` equals the
`name` attributes of the two proxies in `driver.xml` (§2.2; a spec asserts it).
`texts.lua` requires this module for `Fan Model` (§7.3, §9.6).

**`fan/rename.lua`** (the job; Director's calls are handed in, as §9.1 has
every module take them):

```lua
local rename = require("fan.rename")
local job = rename.new({
	ids = fn() -> fan_id|nil, light_id|nil,      -- the two proxy ids (driver.lua: the bound consumers of 5001, 5002)
	display_name = fn(id) -> string|nil,        -- C4:GetDeviceDisplayName (API 32_serial_network_device/_6-GetDeviceDisplayName.md)
	rename = fn(id, name),                      -- C4:RenameDevice (API 22_miscellaneous/_32-RenameDevice.md)
	fan_type = fn() -> string|nil,              -- model:info().fan_type, stored, so known while the fan is silent
	pinned = fn() -> bool,
	lookup = names.lookup, light = names.light, defaults = names.DEFAULTS,
	timer = fn(ms, cb) -> handle,               -- driver.lua's timer (handle:Cancel())
	store = { get = fn(key), set = fn(key, value) },   -- key "mf_names" = { fan, light, at }
	now = fn() -> epoch s,
	log = log,
	confirm_ms = 2000,
})
job:run(mode, done)   -- mode "guarded" | "forced"; done(outcome, args) exactly once
job:plan(mode) -> { outcome, fan_id, light_id, fan_live, light_live, fan_to, light_to }   -- no rename (Dev Names Plan)
job:busy() -> bool
job:stop()            -- cancels the confirm timer (OnDriverDestroyed)
```

Steps: the target from `fan_type` and `lookup` (else `no_type` or `no_name`);
the ids (else `no_ids`); the live names; guarded: both items ours (the live
name, trimmed, equals a default of that item or the `mf_names` record's),
else `kept`; `rename` for each item whose live name differs (the fan item
first, each call in `pcall`); after `confirm_ms` both names are read back,
only what matches is recorded in `mf_names`, then `renamed`, or `unconfirmed`
if any differs. Nothing to change: `same` at once. Forced without a pin:
`no_pin`. A run while one is pending: `busy`. `run` starts the job from a
timer of 1 ms, never inside the click's own call (ECR RC19), so a callback
that writes `Last Action` first is never interleaved with it. Outcomes and
their `args`: `renamed` {fan, light}, `same` {fan, light}, `kept` {fan_live,
fan_to}, `no_name` {fan_type}, `no_type`, `no_ids`, `unconfirmed`, `no_pin`,
`busy`. One `log.always` line per run, with the old names too on the forced
path.

**Wiring** (`driver.lua`, `driver.xml`): the job's `ids` come from the bound
consumers of 5001 and 5002, one each, else nil; the action `Name Items After
Fan` (§2.6) runs `job:run("forced", …)` and writes `texts.result("name_" …)`;
Use Selected Fan, after its own result for `already`, `moved` or `now_using`,
runs `job:run("guarded", …)` and, when `texts.rename_suffix(outcome)` is not
empty, writes the same line again with the suffix; `OnDriverDestroyed` calls
`job:stop()`; `devcmds` gets the job as `names` (`Dev Names Plan`, §12). The
specs are `names_spec`, `rename_spec`, and additions to `texts_spec`,
`devcmds_spec` and `fan_driver_spec` (`fan-name-design.md` section 4, §10.2).


### 9.14 `fan/follow.lua` (V29, #39)

Added after the M3 build (#39, 2026-11-04) and numbered after 9.13 so that no
earlier section moves. The contract is
[`address-follow-design.md`](../address-follow-design.md#23-fanfollowlua-new-pure),
section 2.3; the interface is repeated here so that this section stays
complete, and where the two differ that file wins. The decisions are V29
(F1 to F9 there); the cases behind them are
[`edge-cases-address.md`](../edge-cases-address.md) (ECA) sections 1 to 3.

**`fan/follow.lua`** (pure like `fan/discovery.lua`: no Director; every
option is called in `pcall`, so nothing raises from it):

```lua
local follow = require("fan.follow")
local f = follow.new({
	find = fn(cb(list, err, heard)),        -- discovery:find
	candidates = discovery.candidates,
	follow = fn(address, mac12, cb),        -- model:follow
	phase = fn() -> string,                 -- the model's phase
	identity = fn() -> pin|nil,             -- model:identity()
	address = fn() -> string,               -- the current Fan Address
	enabled = fn() -> bool,                 -- Follow Address Changes is On
	timer = fn(ms, cb) -> handle, now = fn() -> ms, random = fn() -> 0..1,   -- random: tests only; else its own
	seed = fn() -> number,                  -- the device id, read at the first arm: the slot and the generator's seed
	on_followed = fn(address, was),         -- driver.lua: the row, Last Action L30
	on_refused = fn(),                      -- the guard, L31 once
	log = log,
})
f:phase_changed(phase)   -- the model's listener.phase
f:address_edited()       -- the owner typed Fan Address: pending (F5), disarmed
f:clicked()              -- a Use Selected Fan click: the open window's candidates are dropped (F4)
f:contact()              -- a contact succeeded at the current address: pending cleared
f:switch(on)             -- Follow Address Changes
f:state() -> "off" | "idle" | "armed:N" | "pending"   -- Dev State
f:stop()
```

Armed when the phase becomes offline, foreign, gen4 or notfan (§6.1) and
the switch is On, `Fan Address` is not empty, the pin has a MAC (none is
derived from the client id), the typed address is not pending, no Use
Selected Fan read runs and the model is not stopped or rebooting; never on
the first failed poll. Disarmed (timers cancelled, back to the first window)
on online, waiting, unset, rebooting, a `Fan Address` edit, Off or `stop()`.
Windows are Find Fans windows (since #102 the search's windows, which feed
`Found Fans`, V30; the query twice 1 s apart, 3 s of answers,
the binding closed between windows): the first 2 s after arming plus a slot
of 3.5 s per device (device id mod 8) plus 0 to 0.5 s, then 30 s, 1, 2, 5
and 10 min after the previous window closed, then every 15 min, each ±20 %,
never closer than 30 s; each follower draws from a generator of its own,
seeded from the device id and the clock at its first arm. A candidate heard
but not verified is read again at +10, +30 and +90 s without a new window.
Before each read the phase, the switch, the guard and "no owner edit or
click since the window opened" are checked again; the read is the accept,
so a switch to Off during a read (at most 5 s) lets it finish. Nothing is
persisted: the ladder, the pending flag and the guard live in memory, and a
restart starts them afresh.

**Wiring** (`driver.lua`, `driver.xml`, `fan/devcmds.lua`; address-follow-design
2.5): the property `Follow Address Changes` (§2.5 row 6) and its late-init
replay; the follower built after the model and discovery; the model's
`listener.phase` and the contact feeding it; the `Fan_Address` handler calls
`f:address_edited()`; `on_followed` writes `Fan Address` with
`prop("Fan Address", address)` (the model has already moved, and
`OnPropertyChanged` does not run for the driver's own write) and
`texts.result("followed", …)` (L30); `on_refused` writes L31;
`OnDriverDestroyed` calls `f:stop()`; Dev State gains `follow=` (section
12). The specs are `follow_spec`, and additions to `discovery_spec`,
`model_spec`, `texts_spec`, `devcmds_spec` and `fan_driver_spec`
(address-follow-design section 4).


### 9.15 `fan/breeze.lua` and the companion `modernforms_breeze.c4z` (V31, #111)

Added by #111 (2026-11-07) and numbered after 9.14 so that no earlier
section moves. The contract is [`breeze-design.md`](../breeze-design.md#3-the-control4-face-in-the-fan-driver-fanbreezelua-new-piece-b),
sections 2 to 4 (where the two differ, that file wins); the cases behind it
are [`edge-cases-breeze.md`](../edge-cases-breeze.md) BC1 to BC36. In short:

- **The model** (`fan/model.lua`, `fan/wire.lua`, breeze-design section 2):
  the fourth group `breeze` (`wind`, `wind_speed`), the four bodies of
  §3.1, `validate`'s `no_breeze` and `breeze_range`, the gust guard and the
  attribution of §4.5; `settled("breeze", …)`, `idle("breeze", …)` and
  `shown()` with `wind` and `wind_speed`, like the other groups.
- **`fan/breeze.lua`** (new) is the Control4 face: the four commands of
  §2.9 (`b:command`), link 311's press and LED (`b:toggle`,
  `b:blows_shown`, handed to `fan/links.lua` as `breeze_toggle` and
  `breeze_blows`), the `Breeze` variable, events 4 and 5 and `mf_breeze`
  on every change of "Breeze blows" (`b:settled`), `BOOL_BREEZE`
  (`b:test_condition`), the action Add Breeze Switch (`b:add_switch`:
  `C4:AddDevice("modernforms_breeze.c4z", …)` into the fan item's room,
  then `C4:Bind` on 400, L36 to L40), and the messages to and from the
  companions (`b:companion`, `b:binding_changed`, `b:shown`, `b:phase`,
  `b:late_init`). Director's calls are handed in, as every module here
  takes them (§9.1).
- **The companion** `src/modernforms_breeze/` (new package): one `light_v2`
  proxy on 5001 ("Modern Forms Breeze"), `dimmer` False, `on_off` True, no
  LEDs and no Button Links of its own, its own icons; a consumer control
  binding 1 of class `MODERNFORMS_BREEZE`; the rows `Driver Version`,
  `Status` and `Debug Mode`; no actions; its own Documentation tab; the
  fan driver's minimum OS. Built on `src/common/device.lua` where it fits.
- **Messages** (`C4:SendToDevice`, arriving in `ExecuteCommand`):

| Direction | Command | Parameters | When |
| --- | --- | --- | --- |
| fan → companion | `MF_BREEZE_STATE` | `BLOWS` "1"/"0", `AVAILABLE` "1"/"0" ("0" without Breeze or while the phase is not online, waiting or rebooting), `FAN` (the fan item's name) | after every change, on a binding change of 400, on `MF_BREEZE_HELLO`, at late init |
| companion → fan | `MF_BREEZE_SET` | `ON` "1"/"0" | the tile's `ON`, `OFF`, a level, `TOGGLE` (from its last state) |
| companion → fan | `MF_BREEZE_TOGGLE` | — | as `Toggle_Breeze` |
| companion → fan | `MF_BREEZE_HELLO` | — | the companion's late init and its binding's change |

The tile reports `LIGHT_BRIGHTNESS_CHANGED` 100 while `BLOWS` is "1" and 0
otherwise, only from a state message, and `ONLINE_CHANGED` false while
unbound or while `AVAILABLE` is "0". The companion's `Status`: `Breeze on
Aviator 5`, `Breeze off on Aviator 5`, `Aviator 5 has no Breeze`, `Waiting
for Aviator 5`, `Not connected to a Modern Forms Fan`.

**Wiring** (`driver.lua`, `driver.xml`; breeze-design section 7): the
`Breeze` variable after `Online` in `OnDriverInit` from `mf_breeze`; the
breeze face built after the model; the model's `settled`, `shown` and
`phase` forwarded; the four commands and `MF_BREEZE_*` from
`ExecuteCommand`; `TestCondition`; binding 400's changes; `OnDriverDestroyed`
stops it. `fan/devcmds.lua`'s `Dev Request` accepts the four breeze
bodies. The specs are `breeze_spec`, `breeze_driver_spec` and additions to
`model_spec`, `wire_spec`, `links_spec`, `texts_spec`, `devcmds_spec` and
`fan_driver_spec` (breeze-design section 8).

**Since #121 (V32;
[`breeze-design.md`](../breeze-design.md#11-13-ornithopter-fan-mode-breeze-mode-and-the-breeze-fan-121)
section 11, BF-D7 to BF-D10):** the companion is the **Breeze fan**,
`src/modernforms_breeze_fan/` → `modernforms_breeze_fan.c4z`, driver name
"Modern Forms Breeze Fan": one `fan` proxy on 5001 ("Modern Forms Breeze",
primary), `discrete_levels` 3, `speed_names` `Breeze 1,Breeze 2,Breeze 3`,
`can_set_preset` and `can_reverse` False, no `proxy_fan_speed_connections`,
no light, its own gust icons; the same consumer binding 1 of class
`MODERNFORMS_BREEZE`, the rows `Driver Version`, `Status` and `Debug Mode`,
no actions, minimum OS 3.3.0. `src/modernforms_breeze/` leaves the tree. The
messages change as follows (a 1.2 switch still bound keeps working: it sends
no `STRENGTH`):

| Direction | Command | Parameters | When |
| --- | --- | --- | --- |
| fan → companion | `MF_BREEZE_STATE` | as above, plus `STRENGTH` "1" to "3" (the confirmed `wind_speed`) whenever it is known, left out otherwise | as above, also when the strength changes, and after every `MF_BREEZE_*` message, done or refused |
| companion → fan | `MF_BREEZE_SET` | `ON` "1"/"0", optional `STRENGTH` "1" to "3" (outside: L34) | the Breeze fan's SET_SPEED 1 to 3 (with `STRENGTH`), SET_SPEED 0 and OFF (`ON` "0"), ON (`ON` "1") |
| companion → fan | `MF_BREEZE_TOGGLE` | — | the Breeze fan's TOGGLE, decided by the fan from its shown state |
| companion → fan | `MF_BREEZE_CYCLE` | `STEP` "1" or "-1" | the Breeze fan's CYCLE_SPEED_UP and DOWN: up from not-Breeze is Breeze 1, a step in Breeze mode clamped to 1 to 3, down from not-Breeze nothing |

The Breeze fan's tile reports `CURRENT_SPEED` = the strength in Breeze mode
and 0 when not, unbound or without Breeze, only from state messages; after
any tap the next state message is reported even when unchanged, so a
refused tap puts the tile back; while the fan device is unavailable it
keeps the last value. Its `Status`: `Breeze 2 on Aviator 5`, `Breeze off on
Aviator 5`, `Aviator 5 has no Breeze`, `Waiting for Aviator 5`, `Not
connected to a Modern Forms Fan`. `fan/breeze.lua` gains `old_companion`
(true for a bound 1.2 switch, for L41) and `MF_BREEZE_CYCLE`; `b:add_switch`
adds `modernforms_breeze_fan.c4z`. Its spec is `breeze_fan_driver_spec`
(`breeze_driver_spec` goes with the switch).


## 11. Hardware checks before the first install

Each takes under a minute of anyone's time ("No long test waits"). The
standing approval covers all of it; every brief to the Windows session says
so and names what is hard to undo (installs, bindings, deletes). The
**probe** (M1) is a throwaway package with its own file and driver name
(never `modernforms_fan`, ECC D27), built outside `src/` so no release can
carry it: the two proxies and the capabilities of §2.3 plus
`proxy_fan_speed_connections` True, links 200 (with `proxybindingid="5002"`)
and 300 (without), the Lua command window (`C4:AllowExecute`, API
`22_miscellaneous/_2-AllowExecute.md`), a log line for every
`ReceivedFromProxy`, `ExecuteCommand`, `OnBindingChanged` and
`ReceivedFromNetwork`, and an action that runs K10. It is deleted after M1.

**The test button.** The house keypad has no spare button (K3). For K4 to
K6 the Windows session first looks, read-only, for an unused button on a
keypad elsewhere in the project (no programming on any of its events, no
link; one with an LED for the LED parts) and binds that one; the probe and
that keypad need not share a room. If there is none, it borrows a house
button for about a minute each: **Up** for the press-only parts (K4, K5's
press, K6's tap, hold and double tap), and **Medium**, whose only script
sets speed 3, for the LED parts (Up has no LED). A press on a borrowed
button also runs its own programming (the fan's light on, or speed 3 through
the stock device), which is harmless and which the owner is told about.
While Medium is bound, one change of the fan's speed also answers K14.

**Restore check R-K**, after every borrowed button and before the round
ends; a step that fails ends the round with a report
([`composer-remote.md`](../composer-remote.md#rules-for-the-windows-session),
rule 3):

1. The probe's link Disconnected; the keypad's and the probe's lists both
   show the button unbound.
2. Its LED Behavior, where it has one, set back to its M0 value, Programmed
   (a disconnect does not restore it); its Button Behavior as M0 recorded it.
3. Its on and off colours as M0 recorded them (`#8000FF` on for Medium), set
   again if K6's colours changed them.
4. The Copy All of each of its scripts equal to the one saved before the
   borrow.
5. The owner's next press does what it did before: Up turns the fan's light
   on; Medium sets speed 3 and its LED is repainted by the workaround.

| # | Check | Who | Settles | Research | When |
| --- | --- | --- | --- | --- | --- |
| K1 | Read the stock package's `driver.xml` (names and ids only, nothing copied): proxies, capabilities, connections, `minimum_os_version`, `jit` | Windows session, read-only | **VERIFIED 2026-10-27 (#11):** `light_v2` on 5000 declared first, `fan` on 5001 with class `FAN`; one flat capability block (fan: `discrete_levels` 6, `speed_names` Level 1 to 6, `preset_speed` 1, `can_set_preset` and `can_reverse` True; light: `click_rates` True 250–1000, `has_leds` False, `reduced_als_support` True); 12 links of its own, ids 0–11, no `proxybindingid`, no `proxy_fan_speed_connections`; no `minimum_os_version`; `jit` 1; network connection 6000. Settles V1's `fan`/`FAN`, `speed_names` (§2.3), the spelling, `Stock Device`'s item (a row until #45, V16) | FPR T1; LSR H3; ECC H1 | M0, done |
| K2 | The stock device in Composer: tree items, which item has Properties, Actions, Documentation and Lua, the light's settings page, where its links show | Windows session, read-only | **VERIFIED 2026-10-27 (#11):** two items; the first-declared proxy ("Fan Light") is the parent with every property, action and the Documentation tab; the child ("Fan") shows only its proxy's Preset Level (Level 3); both list all 12 links. Settles V1's presentation (§2.2) | LSR H1, H2 | M0, done |
| K3 | The stock device's properties, actions and Documentation tab; the keypad and the programming that names the fan | Windows session, read-only | **VERIFIED 2026-10-27 (#11):** the fan reached on the LAN by a static address on connection 6000, no SDDP; rows that show Owner, Federated Identity and Device Name; 11 actions (Reboot, Winter and Summer Mode among them); the keypad of §5.4. Settles §5.4, V20's note, the migration's overlap | MFR Q9; ECC §2.3 | M0, done |
| K4 | The probe in a test room: which item is the parent and carries its rows and actions, whether the light child shows its settings page, where links 200 and 300 show, that a press arrives on each (through a **test button**, above) | Windows session, then R-K if the button was borrowed; one press by the owner unless K7 works | **DONE 2026-10-27 and 2026-11-04 (#17, §11.1):** the fan is the parent with the driver's rows and the light its child with the `light_v2` page alone; `proxybindingid` buys no placement (default none stands); a tap and a hold arrive on 200 and 300 alike. V1 (else §2.8); the links' `proxybindingid` | ECC H2; LSR H1, H2 | M1 |
| K5 | `proxy_fan_speed_connections` on the probe: which links appear, their names and ids; a press on the test button → `SET_SPEED` on 5001, `DO_*` elsewhere, or nothing; an LED following `CURRENT_SPEED` alone (an LED test button only) | Windows session, then R-K if the button was borrowed; a press and a glance by the owner unless K7 works | **DONE (#17, §11.1):** ten links appear on the fan item (names in §11.1); a press on one sends `SET_SPEED` to the fan proxy and the proxy lights a bound button itself (2026-11-04). Nothing in v1; facts for a later version | FPR T2–T4; ECC H1 | M1 |
| K6 | An **LED test button** bound to the probe's 300: tap, hold, double tap and what arrives; `MATCH_LED_STATE` true and false; then, from the Lua window, `BUTTON_COLORS {ON_COLOR = "ff0000", OFF_COLOR = "000000", CURRENT_COLOR = "ff0000"}` and `MATCH_LED_STATE` true (red?), and while it is lit `BUTTON_COLORS` with `0000ff` and `MATCH_LED_STATE` true again (blue?); `MATCH_LED_STATE` false; an unbind and rebind (does `REQUEST_BUTTON_COLORS` arrive, and which colour does the button show afterwards?) | Windows session binds, sends and unbinds, then R-K if the button was borrowed; the owner taps and glances (about 40 s) | **DONE 2026-11-04 (#17, §11.1):** a real tap, hold and double tap arrive as push and click, push and release, and two push and click pairs; `MATCH_LED_STATE` and `BUTTON_COLORS` (red, then blue while lit) work; after a rebind `REQUEST_BUTTON_COLORS` arrives and the LED stays dark unless answered. V12, §5.1's click rule; V27 (colours taken over the link, and again while bound); §5.2's bottom link | FPR T5, T6; ECC H4, H7 | M1 |
| K7 | `KEYPAD_BUTTON_ACTION {BUTTON_ID, ACTION}` from the probe's Lua window drives a bound link like a press (KP `60_keypad_proxy_commands/_4-KEYPADBUTTONACTION.md`) | Windows session | **PASSED 2026-11-04 (#17, §11.1):** `KEYPAD_BUTTON_ACTION` from the Lua window presses a bound link like a finger (a tap: push, click 0.15 s later; a hold: push, release 1.5 s later). Whether K4–K6 and M4 need the owner's hands | ECC H5; FPR T3 | M1 (first) |
| K8 | Fan proxy notifications from the probe's Lua window: `CURRENT_SPEED` alone, then `ON`; `DESIGNATE_PRESET` from the app with and without the `PRESET_SPEED` answer; `GET_CURRENT_STATE` at the add | Windows session; three taps in the Control4 app by the owner | **LUA PART DONE 2026-10-27 (#17, §11.1):** `ON` jumps to the preset (R9 stands), `CURRENT_SPEED` alone moves `IS_ON`, `GET_CURRENT_STATE` arrives on the fan proxy at the add. The Preset Level page follows a `PRESET_SPEED` notification (2026-11-04). The three app taps (`DESIGNATE_PRESET`) wait. R9 (confirms never sending `ON`), the preset answer | FPR T7, T8; ECC H3 | M1 |
| K9 | A copy of the probe declaring minimum OS 9.0.0: refused or not; deleted | Windows session | **REFUSED 2026-11-04 (#17, §11.1):** Composer will not add a package whose minimum OS is above the controller's, and creates nothing. How much V3's run-time check carries | LSR H7 | M1 |
| K10 | The probe's mDNS action: a PTR query for `_easylink._tcp.local` to 224.0.0.251:5353 through `MULTICAST`, then through `UDP` with `MIRROR_UDP_PORT` off; everything `ReceivedFromNetwork` gets in 3 s, logged | Windows session reads the Lua tab | **PASSED 2026-10-27 (#17, §11.1):** both ways got the fan's answers; Find Fans is in v1. V5a: Find Fans in v1 or not | M0 (mDNS) | M1 |
| K11 | Direction: with the fan running, `{"fanDirection":"reverse"}`, a read 3 times over 10 s, `{"fanDirection":"forward"}`, a read; the fan must keep answering | VM; the owner told first; his hands only if the fan drops off Wi-Fi (10 s off at the wall) | V18, `can_reverse` | MFR §8, §12; ECM check 7 | M1, before the first install |
| K12 | Light: off, `{"lightBrightness":30}`, a read (still off?), `{"lightOn":true}`, a read (on at 30?), off, a read (level 30 kept?) | VM | V14's two steps | LSR H4; ECM check 7 | M1 |
| K13 | Bursts: 10 speed commands and 20 level commands back to back, one in flight; latency, errors, the final state | VM; the owner told the fan will run through its speeds for about 20 s | `GAP_MS`, `RAMP_STEP_MS` (Lua constants) | LSR H6; MFR §12 | M1 or M4 |
| K14 | A Programmed LED command on a Follow Connection button: does it still act? (With Medium borrowed for K6: one change of the fan's speed while it is bound) | Windows session | **DONE 2026-11-04 (#17, §11.1):** yes, it still acts. The migration's order | ECC H6 | M1 |
| K15 | The light stepped 1 → 100 in 12 requests over 3 s, then down: a dim or a staircase? | VM; the owner's eyes, 30 s | whether a hold looks acceptable | LSR H5 | M1 (optional) |
| K16 | One remote press and one app change; `userData` and how soon each shows; Breeze on from the remote: does `fanSpeed` move? Reads every 0.5 s for 3 s after a command: does the state bounce? | the owner's hands; VM reads | §7.3's `Last Change By`, the Breeze note, `SETTLE_MS` | ECM checks 4–6, 8; MFR Q8 | M4 (not blocking) |
| K17 | Power cut of 10 s at the wall: time until it answers, the state it comes back in | the owner's hands | the manual's text (decision 10 is fixed) | ECM check 3 | M4 (not blocking) |
| K18 | Reboot Fan: do motor and light change; time until it answers | dev loop | the manual's text | ECM check 10 | M4 |
| K19 | The house keypad's own rows in Connections' top pane: is there a Button Link row for Up and for Down (Regular Buttons)? | Windows session, read-only, seconds | **DONE 2026-11-04 (#17, §11.1):** the keypad's Control Inputs list Up, Down, Low, Medium, Med-High, High and Off Button Link rows. §5.4: Up and Down on Light Top and Bottom, or kept as programming | KP `61_keypad_protocol_notifications/_9-NEW_KEYPAD_BUTTON.md` (button names update binding names); K3 | M1 (first) |

Before the first install of the real driver (M4) these must be settled,
because they are static: K1 (proxy name and class, `speed_names`; done), K4
(the structure and the links' `proxybindingid`), K11 (`can_reverse`). The
rest changes Lua at most. At M4 the first dev install also shows that a new
device takes its capabilities with no reboot (LSR H8) and that a fan request
keeps its time while the Hue drivers hold their transfers (ECC H13). Parked:
links and bindings across a reboot (FPR T9), what the proxies hold after a
restart (ECC H12), a backup restore (§8).

The fan-side checks ran from the VM on 2026-10-27 (`tools/mf_probe.py`,
[`fan-probe.md`](../fan-probe.md), #17): **K11 passed** (reverse and forward
taken, the fan kept answering: `can_reverse` True, V18), **K12 passed** (a
level sent while off keeps the light off and is kept, so V14's two steps
hold), **K13 passed** (30 of 30 commands answered, median 149 and 197 ms,
worst 1.4 s), and K15's 24 steps were all answered, its look left to the
owner.

### 11.1 What the probe has shown so far (#17)

The Windows session installed `mf_probe.c4z` in the test room on 2026-10-27
(21:49 to 21:58 controller time, reported on 2026-11-04) and ran what needs
no keypad button: K4's structure and links, K5's first step, K8's Lua part
and K10; it bound and pressed nothing. A second round on 2026-11-04 (18:53 to
19:29, the owner at the keypad, "Everything") borrowed the house keypad's Up
and Medium buttons, one after the other, with the restore check after each:
K9, K19, K7, K4's presses, K5's press and LED, K6 and K14. Neither round
saved the project. Its logs and screenshots stay under `build/m1/`
(untracked: they hold the house's identifiers). The probe is still
installed (it and its test room were deleted later on 2026-11-04, #17). The fan-side checks K11 to K13 and K15 are on
[#17](https://github.com/corytron/c4-modernforms-driver/issues/17).

| Check | What was seen | What it settles |
| --- | --- | --- |
| K4, the tree | The add made two tree items (the fan and its child light) and asked no "Restart Director?". The fan item is the parent: it carries the driver's Properties, Actions (Run mDNS Probe, Dump State) and Lua tabs (no Documentation tab, the probe has none) and its proxy's Preset Level, "Level 3". The light is its child and shows only the `light_v2` settings page (Default On Brightness 100, Brightness Presets, the Default Brightness Rate, the Hold Ramp Rates, the Button and Button Connection Status LED Colors), with no Advanced Properties tabs and no Click Rates section (the probe declares `click_rates` False). | §2.2's assumptions (fan as parent through order and `primary`; the light as a child with its settings page) are VERIFIED, §2.8 is not needed |
| K4, the links | Fan item: 12 `BUTTON_LINK` outputs, the ten of K5 and the probe's 200 and 300. Light item: three, the `light_v2` proxy's own Brightness Stop link and the same 200 and 300. In the keypad's BUTTON_LINK output list (one click on a keypad row; nothing was bound), 200 and 300 each appear once under the fan item, with the test room as their location, and the light item shows only its Brightness Stop link. So 200, declared with `proxybindingid="5002"`, is listed like 300, declared without it. | §2.4: no `proxybindingid`; as F13 said, the `light_v2` proxy makes only a stop link of its own (Brightness Stop here), the light's Top, Bottom and Toggle are the driver's |
| K5, step 1 | With `proxy_fan_speed_connections` True the fan item got ten links of its own that the probe never declared: Off Speed Link, Level 1 Speed Link to Level 6 Speed Link (names from `speed_names`), Toggle Preset Link, Cycle Speed Up Link, Cycle Speed Down Link. The fan proxy sends `SET_BUTTON_COLOR` for its ids 0 to 9 at the add (on `8000ff`, off `000000`) and for 7 to 9 again at every speed change (8 and 9 with both colours `8000ff`). | Facts for a later version; v1 does not declare the capability, so none of this appears |
| K8, the add | The fan proxy sends `PROXY_NAME` (`fan,light_v2,`), `CAPABILITIES_CHANGED`, `AV_BINDINGS_CHANGED`, **`GET_CURRENT_STATE` with no parameters** and `DEFAULT_ROOM` before `OnDriverLateInit`; the light proxy sends the same without `GET_CURRENT_STATE`, then `SET_PRESET_LEVEL` 100, `SET_HOLD_RATE_UP` and `_DOWN` 5000 and `SET_BUTTON_COLOR` for its ids 0 to 2. | §4.6: the answer to `GET_CURRENT_STATE` waits for the first contact (R6) |
| K8, notifications | `CURRENT_SPEED` 2 alone set the proxy's `IS_ON` to 1, and 0 set it to 0. `ON` with the fan at 2 moved `CURRENT_SPEED` to 3, the Preset Level of the page. A `PRESET_SPEED` notification of 4 changed the variable `PRESET_SPEED` from 1 to 4; the variable had started at 1 while the page said "Level 3". The page follows the notification: its Preset Level read "Level 4" a week later. The three app taps (`DESIGNATE_PRESET`) did not run, but a `DESIGNATE_PRESET {PRESET="3"}` arrived at the probe's fan proxy a minute after the last K10 command, from nothing the session did. | R9 stands: `CURRENT_SPEED` only, never `ON`. §4.5: the `PRESET_SPEED` at late init stays |
| K10 | `MULTICAST`: the binding was ONLINE in 7 ms, the query went out at once and the first answer came 0.17 s later; `UDP` (`MIRROR_UDP_PORT` off): the same, about 0.35 s. Two queries each, two answers each, none unparsed, no foreign traffic and no echo of the controller's own queries. No QU or mirror variant was needed. The records (§9.10) give the instance name, address, port 80, `Protocol=com.modernforms.fan`, the MAC and `Firmware Rev=02.00.0052`. | V5a: **Find Fans is in v1** with `discovery.lua` (§9.10, §13) |
| K19, in passing | The keypad's Connections list has an *Up Button Link* row. Down was not read. | §5.4 for Up; Down stays K19 |
| K9 | Adding the copy that declares minimum OS 9.0.0 raised an "Incompatible Driver" dialog ("requires Control4 OS 9.0.0. Update to OS 9.0.0 or later") with one OK button; no device and no file in the drivers folder. | V3: the tag gates installs in Composer Pro; the run-time check is the second line (an update over an installed driver was not tried) |
| K19 | The keypad's Control Inputs list Up, Down, Low, Medium, Med-High, High and Off Button Link rows (all `BUTTON_LINK`, input) and an Ambient Light Level row. | §5.4: Up and Down bind to Light Top and Bottom; the migration's G8 may bind them too |
| K7 | `KEYPAD_BUTTON_ACTION` from the Lua window pressed a bound link at the first try: a tap gave `DO_PUSH`, then `DO_CLICK` 0.15 s later; a hold gave `DO_PUSH`, then `DO_RELEASE` 1.5 s later. | M4's checks need no owner's hands once a button is bound |
| K4, presses | The probe's 200 and then 300 bound to the borrowed Up button (a drag in Connections, one at a time): the same two sequences as K7 on both, so a link with `proxybindingid` and one without behave alike. Each bind was followed by a `REQUEST_BUTTON_COLORS` on that link 3 to 4 ms later; the probe did not answer. | §5.1's click rule; §5.1 answers `REQUEST_BUTTON_COLORS` |
| K5, presses and LED | Up bound to the proxy's "Level 2 Speed Link": a press sent `SET_SPEED {SPEED="2"}` to the fan proxy at the push and a `DO_CLICK` 0.15 s later, no `DO_PUSH`; a second press sent `SET_SPEED` 2 again (no toggle). Medium, bound to the same link, was lit at speed 2 and dark at speed 3 and at off: the fan proxy lights a bound speed link's LED itself. | Facts for a later version; the decision of #6 (driver-declared links) stands |
| K6 | Medium bound to 300, the owner at the keypad. A tap gave `DO_PUSH` and `DO_CLICK` 0.25 s later; a hold of about 3 s gave `DO_PUSH` and `DO_RELEASE` 3.0 s later and no click; a double tap gave two push and click pairs (0.10 s and 0.22 s apart) and no message of its own. LED, as the owner saw it: `MATCH_LED_STATE` true lit it, false darkened it; `BUTTON_COLORS` `ff0000` with true showed red; while lit, `BUTTON_COLORS` `0000ff` with true showed blue. Unbound and bound again: `REQUEST_BUTTON_COLORS` came 3 ms after the bind and the LED showed dark, since the probe sent nothing back. With Echo LED On Press on, the button lit at the push and went dark at the release. Binding set Medium's LED Behavior to Follow Connection by itself (its colours stayed); disconnecting did not set it back. The last step (`MATCH_LED_STATE` false after the colours) was not asked. | V27: a keypad takes colours over the link and re-applies them while lit, so only the owner's yes or no in #14 is missing; V12: a double tap is two pushes (confirmed on the link; whether the keypad's own Double Tap event fires on a linked button was not recorded); §5.1: `REQUEST_BUTTON_COLORS` must be answered |
| K14 | Medium, bound to 300 on Follow Connection, with a Programmed line ("Use the on color for Medium") under the probe fan's `Fan Speed Changed`: with the link's LED set false, a change of the probe fan's speed lit Medium. The line was deleted afterwards. | A Programmed LED command still acts on a Follow Connection button: binding does not switch the workaround's LED lines off (the migration's H6: moved buttons may be lit or repainted by the old lines until Phase 5) |
| R-K | Both borrowed buttons restored and read back: the probe's links disconnected, LED Behavior Programmed again, Button Behavior and colours as in M0, every event's Copy All equal to the copy saved before, the next real press as before. Beyond R-K, all seven buttons' settings and scripts, the stock Fan's `Fan Speed Changed` script and the settle timer's expiry equal the 2026-10-27 copies. | The way back of the migration works as written |
| Not run | K8's three app taps (the owner's phone). The probe and its test room are still installed (deleted later on 2026-11-04, #17; the taps never ran). | The owner |


## 12. Dev-loop actions and `tools/regress.sh`

`fan/devcmds.lua` gives the dev loop these signed commands (`tools/devctl.py
run "<name>" KEY=value`; only a signed `execute` reaches them,
[`dev-loop.md`](../dev-loop.md#development-commands)):

| Command | Params | Does |
| --- | --- | --- |
| Dev Fan State | — | writes the DEV-ONLY row `Dev State` (below), which comes back in the `command_done` report |
| Dev Press | `LINK` (200–202, 300–308), `ACTION` `tap`, `push`, `click` or `release`, `COUNT` (default 1), `EVERY` (ms, default 300) | `ReceivedFromProxy(LINK, "DO_PUSH"/"DO_CLICK"/"DO_RELEASE")` as a keypad would (`tap` = push, then click 100 ms later), `COUNT` times, `EVERY` ms apart, timed on the controller |
| Dev Proxy | `BINDING` (5001, 5002), `COMMAND`, any other params | `ReceivedFromProxy(BINDING, COMMAND, params)` as the proxy would |
| Dev Request | `BODY` | one request through the model's queue, only a body `wire.body` accepts or one of the two queries; the answer logged normalized |
| Dev Names Plan | `MODE` (`guarded` or `forced`, default `guarded`) | prints the rename job's plan for that mode (the outcome, the two item ids, their live names and the names it would write) and calls no `RenameDevice` (V28) |

`Dev State`, one line of `key=value` separated by spaces, in this order:
`phase=online seq=231 fan=on/3 dir=forward light=on/40 shown.fan=on/3
shown.light=on/40 busy=- told.fan=3 told.dir=forward told.light=40
notify.fan=12 notify.dir=1 notify.light=8 changing=0
leds=300:0,301:0,302:0,303:1,304:0,305:0,306:0,307:1,308:1,200:1,201:0,202:1
follow=idle ms=310` (`?` for unknown, `-` for none; `busy` lists groups by
name; `notify.*` count the notifications sent since late init; `follow` is
the follower's `state()` of §9.14, V29: `off` with `Follow Address Changes`
Off, `pending` while a typed `Fan Address` has not answered, `armed:N` with
window N due or under way, else `idle`).

Since then the list has grown: `Dev Search` (#102), `Dev Link` and `Dev
Vars` (#137), `Dev Light Steps` (#141); `Dev Press` also takes 311 (#111),
and `Dev State` lists 311 among the `leds` and has `search=` before
`ms=`. [`dev-loop.md`](../dev-loop.md#development-commands) has today's list.

`tools/regress.sh --fan` (opt-in, since it moves the fan; the generic checks
stay as they are and run first), each step waiting at most 5 s for `busy=-`,
the whole under a minute:

| Step | Action | Pass |
| --- | --- | --- |
| F1 | Dev Fan State | `phase=online`; the state is kept for F8 |
| F2 | Dev Proxy 5001 `SET_SPEED` 1 … 6 | `fan=on/N`, `told.fan=N`, `notify.fan` up by one per step |
| F3 | Dev Proxy 5001 `SET_SPEED` 0 | `fan=off`, `told.fan=0`, `leds` 300:1 and 301–308 at 0 |
| F4 | Dev Press 307 `tap` | `fan=on/<preset>`, `leds` 307:1, 308:1 and only that speed's link at 1 |
| F5 | Dev Press 308 `tap` `COUNT=3` `EVERY=150` | the preset plus 3, stopping at 6 (#77); `notify.fan` up by one (the burst coalesced) |
| F6 | Dev Proxy 5002 `SET_BRIGHTNESS_TARGET` 30, 70, then 0 | `light=on/30`, `on/70`, `off`; `changing=0` after each; `told.light` follows |
| F7 | Dev Press 200 `tap` | `light=on/<Default On Brightness>` |
| F8 | Dev Proxy commands back to F1's state | F1's `fan=` and `light=` again |
| F9 | the shipped log, last 400 lines | no `[ERROR]`, traceback, refusal |

Release checklist section 1 maps onto F1–F9 and the log lines of §3.7.


## 13. M3 build split

Every agent runs at `effort: "max"`, starts cold from this file and the
sources it names, writes only the files of its row (others are editing the
rest of the checkout at the same time), runs no `git`, and is done when
`luacheck src tests tools` and `busted tests` pass for its files. Lua 5.1,
tabs, `.luacheckrc`, busted style as in `tests/spec/device_spec.lua`.

| Agent | Files (create or edit) |
| --- | --- |
| **wire** | `src/modernforms_fan/fan/wire.lua`, `src/modernforms_fan/fan/transport.lua`, `tests/fixtures/mf_gen3.lua`, `tests/spec/wire_spec.lua`, `tests/spec/transport_spec.lua` |
| **model** | `src/modernforms_fan/fan/model.lua`, `src/modernforms_fan/fan/texts.lua`, `tests/spec/model_spec.lua`, `tests/spec/texts_spec.lua` |
| **fan** | `src/modernforms_fan/fan/fanproxy.lua`, `src/modernforms_fan/fan/links.lua`, `tests/spec/fanproxy_spec.lua`, `tests/spec/links_spec.lua` |
| **light** | `src/modernforms_fan/fan/light.lua`, `tests/spec/light_spec.lua` |
| **common** | `src/common/dispatch.lua`, `src/common/device.lua`, `tests/spec/dispatch_spec.lua`, `tests/spec/device_spec.lua`, `tests/helpers/fake_c4.lua` (additions only), `tests/spec/fake_harness_spec.lua` (additions only) |
| **devtools** | `src/modernforms_fan/fan/devcmds.lua`, `tests/spec/devcmds_spec.lua`, `tools/regress.sh`, `docs/dev-loop.md` (its "Regression pass" and "Development commands" sections only) |
| **manual** | `src/modernforms_fan/www/documentation.html` (keeping its `<!-- CHANGELOG -->` line and the non-affiliation lines), `docs/composer-checklist.md` |
| **discovery** (K10 passed, V5a) | `src/modernforms_fan/fan/discovery.lua`, `tests/fixtures/mdns.lua`, `tests/spec/discovery_spec.lua` |
| coordinator | `src/modernforms_fan/driver.lua`, `src/modernforms_fan/driver.xml`, `tools/build.sh` (`fan/devcmds.lua` in `DEV_ONLY_FILES`), `CLAUDE.md`, `.luacheckrc` (`TestCondition`, `ReceivedFromNetwork`), `tests/spec/fan_driver_spec.lua`, `tests/spec/drivers_spec.lua`, `tests/spec/v1_roundtrip_spec.lua`, `CHANGELOG.md`, `README.md`, `docs/README.md`, `docs/status.md`, `docs/design.md`, `docs/release-checklist.md`, `deploy/house.yaml` |

While agents work the dev loop stays pinned (`CLAUDE.md`, Commands).


## 14. The manual (Documentation tab)

`src/modernforms_fan/www/documentation.html`, for owners and dealers, every
text as section 7 has it:

1. What it is: one driver for a Modern Forms Gen 1–3 fan and its light, over
   the fan's local interface, without the vendor's cloud; the trademark and
   non-affiliation lines.
2. Before you start: a DHCP reservation for the MAC shown in `Fan ID`,
   recommended but no longer required (V29: without one the driver finds
   the fan again by itself, usually within a minute or two, programming
   seeing one Fan Offline / Fan Online pair; on one network segment only;
   the fan's answer seen from Gen 3 fans only); the fan and the controller
   on one network; set up in the Modern Forms app first; one Control4
   device per fan, one controller per fan, no other driver polling it.
3. Adding the fan: add the driver to the room, type `Fan Address` or pick
   the fan in `Found Fans` (Find Fans until #102; since then V30: the
   driver searches by itself at load and while it has no fan, what a pick
   does, a pinned device searching only at load, the list and the address
   follow asking the same question, never a fan taken by itself), what
   Status shows (S1–S13); the names of the two items
   (V28): the product name in `Fan Model`, the two clicks that rename and the
   guard, `Name Items After Fan`, what never renames, duplicates, an unknown
   model, Refresh Navigators and the voice assistants.
4. The fan from Control4: Navigators, ON and Toggle at the preset (Designate
   Preset), Cycle's rules, direction (or that it is the remote's), the
   proxy's events and variables, `Online`, Fan Offline and Fan Online, the
   conditional. Since #111 (V31) also Breeze: what "Breeze is on" means,
   the commands, the variable, the events and the condition, what a speed,
   Off or Toggle does to it (the fan decides, BZ5), the gust guard, a fan
   without Breeze, the loop warning, L33 to L35; and the Breeze switch: why
   (the fan tile cannot show it), Add Breeze Switch and L36 to L40, Refresh
   Navigators, where it shows, when it is greyed out, keeping it out of
   "all lights" groups. Since #121 (V32): fan mode and Breeze mode, never
   both; what the fan item's controls do in each (a speed ends Breeze, Off
   stops the fan and clears it); the commands' new meanings (Breeze Off and
   Toggle Breeze stop the fan in Breeze mode, the way back to fan mode is a
   speed); the fan item's own events following fan mode ("Breeze is on"
   False on lines that should not react); the direction held; the Breeze
   fan in place of the switch (Add Breeze Fan, L36 to L41, its taps, its
   tile that shows only what the fan confirms and cannot go offline, its
   place after the fan, "all fans on" against "all fans off", loops across
   the two devices); upgrading from 1.2.
5. Keypad buttons: the twelve links (thirteen since #111, Fan Breeze; since #121 lit from fan mode, Off only while stopped, a double tap on Fan Breeze from fan mode ending stopped), binding one in Connections (Follow
   Connection follows by itself and is not undone by a disconnect), LEDs
   lit at once and corrected, keypad colours for the fan links (or, with
   V27, a colour per speed), double taps as programming on the keypad's own
   events, and `Speed N Link Also Lit At` for a button whose double tap sets
   another speed (worked example: a button on Fan Speed 2 whose double tap
   sets Level 1: `Speed 2 Link Also Lit At` set to `Speed 1`).
6. The light: Default On Brightness, no fades (a target is reached at once),
   holds stepping twice a second, Advanced Lighting Scenes, the settings page
   (since 1.5 fades, taps and holds as [`light-fades-design.md`](../light-fades-design.md)
   says; since 1.8 `Light Min On (%)`, [`min-on-design.md`](../min-on-design.md)).
7. When the fan is offline: what Control4 shows, what happens when power
   returns (nothing is re-sent).
8. A new address, a replaced or reset fan: the pinned fan followed to a new
   address by itself (V29: when, what the owner sees, `Fan Address`
   rewritten, L30 and L31, one Fan Offline / Fan Online pair, a typed
   address wins, an empty one stops it, `Follow Address Changes`, one
   network segment, private addresses only); `Fan Address`, a pick in
   `Found Fans` and Use Selected Fan as the fallback and for another fan
   (L32, V30);
   never delete and re-add the device; the items follow a replacement's model
   unless the owner named them, and a firmware or light-kit change leaves the
   names alone.
9. The fan's own automations: `Fan Automations`, `Last Change By`, the two
   Turn Off actions; schedules and timers are cleared in the app.
10. Properties and actions, row by row; since #111 also the commands, and
    the Breeze events, variable and condition.
11. Moving from the stock WAC driver: a short note on doing it by hand (the
    new device beside the stock one, the fan found and used, each binding
    and programming line moved, a check, the stock device deleted), with a
    link to the house's record on GitHub (V16).
12. Troubleshooting: a stuck Wi-Fi module (Reboot Fan, else 10 s off at the
    wall), `Poll Interval (s)`, the vendor app open on a phone; since #111
    the Breeze switch missing (Refresh Navigators) or greyed out (no Breeze,
    the fan away), L40, a programming loop; since #121 the Breeze fan
    missing or out of place, L40 and L41, the fan stopped by Breeze Off,
    the fan item's events running when Breeze starts, "all fans on", the
    remote resuming a stored Breeze.
13. Privacy: what the driver reads and drops, and the multicast DNS question
    it asks on the local network (by itself since #102 to fill `Found
    Fans`, V30, and for V29's follower; Find Fans until then).
14. The changelog (rendered by `tools/build.sh` at the marker).


## 16. What M0 and M1 may still change

M0 is done (#11, both halves, 2026-10-27). What it settled, now written into
this file as VERIFIED:

| Item | Settled as | By |
| --- | --- | --- |
| Fan proxy XML name and class | `fan` / `FAN` | K1 |
| Two proxies in one driver, one flat capability block, `True`/`False` | as §2.2, §2.3 | K1 |
| `speed_names` | `Level 1,Level 2,Level 3,Level 4,Level 5,Level 6` (the stock's and the house's) | K1 |
| The parent item | the first-declared proxy; v1 declares the fan first (V1, §2.2) | K2 |
| The stock driver's links | its own 12, ids 0–11, no `proxybindingid`, no `proxy_fan_speed_connections` | K1 |
| The keypad's links and `Also Lit At` | Low → Speed 2, also lit at 1; Medium → 3; Med-High → 4; High → Speed 5, also lit at 6; Off → Fan Off (§5.4) | K3 |
| The generation, firmware and fields | Gen 3, 02.00.0052, the field lists of §4.1 and §10.1, the level kept while off, mDNS | M0 (VM) |

What M1 may still change:

| Item | Default in this file | Changed by |
| --- | --- | --- |
| `proxybindingid` on the links | none (as the stock's 12, K1) | K4: **settled**, none (§11.1) |
| The light as a child with its settings page; `primary` agreeing with the order | as §2.2 | K4: **settled**, as §2.2 (§11.1) |
| `can_reverse` | True | K11: **passed** 2026-10-27, True (§11) |
| Up and Down on Light Top and Bottom | yes, if they have Button Links | K19: Up has one (§11.1), Down open; **settled** 2026-11-04, both have one (§11.1) |
| Find Fans, `Found Fans`, `discovery.lua` | in v1 | K10: **passed**, §11.1; the action removed by #102, the list filled by itself (V30) |
| `GAP_MS`, `RAMP_STEP_MS`, `SETTLE_MS` | 250, 500, 2500 ms | K13 (passed 2026-10-27, §11), K16 (Lua only); `RAMP_STEP_MS` gone since 1.5 (#141) |
| `Fan Automations`' schedule test | a non-empty string | one read-only VM read of `schedule` while the app shows no schedule |
| `Speed LED Colors` and the per-speed colour rows (V27) | in the build since beta.2 (#31), default `Keypad's own` | K6 passed (§11.1); the owner asked for today's keypad to be matched |
| device.lua's bottom light link | lit through inverted colours | K6: keypads take `BUTTON_COLORS`, so this stands |
| The migration's order around the LED workaround | — | K14; [`migration-design.md`](../migration-design.md#8-open-items)'s |


## 17. Open items for the owner

They are [#14](https://github.com/corytron/c4-modernforms-driver/issues/14),
labelled `question`; each default holds until the owner answers, and none
blocks the M3 build.

1. **A colour per speed on the keypad (V27): answered yes, 2026-11-04 (#31).** With V26 alone, a button
   whose double tap sets speed 1 is lit at speed 1 too, but in the colour
   it shows at its single-tap speed: a button on Follow Connection has one
   on colour, the keypad's own (`#8000FF` on the house's speed buttons).
   Today programming paints Low blue at speed 1 and High `#ff6000` at 6
   (§5.4). A colour per speed needs the driver to
   send `BUTTON_COLORS` over the link: the link protocol documents the
   message, and K6 (2026-11-04) shows that the house keypad applies it (red,
   then blue while lit, each with `MATCH_LED_STATE` true). #6 decision 9 with
   FPR §7 item 8 kept it out of v1 unless the owner wants it. The owner asked
   for the keypad to be wired to match today's behaviour, so the rows ship
   (no capability, connection or reboot); the default stays the keypad's
   own colours.
2. **The Fan Cycle link wraps** from 6 to 1 (V11), while the proxy's
   `CYCLE_SPEED_UP` stops at 6 as ECC Q4 recommended: a single Cycle button
   that stopped at 6 would need a second button to go down. Default: wrap.
   Lua only, so cheap to change at any time. **Answered 2026-11-05: stop at
   6**, as the proxy's Cycle does (#77).
3. **Custom icons (V24).** The house's device keeps the icons of the build
   that creates it. Default: Control4's own fan and light icons; a yes
   before the first install adds the driver's own. **Answered 2026-11-05:
   yes**, drawn after the owner's pictures of a fan and a light (#78); the
   house's device, created by beta.1, is expected to keep Control4's.

