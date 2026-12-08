# v1 contract: the Modern Forms Fan driver

> **Status (2026-12-08, #262).** This is the current contract of the driver 1.0 was built from: one driver with a fan proxy (six speeds) and a `light_v2` proxy, Gen 1 to 3 fans, minimum OS 3.3.0, the transport, the state model, the report rules and the driver's own Button Links. Later releases changed or added: 1.1 Fan Cycle stops at 6 (V11), own icons (V24); 1.2 the driver finds fans by itself, Find Fans gone (V30), Breeze (V31); 1.3 fan mode or Breeze mode, the Breeze fan (V32); 1.4 Breeze on the keypad LEDs ([`breeze-leds-design.md`](breeze-leds-design.md)); 1.5 light fades ([`light-fades-design.md`](light-fades-design.md), V14, V19, section 4.7); 1.6 the speed chase ([`speed-leds-design.md`](speed-leds-design.md)); 1.7 LED rows only while a speed link is bound ([`keypad-leds-visibility-design.md`](keypad-leds-visibility-design.md)); 1.8 `Light Min On (%)` ([`min-on-design.md`](min-on-design.md)); 1.11 the LED animations pause while the fan's room is dark ([`room-dark-pause-design.md`](room-dark-pause-design.md); the 1.9 and 1.10 ambient pause is withdrawn, [`ambient-pause-design.md`](ambient-pause-design.md)). The property list of section 2.5, Last Action (7.2), the modules (9.1) and the dev commands (12) are therefore longer today: `driver.xml`, `fan/texts.lua` and [`dev-loop.md`](dev-loop.md) hold the current ones; [`status.md`](status.md) says what runs on the house.
>
> **Since 1.10 (#214).** Every request names `Accept-Encoding: identity` (`wire.HEADERS`); a body over 16 KB (`wire.MAX_BODY_BYTES`) or nested deeper than 8 (`wire.MAX_DEPTH`) is `json`, refused before decoding; the transport aborts an answer over 16 KB or with a `Content-Encoding` other than identity and never follows a 3xx (sections 3.1 to 3.3, 9.12 in the archive); Composer's actions reach `dispatch.actions` only as `LUA_ACTION`, a bare command of the same name never runs an action, and every action and command waits for late init (9.1). No authentication is implied. See [`SECURITY.md`](../SECURITY.md#security-review-2026-11-13-214).

**History moved out (#262).** Decision basis and marks, the original header, the hardware checks before the first install (section 11, K1 to K18 and what the probe showed), the M3 build split, the open items of M0/M1, the as-built notes and the dev-loop and manual sections are in [`archive/v1-design-history.md`](archive/v1-design-history.md); their headings below point there. Section 7.2 (Last Action texts) and 9.13 to 9.15 are owned by `fan/texts.lua` and the feature contracts.

Status: contract (2026-10-27, #12), from the owner's decisions in [#6](https://github.com/corytron/c4-modernforms-driver/issues/6) (every recommended default). Where it is silent, the research decides: [`modernforms-api-research.md`](modernforms-api-research.md) (MFR), [`fan-proxy-research.md`](fan-proxy-research.md) (FPR), [`light-structure-research.md`](light-structure-research.md) (LSR), [`edge-cases-modernforms.md`](edge-cases-modernforms.md) (ECM), [`edge-cases-control4.md`](edge-cases-control4.md) (ECC). Where they disagree with this file, this file wins. Feature contracts: names [`fan-name-design.md`](fan-name-design.md) (V28), address follow [`address-follow-design.md`](address-follow-design.md) (V29), discovery [`auto-discovery-design.md`](auto-discovery-design.md) (V30), Breeze [`breeze-design.md`](breeze-design.md) (V31, V32), the house cutover [`migration-design.md`](migration-design.md#3-phases) (V16).

**Status key** ([`design.md`](design.md) "Method"): **VERIFIED** names its primary source; **ASSUMED** names the check of the archive's section 11 that settles it. SDK files are paraphrased, never quoted; WAC's documents are never copied (V15). Placeholders only ([`scaffold-design.md`](scaffold-design.md) section 2): fan `10.0.2.151` (a second fan `10.0.2.152`), MAC `00:00:5e:00:53:01`, client id `MF_00005E005301`, "Example Room".

| Key | Where (below `~/c4-tools/reference/`, each `source/includes/`) |
| --- | --- |
| API | `docs-driverworks-api` |
| FUND | `docs-driverworks-fundamentals` |
| XML | `docs-driverworks-xml` |
| FAN | `docs-driverworks-proxyprotocol-fan` |
| LV2 | `docs-driverworks-proxyprotocol-lightv2` (notifications under `35_Light_v2_protocol_notifications.5_Light_v2_protocol_notifications/`, written `35/`) |
| KP | `docs-driverworks-proxyprotocol-keypad` |
| PP | `docs-driverworks-proxyprotocol` |
| HUE | the owner's Hue project (`~/projects/c4-hue-driver`, read-only): measurements on this house, OS 3.4.2 / 3.4.3 |
| M0 | the read-only checks of 2026-10-27 in #11 (the house fan: Gen 3, six speeds, dimmable light kit; the stock driver's package and the keypad); details in the archive |

## 1. Decision index

Decisions V1 to V32; each row is the current decision (long ones shortened with a pointer). Basis and marks per decision: [archive](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks).

| # | Decision |
| --- | --- |
| V1 | **One driver** `src/modernforms_fan/` → `modernforms_fan.c4z`, Composer name "Modern Forms Fan", with two proxies: the fan proxy on binding 5001, **declared first and `primary`**, and a `light_v2` proxy on 5002. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V2 | **The driver's own Button Links**: light Top/Bottom/Toggle on 200–202, fan Off 300, Speed 1–6 on 301–306, Toggle 307, Cycle 308. Each takes `DO_PUSH`/`DO_CLICK`/`DO_RELEASE` and sends `MATCH_LED_STATE`. `proxy_fan_speed_connections` is **not** declared; K5 records how it behaves for a later version. Ids 203–209 and 309–319 stay free for later links (connections can only ever be added). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V3 | **Minimum OS 3.3.0** in `driver.xml`, and a run-time check of `C4:GetVersionInfo()`: on an older controller the Status says so and the driver runs on. |
| V4 | **Gen 1–3 fans with six speeds** (`POST /mf`). A Gen 4 fan (HTTP 404 on `/mf`, then `fan_g4` from `/device`) is refused with a Status and never sent a command. |
| V5 | **Adding a fan**: the owner types `Fan Address`; the driver pins the fan's identity (client id and station MAC) at first contact; a different fan at that address gets nothing until **Use Selected Fan** accepts it; a new address of the pinned fan is followed when the owner types it or picks it, and, **since #39 (2026-11-04), by itself** when the pinned fan's own multicast DNS answer names it and one read-only read there shows the pinned fan (V29); another fan is never taken by itself; no subnet scan, ever. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V5a | **mDNS from a driver, verified in part.** Documented: a dynamic network binding (`C4:CreateNetworkConnection`, API `32_serial_network_device/_1-CreateNetworkConnection.md`, from 1.6.0, needing no XML connection), `C4:NetConnect` with the IP type `UDP` or `MULTICAST` (`_23-NetConnect.md`), `C4:NetPortOptions` with `MIRROR_UDP_PORT` (`_25-NetPortOptions.md`), `C4:SendToNetwork` (`_20-SendToNetwork.md`) and `ReceivedFromNetwork` (`_15-ReceivedFromNetwork.md`; its sender parameter only from 4.0.0). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V6 | **Transport**: `C4:url():Post()` to `http://<address>/mf`, one request in flight per device, commands before reads, 250 ms between the end of one request and the start of the next. Every body is built from an allow-list; a received shadow is never sent back. |
| V7 | **Polling**: every `Poll Interval (s)` while idle (10 to 120, default 15), every 2 s for 20 s after any change, backing off 10, 20, 40, then 60 s on failures; offline after 3 failures in a row. |
| V8 | **State model**: per field a confirmed value, an in-flight value and a wanted ("dirty") value; the shown state is wanted over in flight over confirmed. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V9 | **Report rules R1–R9** of ECC §5.1, unchanged: one notification per real change, never older after newer, confirmed values only, no `ON`/`OFF` notifications to the fan proxy. |
| V10 | **Keypad LEDs show the pressed target at once** (`MATCH_LED_STATE` fires no programming) and are corrected when the fan answers otherwise or the request fails. |
| V11 | **ON and Toggle turn the fan on at the preset speed**: 3, changed with Designate Preset and persisted. ON on a running fan changes nothing. The proxy's `CYCLE_SPEED_UP`/`DOWN` step from the shown speed and stop at 6 and at 1, never off; the **Fan Cycle** link steps up and stops at 6 too (the owner's answer, 2026-11-05, #14 item 2, #77; it wrapped 6 → 1 until 1.0). |
| V12 | **Double taps stay keypad programming** on the button's own events; a fan link acts on every push. No per-button tap, double-tap or colour machine in v1. A button whose double tap sets another speed still lights at that speed: V26. |
| V13 | **Fan offline** (power cut at the wall, Wi-Fi gone, a stuck module): keep the last state marked not current, the `Online` variable 0, **Fan Offline** once; when it answers again, report what the fan says, **Fan Online** once, and re-send nothing. A command while offline is tried once and dropped. |
| V14 | **The light turns on at Default On Brightness** (top tap, Toggle from off, `ON`, a Navigator's on). No fades: every target is one level sent at once; a hold steps the level at most every 500 ms. "On at a new level" is the level first, then `lightOn`, never one body. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V15 | **WAC's API License Agreement is not entered.** Every field the driver reads or writes is verified by `aiomodernforms` / Home Assistant code (as MFR cites it) or by M0; WAC's documents are at most corroboration and nothing of them is copied. |
| V16 | **Migration**: a house moves from the stock driver by hand, the new device beside the stock one until the stock device is deleted (the manual's "Moving from the stock WAC driver", §14); `<replaces>` is never declared. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V17 | **1.0 codename "Arrakis"** (in `.github/codenames.json`); every 1.0 build and beta keeps it. |
| V18 | **Direction**: `can_reverse` True and `SET_DIRECTION`/`TOGGLE_DIRECTION` written as `fanDirection`, **if** K11 shows the house fan stays on Wi-Fi after a direction write; otherwise `can_reverse` False and the direction is shown only. Settled before the first install (a static capability). |
| V19 | **Light capabilities**: as the Hue Light, minus colour, with `click_rates` False (taps are immediate, as V14 needs) and `reduced_als_support` True (the light may join Advanced Lighting Scenes; a static choice that is free to keep and costs a reboot to add later). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V20 | **Private fields** (`owner`, `federatedIdentity`, `deviceName`, `SSID`, `BSSID`, `timezone`, the `schedule` blob) are dropped on receipt: never stored, shown or logged. The client id and MAC are stored, shown in Composer rows only, and appear in log lines only as their last four hex digits. Unlike the stock driver, whose rows show Owner (an e-mail), Federated Identity and Device Name (K3). |
| V21 | **Persistence**: the identity, the fan's model and firmware, the last online flag and the preset speed with `C4:PersistSetValue`; the fan's state is not persisted. The `Fan ID` row doubles as the identity's copy in the project file. |
| V22 | **The fan's own automations are shown, not fought**: `Fan Automations` lists a schedule, away mode, adaptive learning and running sleep timers; `Last Change By` names who changed the fan when it was not Control4 (Gen 3 `userData`); **Turn Off Away Mode** and **Turn Off Adaptive Learning** are offered as clicks. Schedules and timers are not cleared in v1. |
| V23 | **Reboot Fan** action (`{"reboot":true}`), a click only, never automatic; up to 2 minutes of silence afterwards counts as rebooting, not offline. Not a programming command (every command is forever once released). |
| V24 | **No custom icons in v1**: the two proxies show Control4's own fan and light icons, which a device keeps for good from its creation. An owner who wants custom icons says so before the first install. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V25 | **Programming surface**: events 1 Fan Offline and 2 Fan Online (3 reserved for a later "Changed Outside Control4"); one variable, `Online`; one conditional, `BOOL_ONLINE`; no programming commands of the driver's own. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V26 | **A speed link can light at one more speed.** Each of the six speed links has a setting, `Speed N Link Also Lit At` ("No other speed" by default, or one of the six speeds): the link's LED is then lit while the fan runs at its own speed *or* at that one. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V27 | **A colour per speed only if the keypad takes colours over the link and the owner wants them.** The link protocol has the driver's `BUTTON_COLORS` notification (on and off colour, 6-digit hex) and the keypad's `REQUEST_BUTTON_COLORS` asking for it (KP `62/_1`, VERIFIED-doc), and `common/device.lua` already sends it on the light links. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V28 | **The fan's product name, and naming the two items after it** (#37, 2026-11-04; the contract is [`fan-name-design.md`](fan-name-design.md#1-decisions), N1 to N9). The name is looked up by the exact `fanType` in a table shipped with the driver (`fan/names.lua`: no prefix, family or fuzzy match, no guess; an unknown model has no name) and shown in `Fan Model` (§7.3). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V29 | **Following the pinned fan to a new address by itself** (#39, 2026-11-04; the contract is [`address-follow-design.md`](address-follow-design.md#1-decisions), F1 to F9). The device is pinned to a fan, not an address. [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V30 | **Finding fans by itself; the Find Fans action removed** (#102, 2026-11-07; the contract is [`auto-discovery-design.md`](auto-discovery-design.md#1-decisions), AD1 to AD10). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V31 | **Breeze in Control4, and a companion switch for the Navigators** (#111, 2026-11-07; the contract is [`breeze-design.md`](breeze-design.md#1-decisions), BZ1 to BZ12). "Breeze blows" means the fan reports `wind` true **and** `fanOn` true; that one value drives the read-only variable `Breeze` (order 2, after `Online`, seeded from the new persisted `mf_breeze`, §8), the events Breeze Started (4) and Breeze Stopped (5), the conditional `BOOL_BREEZE` "Breeze is on" (id 1), the LED of the new link 311 Fan Breeze (§5.1) and the companion's tile; `Status` keeps the raw flag (S5: ` Breeze 2`, ` Breeze set`). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |
| V32 | **Fan mode and Breeze mode, never both; the Breeze fan** (#121, 2026-11-07; the contract is [`breeze-design.md`](breeze-design.md#11-13-ornithopter-fan-mode-breeze-mode-and-the-breeze-fan-121) section 11, BF-D1 to BF-D15; the cases are [`edge-cases-breeze-fan.md`](edge-cases-breeze-fan.md), BF1 to BF106). [Full text and basis in the archive.](archive/v1-design-history.md#decisions-v1-to-v32-with-basis-and-marks) |

## 2. Structure and `driver.xml`

The coordinator writes `src/modernforms_fan/driver.xml` from this section.
Everything static here (proxies, capabilities, connection definitions) is
fixed by the first install on the house: a later change to a capability
costs the owner a controller reboot, and a proxy or connection can never be
removed or redefined (FUND
`14_updating_released_drivers/_2-DRIVERUPDATECONSIDERATIONS.md`; ECC F1,
F2, F26).

### 2.1 Header

- Kept from the scaffold: `copyright`, `creator`, `manufacturer` "Modern
  Forms", `name` "Modern Forms Fan", `model` "Modern Forms Fan (local
  API)", `control` `lua_gen`, `controlmethod` IP, `driver` DriverWorks,
  `<script jit="1" file="driver.lua"/>` (never changed: ECC D6),
  `<documentation file="www/documentation.html"/>`.
- `<combo>true</combo>` and the scaffold's self-proxy go: the driver now
  has real proxies.
- `<minimum_os_version>3.3.0</minimum_os_version>` (V3), with a comment
  naming the reason (the brightness target API) and that the tag is
  documented only as an auto-update gate.
- No `<small>`/`<large>` and no image attributes on the proxies (V24).
  Since 1.1 (#78) both are declared, for the driver's own icons (V24).
- No `<replaces>`, no `<auto_update>`, no `SINGLETON_ID` (ECC D16, D23, D24).

### 2.2 Proxies

```xml
<proxies>
	<proxy proxybindingid="5001" name="Modern Forms Fan" primary="True">fan</proxy>
	<proxy proxybindingid="5002" name="Modern Forms Fan Light">light_v2</proxy>
</proxies>
```

Since 1.1 (#78) each proxy also carries `image_source="c4z"`,
`small_image` and `large_image` (V24).

The `name` attributes are the default device names (FUND
`8_proxies_and_proxy_types/_2-MODIFYINGTHEDEFAULTNAMINGOFPROXIES.md`). The
proxy type `fan` and its class `FAN` are VERIFIED-house: the stock driver
declares them on this house (K1), as every public fan driver does (FPR
§1.1).

**Which item is the parent.** On the house the first-declared proxy is the
parent item, carries every driver property and action and the
Documentation tab, and the child shows only its own proxy's settings (K2:
the stock driver declares `light_v2` first, on 5000, so "Fan Light" is the
parent and "Fan", with only the proxy's Preset Level, its child). Whether
the `primary` attribute (XML `15_common_xml/_32-proxy.md`, documented by
name only) or the order decides is not known, so the fan is both first and
`primary`. The fan as parent is kept, against the stock's order, because:

- the device is a fan, the driver is "Modern Forms Fan", and its own rows
  (Fan Address, Fan ID, the speed links' settings) are fan rows: on a light
  parent they would sit beside Default On Brightness;
- the split comes out clean: the driver's and the fan's rows on the fan, the
  light_v2 settings page alone on the light (a child showing its proxy's
  settings, as the stock's fan child does; VERIFIED-hardware by K4, 2026-10-27, §11.1);
- the migration renames by role, not by place in the tree
  ([`migration-design.md`](migration-design.md#2-decisions), G14), and the
  family sees Navigator tiles, not Composer's tree.

The cost: the tree is the other way round from the stock device's, which the
Windows session's briefs name item by item anyway.

### 2.3 Capabilities

One flat `<capabilities>` block carries both proxies' names; no name occurs
in both lists (VERIFIED-doc: FAN `43_fan_capabilities/` against LV2
`5_light_v2_capabilities/`), and a driver that mixes them so runs on this
house (VERIFIED-house: the stock driver, K1). `True`/`False` are spelt as in
the stock driver's block and the Hue Light's `driver.xml` (K1; HUE).

| Capability | Value | Proxy | Kind | Source |
| --- | --- | --- | --- | --- |
| `discrete_levels` | 6 | fan | static (FPR §1.2) | FAN `43_fan_capabilities/_3-discretelevels.md`; M0 |
| `speed_names` | `Level 1,Level 2,Level 3,Level 4,Level 5,Level 6`: the stock driver's names (K1), which the house's Navigators and programming show today ("Set speed Level 2" in its scripts), and the proxy's own default for more than five speeds, so nothing the family sees changes; a comma list without spaces, as in the proxy's `GET_SETUP` example | fan | static | FAN `_5-speednames.md`, `41_fan_proxy_commands/_12-GETSETUP.md`; K1 |
| `preset_speed` | 3 (the stock declares 1; its device's Preset Level reads Level 3 on the house, K2) | fan | static; the run-time preset is the driver's (V11) | FAN `_4-presetspeed.md`; #6 decision 8 |
| `can_set_preset` | True | fan | static | FAN `_2-cansetpreset.md` |
| `can_reverse` | True, or False if K11 fails (V18) | fan | static | FAN `_1-canreverse.md` |
| `proxy_fan_speed_connections` | not declared (V2) | fan | — | FAN `_4.5-proxyfanspeedconnections.md` |
| `dimmer`, `set_level`, `ramp_level`, `on_off` | True | light | `dimmer`, `set_level` dynamic; the others deprecated | LV2 `_5-DIMMER.md`, `_2-SETLEVEL.md` |
| `min_max` | False | light | deprecated | HUE `src/hue_light/driver.xml` |
| `click_rates` | False (True since 1.5, #141, V19) | light | static (V19) | LV2 `_11-CLICKRATES.md` |
| `hold_rates` | True | light | static | LV2 `_14-HOLDRATES.md` |
| `hold_rate_min` | 1000 | light | static | LV2 `_15-HOLDRATEMIN.md`; HUE |
| `supports_default_on` | True | light | static, deprecated; the path verified on the house (HUE #59) | LV2 `_32-SUPPORTSDEFAULTON.md` |
| `cold_start` | False | light | dynamic from 3.4.2 | LV2 `_8-COLDSTART.md` |
| `has_leds` | True | light | static | LV2 `_28-HASLEDS.md` |
| `has_button_events` | False | light | static | LV2 `_26-HASBUTTONEVENTS.md` |
| `supports_target` | True | light | dynamic | LV2 `_4-SUPPORTSTARGET.md` |
| `supports_brightness_stop` | True | light | dynamic | LV2 `_29-SUPPORTSBRIGHTNESSSTOP.md` |
| `supports_color`, `supports_color_correlated_temperature` | False | light | dynamic (Gen 1–3 have no colour, MFR §9) | LV2 `_30-SUPPORTSCOLOR.md`, `_31-SUPPORTSCOLORCORRELATEDTEMPERATURE.md` |
| `supports_broadcast_scenes`, `supports_multichannel_scenes`, `advanced_scene_support`, `load_group_support` | False | light | static | HUE |
| `reduced_als_support` | True (V19) | light | static | LV2 `22-REDUCEDALSSUPPORT.md` |
| `hide_proxy_properties`, `hide_proxy_events` | False | light | static on 3.x | LV2 `_38-HIDEPROXYPROPERTIES.md`; HUE #59 |
| `buttons_are_virtual` | True | light | deprecated | HUE |

Not declared: `click_rate_min`/`_max` (declared since 1.5, V19), `supports_color_stop`, any
`brightness_on_mode_*` (never together with `supports_default_on`, LV2
`_32`), the nesting capabilities, `multi_click`, `disable_flash`.

### 2.4 Connections

| Id | `connectionname` | Type | Consumer | Class | `linelevel` | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| 5001 | `FAN` | 2 (proxy) | False | `FAN` (VERIFIED-house, K1) | False | declared first (§2.2) |
| 5002 | `LIGHT` | 2 (proxy) | False | `LIGHT_V2` | False | as the Hue Light |
| 200 | Light Top Button Link | 1 | False | `BUTTON_LINK` | True | `common/device.lua`'s ids |
| 201 | Light Bottom Button Link | 1 | False | `BUTTON_LINK` | True | |
| 202 | Light Toggle Button Link | 1 | False | `BUTTON_LINK` | True | |
| 300 | Fan Off Button Link | 1 | False | `BUTTON_LINK` | True | |
| 301–306 | Fan Speed 1 Button Link … Fan Speed 6 Button Link | 1 | False | `BUTTON_LINK` | True | one per speed |
| 307 | Fan Toggle Button Link | 1 | False | `BUTTON_LINK` | True | |
| 308 | Fan Cycle Button Link | 1 | False | `BUTTON_LINK` | True | |
| 311 | Fan Breeze Button Link | 1 | False | `BUTTON_LINK` | True | since #111 (V31): handled as 307, its LED lit while Breeze blows (§5.1) |
| 400 | Breeze Switch | 1 | False | `MODERNFORMS_BREEZE` | False | since #111 (V31): a provider control binding, not a Button Link; a Breeze switch's consumer binding 1 is bound to it, by Add Breeze Switch or by hand (§9.15); since #121 (V32) the Breeze fan's consumer binding 1, by Add Breeze Fan or by hand, with the name and class unchanged (connections are never redefined) |
| 500 | Ambient Light Level (Follower) | 1 | True | `AMBIENT_LEVEL` | False | 1.9 and 1.10 only (#207): a keypad's Ambient Light Level (Source) bound here ([`ambient-pause-design.md`](ambient-pause-design.md) AP-D1); withdrawn in 1.11 (#233) |

Each link is the Hue Light's pattern (`facing` 6, `audiosource` and
`videosource` False; HUE `src/hue_light/driver.xml`): a provider control
binding in the control range 1–999 (XML `50_connections_xml/_15-id.md`,
`_30-type.md`). **M1?**: whether the light links carry
`proxybindingid="5002"` and the fan links `proxybindingid="5001"` (FUND
`11_connections/_1-OVERVIEW.md` documents the attribute); the default is
**without** it, the pattern verified on the house. **Settled by K4**
(2026-10-27, §11.1): the probe's link 200, declared with
`proxybindingid="5002"`, is listed exactly like 300, declared without it,
under the fan item, so the attribute buys no placement and the default
stands. Composer lists every link under both items in the per-item view, as
it does the stock driver's 12 (K2), which serves the keypad drag of the
migration either way. That a press arrives on each link is still K4's
steps 3 to 5. Reserved, never declared in v1: 203–209 (light),
309 "Fan Cycle Down Button Link", 310 "Fan Direction Button Link", 311–319
(fan; since #111, V31, 311 is declared as Fan Breeze and 312–319 stay
reserved), 6001 (the dynamic network binding of the multicast DNS query,
V5a: Find Fans' until #102, since then the driver's own search's and the
follower's, V29, V30; no XML).

### 2.5 Properties, in this order

| # | Name | Type | Default | Read-only | What it shows ([section 7](#7-texts)) |
| --- | --- | --- | --- | --- | --- |
| 1 | Driver Version | STRING | "" | yes | as the scaffold |
| 2 | Status | STRING | "" | yes | one line, §7.1 |
| 3 | Last Action | STRING | "" | yes | §7.2 |
| 4 | Fan Address | STRING | "" | no | the fan's IPv4 address (V5; the manual recommends a DHCP reservation, no longer requires one); the driver rewrites it when it follows the pinned fan (V29) |
| 5 | Found Fans | DYNAMIC_LIST | "" | no | since #102 filled by the driver itself: a summary first, then the fans every window heard, the follower's included (V30, §7.3); a pick takes the fan at once, except a different fan on a pinned device, which waits for Use Selected Fan (L32). Until #102: filled by Find Fans (V5a), every pick waited for Use Selected Fan, and the follower never wrote it (V29) |
| 6 | Follow Address Changes | LIST: `On`, `Off` | On | no | V29 ([`address-follow-design.md`](address-follow-design.md#1-decisions) F7): On, the pinned fan is followed to a new address it announces itself; Off, the behaviour before #39 (a typed or picked address only). A property addition: no capability, no reboot |
| 7 | Fan ID | STRING | "" | yes | §7.3 |
| 8 | Fan Model | STRING | "" | yes | §7.3 |
| 9 | Firmware | STRING | "" | yes | §7.3 |
| 10 | Last Seen | STRING | "" | yes | §7.3 |
| 11 | Last Change By | STRING | "" | yes | §7.3 |
| 12 | Fan Automations | STRING | "" | yes | §7.3 |
| 13 | Poll Interval (s) | RANGED_INTEGER, 10–120 | 15 | no | V7 |
| 14 | Keypad Links | DYNAMIC_LIST | "" | no (a pick snaps back to the first row) | §7.3 |
| 15–20 | Speed 1 Link Also Lit At … Speed 6 Link Also Lit At | LIST: `No other speed`, `Speed 1` … `Speed 6` | No other speed | no | V26; picking the link's own speed is the same as `No other speed` |
| 21 | Speed LED Colors | LIST: `Keypad's own`, `Per speed` | Keypad's own | no | V27, shipped from beta.2 (#31) |
| 22–27 | Speed 1 LED Color … Speed 6 LED Color | COLOR_SELECTOR | `0,0,255` | no | V27: the on colour a speed link shows while the fan runs at that speed (the value is `r,g,b` in decimal, the driver sends it as 6-digit hex) |
| 28 | Speed LED Off Color | COLOR_SELECTOR | `0,0,0` | no | V27: the off colour sent with them |
| 29 | Debug Mode | LIST Off, On | Off | no | as the scaffold |
| dev | Dev Server | STRING | "" | no | DEV-ONLY block, as the scaffold |
| dev | Dev State | STRING | "" | yes | DEV-ONLY block, [section 12](#12-dev-loop-actions-and-toolsregresssh) |

Types: XML `20_properties/_20-type.md`; DYNAMIC_LIST FUND
`15_composerpro_interface_into_the_sdk/_2-DYNAMICLISTPROPERTIES.md`;
RANGED_INTEGER with `<minimum>`/`<maximum>` (XML `20_properties/_40-minimum.md`,
`_45-maximum.md`); COLOR_SELECTOR, a comma-separated RGB value (FUND
`_5-COLORSELECTOR.md`), sent as 6-digit hex. Every text the driver writes
stays under about 70 characters (Composer clips near 75; ECC F29). A
DYNAMIC_LIST item never contains a comma (the list is one comma-separated
string, `C4:UpdatePropertyList`): a comma in a device name is written as
`‚` (U+201A), as the Hue drivers do. A `Fan
Address` edit reaches the driver only through the row's Set button (ECC
F29). Every property handler also runs in the late-init replay, so the
settings of rows 6, 13 and 15–28 apply from the start.

Rows added since, in `driver.xml`'s order: `Light Min On (%)` after `Poll
Interval (s)` (1.8, #195); after `Speed LED Off Color`, `Breeze LED
Animation`, `Breeze LED Bottom`, `Breeze LED Step (ms)`, `Breeze LED Night
Brightness (%)` (1.4, #137), `Speed LED Animation`, `Speed LED Rest (s)`
(1.6, #159) and `Pause LED Animations Below` (1.9, #207; `Pause LED
Animations` since 1.11, #233). Since 1.7 (#178)
the keypad LED rows (15 to 28 here and the seven LED rows after them, 21 in
all) show only while a button is bound to a fan speed link
([`keypad-leds-visibility-design.md`](keypad-leds-visibility-design.md)).

After every install the Windows session reads back `Driver Version`,
`Debug Mode` (Off), `Poll Interval (s)` and `Status` (starting "Online:"):
the house keys of [`scaffold-design.md`](scaffold-design.md) section 5.
(The brief `tools/deploy.py start` writes asks for every device's `Driver
Version` and `Debug Mode`, any dialog and any `[ERROR]` line; the
coordinator adds other rows to a brief when a release needs them.)

### 2.6 Actions

| `sort_order` | Name (= command) | Behaviour |
| --- | --- | --- |
| 1 | Find Fans: **removed by #102** (V30) | until #102, only with V5a: one mDNS query, 3 s of answers, the list into `Found Fans`; since then the list fills by itself |
| 2 | Use Selected Fan | [section 3.5](#35-first-contact-identity-and-address-changes); when it leaves a fan pinned, also the guarded rename of the two items (V28) |
| 3 | Name Items After Fan | V28 (#37): the forced rename, `fan/rename.lua` ([section 9.13](#913-fannameslua-and-fanrenamelua-v28-37)); the results are L22 to L29 (§7.2) |
| 4 | Reboot Fan | V23, [section 6.4](#64-reboot-fan) |
| 5 | Turn Off Away Mode | V22: `{"awayModeEnabled":false}` |
| 6 | Turn Off Adaptive Learning | V22: `{"adaptiveLearning":false}` |
| 7 | Add Breeze Fan (Add Breeze Switch until #121) | since #111 (V31): adds the companion into the fan item's room and binds it on 400 (§9.15); refused without a pin, without Breeze or with one already bound; the results are L36 to L40 (§7.2). Since #121 (V32) the companion is the Breeze fan (`modernforms_breeze_fan.c4z`), the command `Add_Breeze_Fan`, and a bound 1.2 switch gives L41 (an action name is no programming item, so the rename costs nothing) |

`sort_order` on every action (XML `30_actions/_45-sortorder.md`; without it
Composer lists them in reverse, ECC F29). The numbers stay even without
Find Fans: since #102 (V30) the five remaining actions keep 2 to 6, Use
Selected Fan first. Since #111 (V31) Add Breeze Switch is the sixth, with 7;
since #121 (V32) it is Add Breeze Fan, with the same number.
Each action ends in `Last Action` (§7.2).

### 2.7 Events, variables, conditional

Events (XML `40_events_xml/_15-id.md`, `_30-sortorder.md`; ids fixed
forever, ECC F24):

| Id | Name | Description | `sort_order` | Fires |
| --- | --- | --- | --- | --- |
| 1 | Fan Offline | When NAME stops answering on the network | 1 | once per transition to offline, foreign, Gen 4 or not-a-fan ([section 6](#6-offline-online-rebooting-and-the-wrong-fan)) |
| 2 | Fan Online | When NAME answers on the network again | 2 | once per transition back to online |
| 4 | Breeze Started | When NAME starts blowing a Breeze | 3 | since #111 (V31): once when "Breeze blows" (`wind` and `fanOn`) turns true, whoever caused it; at the first contact after a restart only if it differs from `mf_breeze` |
| 5 | Breeze Stopped | When NAME stops blowing a Breeze | 4 | since #111 (V31): once when it turns false (Breeze off, the fan off, Breeze hardware gone) |

Since #121 (V32) the fan proxy's own events and variables follow fan mode:
when Breeze starts, `CURRENT_SPEED` goes to 0 and the proxy fires turned off
and speed changed; when Breeze ends in fan mode it reports the speed again.
Events 4 and 5 keep their meaning: Breeze mode starts or ends.

Id 3 is reserved for "Changed Outside Control4". `C4:FireEventByID`, never
before late init (API `7_event/_4-FireEventByID.md`). The fan's speed, on,
off and direction events and the light's events are the proxies' own (FAN
`45_fan_events/_1-FANEVENTS.md`; LV2 `25_light_v2_events/_0-HEADER.md`).

Variables, added in `OnDriverInit` in this order and never reordered,
renamed or removed (API `36_variable/_1-AddVariable.md`; ECC F23, F24):

| Order | Name | Type | Read-only | Hidden | Initial value |
| --- | --- | --- | --- | --- | --- |
| 1 | Online | BOOL ("1"/"0") | yes | no | the persisted `mf_online` (`C4:PersistGetValue` may run before late init, API `26.5_persistence/_3-PersistGetValue.md`), else "0" |
| 2 | Breeze | BOOL ("1"/"0") | yes | no | since #111 (V31): the persisted `mf_breeze`, else "0"; added on every device, with or without Breeze, so its number is the same everywhere; "1" while Breeze blows |

Conditional (FUND `10_conditionals/_8-XMLINABOOLEANTYPECONDITIONAL.md`):

```xml
<conditionals>
	<conditional>
		<id>0</id>
		<name>BOOL_ONLINE</name>
		<type>BOOL</type>
		<condition_statement>Fan is online</condition_statement>
		<description>NAME fan is online is STRING</description>
		<true_text>True</true_text>
		<false_text>False</false_text>
	</conditional>
	<!-- since #111 (V31) -->
	<conditional>
		<id>1</id>
		<name>BOOL_BREEZE</name>
		<type>BOOL</type>
		<condition_statement>Breeze is on</condition_statement>
		<description>NAME Breeze is on is STRING</description>
		<true_text>True</true_text>
		<false_text>False</false_text>
	</conditional>
</conditionals>
```

`TestCondition("BOOL_ONLINE", params)` (FUND
`10_conditionals/_4-USINGTHETESTCONDITIONFUNCTION.md`): with `params.VALUE`
"True" or "False" (the text picked) the answer is `online == (VALUE ==
"True")`, inverted for `LOGIC` `NOT_EQUAL`; with no `VALUE` it is `online`
itself. ASSUMED (checked at M4 with one If line): FUND `10/_4` lists an empty
table for BOOL, while the Hue motion driver also reads `VALUE`. Any other
name answers false. Since #111 (V31) `BOOL_BREEZE` answers the same way
from "Breeze blows" (`fan/breeze.lua`'s `test_condition`, §9.15). No
`<commands>` until #111 (V25); since then the four of §2.9.

### 2.8 If the two-proxy probe fails

K2 makes this unlikely: the stock driver's two items work on the house,
and its child item shows its own proxy's settings. If K4 still shows that
the light item gets no settings page, that its links can only appear under
the fan, or that a press on a light link never arrives,
v1 takes LSR's option (b) instead: a second package `src/modernforms_light/`
(a `light_v2` device with links 200–202 and the Hue Light's bridge-binding
machinery, which the port into `common/device.lua` stripped and which comes
back from the Hue repo), created by the fan driver on a click and bound to
it on a control binding. Unchanged: the transport, the model, the fan proxy,
the fan links, every text. Changed: `fan/light.lua` moves into the light
driver and talks to the fan driver by `C4:SendToDevice` messages; this
contract gains a message table. Decided before the first install, since a
device's proxies are fixed at its creation.

### 2.9 Programming commands (V31, #111)

Added by #111 ([`breeze-design.md`](breeze-design.md#7-the-fan-drivers-xml-and-wiring-the-coordinator),
sections 1 and 7) and numbered after 2.8 so that no section moves. The
driver's own commands in Programming (XML `35_commands_xml/`); names, the
parameter and its list are fixed forever once released (ECB BC26):

| `sort_order` | Name | Description | Parameter | Effect (`fan/breeze.lua`, §9.15) |
| --- | --- | --- | --- | --- |
| 0 | Breeze On | Turn Breeze on for NAME | — | `want({ wind = true })`; with the fan shown off, `want({ fan_on = true, speed = preset, wind = true })`: two requests, the fan first. Since #121 (V32): from stopped `want({ wind = true, fan_on = true, speed = <confirmed speed, else preset> })`, the breeze request first |
| 1 | Breeze Off | Turn Breeze off for NAME | — | `want({ wind = false })`. Since #121 (V32): in Breeze mode `want({ fan_on = false, wind = false })`, the fan request first (the motor stops); stopped with a stored `wind`, `want({ wind = false })`; in fan mode nothing |
| 2 | Toggle Breeze | Toggle Breeze for NAME | — | from the shown state: blowing → Breeze Off, anything else → Breeze On (since #121 with their V32 meanings, so in Breeze mode the motor stops) |
| 3 | Set Breeze Strength | Set the Breeze strength of NAME to PARAM1 | `STRENGTH`, LIST `1`, `2`, `3` | `want({ wind_speed = N })`, sent alone; anything else refused (L34) |

`fan/breeze.lua` takes them as `Breeze_On`, `Breeze_Off`, `Toggle_Breeze`
and `Set_Breeze_Strength` from `ExecuteCommand` (breeze-design section 3). A refusal writes Last Action (L33 to L35,
§7.2); success writes nothing, as for every proxy command. The commands are
listed on every device, with or without Breeze (BZ10).

## 3. Transport

### 3.1 Requests

Every request is `POST http://<Fan Address>/mf` (the Gen 4 probe alone posts
to `/device`) with the header `Content-Type: application/json` and nothing
else: Director adds `Host`, `Accept`, `Accept-Encoding` and `Connection:
close` by default and asks drivers not to overwrite them (VERIFIED-doc: API
`37_web_service/_13-urlSetTimeout.md`, usage notes). M0 shows the fan also
honours keep-alive; closing frees its socket at once, which is the research's
choice for a small TCP stack (MFR §8, §10; ASSUMED harmless, K13 times it).
Bodies are built with `string.format`, keys in the order shown, no spaces,
integers with `%d`, literal `true`/`false` (MFR §10; HUE: `C4:JsonEncode`
writes arrays as objects).

| Kind | Body | When | Source |
| --- | --- | --- | --- |
| state | `{"queryDynamicShadowData":1}` | every poll | VERIFIED: M0; AIO (MFR §2.1) |
| info | `{"queryStaticShadowData":1}` | first contact, back online, after a reboot, a new address, every 6 h | VERIFIED: M0 |
| fan on at N | `{"fanOn":true,"fanSpeed":N}`, N 1–6 | `SET_SPEED` N, ON, Toggle, Cycle, a speed link | VERIFIED: HA `fan.py` via AIO `fan()` (MFR §2.3) |
| fan off | `{"fanOn":false}` | `SET_SPEED 0`, OFF, Toggle, the Off link | VERIFIED: AIO |
| direction | `{"fanDirection":"forward"}` or `"reverse"` | V18 only; never in another body | VERIFIED: the field (MFR §2.2); ASSUMED safe (K11) |
| light level | `{"lightBrightness":N}`, N 1–100 | the first step of "on at N", or a new level while on | VERIFIED: AIO `light()` |
| light on | `{"lightOn":true}` | the second step of "on at N" | VERIFIED: AIO |
| light off | `{"lightOn":false}` | a target of 0 | VERIFIED: AIO |
| away mode off | `{"awayModeEnabled":false}` | Turn Off Away Mode only | VERIFIED: AIO `away()` |
| adaptive learning off | `{"adaptiveLearning":false}` | Turn Off Adaptive Learning only | VERIFIED: AIO `adaptive_learning()` |
| breeze (since #111, V31) | `{"wind":true}`, `{"wind":false}`, `{"windSpeed":N}` or `{"wind":true,"windSpeed":N}`, N 1–3 as a number | the Breeze commands (§2.9), a 311 press, the Breeze switch (since #121 the Breeze fan); only while the fan has the `wind` key; Breeze On from off sends the fan body first (since #121, V32: the breeze body first, and `{"wind":false}` also with a fan-mode command while `wind` is shown) | VERIFIED: the fields and bodies (AIO, BRR §1, §4); what the fan does with them ASSUMED (BZ5) |
| reboot | `{"reboot":true}` | Reboot Fan only; no answer expected | VERIFIED: AIO `reboot()` |
| Gen 4 probe | `{"query":true}` to `/device` | once after an HTTP 404 on `/mf` | VERIFIED: AIO `_probe_gen4()` (MFR §1) |

A body never carries `lightOn:true` together with a changed
`lightBrightness` (the flash, MFR §2.3), nor fan and light fields together,
nor any key outside this table (`factoryReset`, `decommission`,
`resetRfPairList`, `rfPairModeActive`, `firmwareUrl`, `schedule`, timers
are never written; `wind` and `windSpeed` were not written until #111, and
since then only in the four breeze bodies, never mixed with another
group's fields, V31).

### 3.2 The call

```lua
C4:url()
	:SetOptions({ timeout = 5, connect_timeout = 3, fail_on_error = false })
	:OnDone(function(transfer, responses, err_code, err_msg) ... end)
	:Post("http://" .. address .. path, body, { ["Content-Type"] = "application/json" })
```

VERIFIED-doc: `C4:url` and `Post` (API `35_url/_0-Header.md`, `_10-Post.md`,
from 3.0.0), the options in seconds and `fail_on_error` false to read an
error's body (`_12-SetOption.md`, `_13-SetOptions.md`), `OnDone` once per
transfer with 0 on success and the responses in order (`_8-OnDone.md`), the
response's `code` (`_9-OnHeaders.md`). The reboot uses `timeout` 3. Never
before `OnDriverLateInit` (FUND `28_api_specific_info/_2-DRIVERINIT.md`),
never from inside `OnHeaders` or `OnBodyChunk` (HUE: fails with curl error
2), so every next request starts from a timer. `Cancel()` is never relied on
(HUE: it does not end an active transfer on 3.4.2). `max_host_connections`
stays at its default of 1 (API `37_web_service/_11-urlSetOption.md`).
Timeouts: ASSUMED from M0 (0.25 to 0.39 s; one 1.36 s connect) and AIO's 5 s.

### 3.3 Answers and errors

| Outcome | Classified as | Effect |
| --- | --- | --- |
| `err_code` 0, `code` 200, the body a JSON object | ok | applied ([section 4](#4-state-model-and-report-rules)) |
| `err_code` ≠ 0, message mentioning a timeout | `timeout` | a failure |
| `err_code` ≠ 0, anything else | `connect` | a failure |
| `code` 404 on `/mf` | `http` 404 | the Gen 4 probe, once per contact (§3.6) |
| any other `code` | `http` | a failure |
| an empty body | `empty` | a failure ("no usable data") |
| not JSON, not an object, or no `clientId` | `json` | a failure ("no usable data") |

`C4:JsonDecode` runs inside `pcall`, and both of its documented failure
forms (a raise, or `nil` and a message) count as `json` (API
`12_json/_3-JsonDecode.md` documents both). Unknown keys are ignored and a
missing key is unknown, never a default (ECM F2, F3; MFR §2.2). Values
outside their range: a `fanSpeed` outside 1–6 is logged once per contact
and clamped; `fanSpeed` 0 with `fanOn` false means "off, speed unknown"; a
`lightBrightness` of 0 while on is reported as 1 (never 0 while on, LV2
`35/_10.2`), logged once.

### 3.4 Polling, backoff and offline

| Constant | Value | Basis |
| --- | --- | --- |
| `POLL_DEFAULT_S` | 15 (`Poll Interval (s)`, 10 to 120) | #6 decision 6; HA (MFR §5); never below 10 (MFR §11 row 7) |
| `FAST_POLL_MS`, `FAST_WINDOW_MS` | 2000 for 20000 | #6 decision 6 |
| `GAP_MS` | 250 | MFR §11 row 3; ASSUMED (K13) |
| `SETTLE_MS` | 2500 | MFR §6 item 3; ASSUMED (K16) |
| `BACKOFF_S` | 10, 20, 40, then 60 | ECM P1 |
| `OFFLINE_AFTER` | 3 failures in a row | #6 decision 10; ECM P1 |
| `IDENTITY_POLL_S` | 60 while foreign, Gen 4 or not a fan | ECM N3 |
| `REBOOT_WINDOW_S`, `REBOOT_POLL_S` | 120, 10 | ECM P6 |
| `INFO_REFRESH_S` | 21600 | ECM F1 (a firmware update between polls) |
| `RAMP_STEP_MS` | 500 (gone since 1.5, #141: holds run on the fade engine, [`light-fades-design.md`](light-fades-design.md) LF-D1) | ECM S4 |

The poll is one one-shot timer, re-armed after every answer or failure, so
polls never overlap (Director skips a busy repeating timer, API
`34_timer/_1-SetTimer.md`; MFR §10):

- after a success: in 2 s while inside the fast window, else in `Poll
  Interval (s)`; a command's answer counts as a poll;
- the fast window (20 s) opens after a command's answer, after a read that
  saw a change Control4 did not make, and on coming back online;
- after the k-th failure in a row: in `BACKOFF_S[k]`; the third makes the
  fan offline ([section 6](#6-offline-online-rebooting-and-the-wrong-fan));
  the first success ends the streak;
- while foreign, Gen 4 or not a fan: every 60 s, the identity read again;
- while rebooting: every 10 s for at most 120 s.

### 3.5 First contact, identity and address changes

The identity is the station MAC as 12 uppercase hex digits plus the client
id as the fan sends it (`MF_` or `WAC_` and 12 hex digits); the dynamic
shadow is checked by its `clientId`, the static shadow by both (ECM N9;
VERIFIED: `clientId` in both answers, M0). A **contact** is an info read
followed by a state read; it runs at start, after an address change, when
the fan answers after a failure streak, and after a reboot. Commands
wanted meanwhile wait for the contact's identity check, and are dropped
(logged) if it fails.

| Situation at the contact | Result |
| --- | --- |
| no identity pinned yet | the fan is learned and pinned (#6 decision 5); `Last Action` L1 |
| the pinned fan, at the address it answered at before | normal |
| the pinned fan at an address the owner typed or picked | followed; the identity's address updated; L2 |
| the pinned fan at an address its own multicast DNS answer named, after the follower's read (V29) | followed by itself; the identity's address updated, `Fan Address` rewritten by the driver; L30 |
| another Modern Forms fan | **foreign**: nothing sent, every command refused, the last state kept, Status S11; read again every 60 s, since the right fan may come back (ECM N3) |
| HTTP 404, then `fan_g4` from `/device` | **Gen 4**: S12, nothing sent (V4) |
| HTTP 404, then anything else; or an answer that is not a fan's, repeatedly | **not a fan**: S13 |
| no answer | the failure streak of §3.4 |

**`Fan Address` edited** (after late init): trimmed; empty stops every
request and every follower window, and since #102 every search window
(V30) (phase unset, S2, or S1 while the search cannot send; the pin kept, so typing
the old address back resumes; the driver never fills the row, V29); not a
dotted IPv4 address: S3 and nothing sent; otherwise a new epoch and a
contact at the new address. Hostnames are not accepted in v1. A typed
address wins over the follower: after the edit the follower is pending and
stays off until a contact at that address succeeds, except when the typed
address is the pin's (the address the pinned fan was last seen at), which
leaves the follower as it was
([`address-follow-design.md`](address-follow-design.md#1-decisions) F5).
On a new device, typing `Fan Address` is all it takes: the first contact
pins the fan (L1), with no further click; a pick in `Found Fans` took Use
Selected Fan until #102 ([`migration-design.md`](migration-design.md#3-phases),
Phase 1, used both routes), and since then takes the fan at once through
Use Selected Fan's path, except a different fan on a pinned device, which
still waits for the click (V30).

**Use Selected Fan** (a click): the target is the `Found Fans` pick when
there is one (since #102 the kept pick: a different fan picked on a pinned
device, V30), else `Fan Address`. One info read at the target, nothing else
sent:

| The target answers | Result |
| --- | --- |
| as the pinned fan at the current address | L4 |
| as the pinned fan elsewhere | `Fan Address` set to the target, followed, L2 |
| as another Gen 1–3 fan, or no fan was pinned | **re-pointed**: the new identity pinned, model and firmware replaced, `Fan Address` set, a contact, its state reported as changes; the device, its links and programming stay (ECM H1, ECC D18); L3 |
| not at all | L5, nothing changes |
| as Gen 4 or not as a fan | L6, nothing changes |
| (no pick and no address) | L7 |
| (a pick, and the fan answering there has another MAC than the pick's) | L21, nothing changes |

The pick is cleared after any outcome (since #102 the row then shows its
summary again, and L5 or L21 pokes one search, V30). Matching by name, model or address,
adopting another fan by itself and scanning the subnet are forbidden (ECM
N1, N3; ECC D18). Following the **pinned** fan by itself is V29's: only to
an address its own multicast DNS answer names (private or link-local, port
80, the pinned MAC in the TXT record), and only after one read-only info
read there returns the pin's client id and MAC
([`address-follow-design.md`](address-follow-design.md#1-decisions) F1,
F4, F8). The follower's read is Use Selected Fan's read restricted to the
pinned fan (`m:follow`, §9.5): it never re-points, and a click's read takes
its place.

After L2, L3 or L4 (the fan is pinned) the click starts the guarded rename of
V28 from a timer, never inside its own callback, and about 2 s later writes
the same line again with a suffix (§7.2). After L1 (the first contact from a
typed `Fan Address`) and after L2 written by a typed new address (also the
first contact's) nothing is renamed.

### 3.6 Gen 4 and not a fan

After an HTTP 404 on `/mf`, one `POST /device` `{"query":true}` (read-only)
per contact: a JSON object whose `systemType` contains `fan_g4` is a Gen 4
fan, anything else is not a fan (VERIFIED: AIO `const.py`, `gen4.py`, MFR
§1; HA's tests mock the 404). Afterwards `/mf` is read every 60 s and the
verdict kept without probing again. Nothing else is ever sent there.

### 3.7 Logging and private data

- Never stored, shown or logged: `owner`, `federatedIdentity`, `deviceName`,
  `SSID`, `BSSID`, `timezone`, `certificateId`, the `schedule` blob, a raw
  answer. The parser copies only the fields of §4.1 and the info fields of
  §9.3 (`wire.info`) and drops the rest on receipt (V20; ECM rule 8, V6).
- The client id and MAC are written to `Fan ID`, `Status` and `Last Action`
  (the owner's own Composer) and to the log only as `...5301`, their last
  four hex digits. The address may be logged (it is needed to diagnose; the
  GitHub tooling and gitleaks refuse it on the way out).
- With `Debug Mode` On: one line per request and per answer, normalized:
  `-> fan #41 command {"fanOn":true,"fanSpeed":3}`,
  `<- fan #41 200 in 0.31 s: fan on/3 forward, light off/100`,
  `<- fan #42 info: Gen 3, firmware 02.00.0052, light kit yes, id ...5301`,
  `-> fan proxy CURRENT_SPEED 3`, `-> link 303 MATCH_LED_STATE true`.
- Without it: warnings and errors only, among them `fan #43 failed:
  timeout after 5.0 s (1 in a row)`, `Fan offline: 3 failures since 14:02`,
  `Fan online again after 3 min`, `Another fan (...5302) answers at
  10.0.2.151`, `The fan did not take speed 3 (reports 2)`, `Fan not
  answering: speed 3 not sent` (ECM P8, S9).
- A dev build installs a log redactor (`devloop.set_redactor`, owned by
  `fan/devcmds.lua`) that withholds any line containing one of the private
  key names in quotes and replaces the pinned client id and MAC by
  `<client-id>` and `<mac>`. The dev loop's property reports carry
  `Fan Address` and `Fan ID` to the VM; nothing of them goes to GitHub
  unreplaced ([`dev-loop.md`](dev-loop.md)).

## 4. State model and report rules

### 4.1 Fields, groups, the four values

| Field | From the fan | Group | Proxy value |
| --- | --- | --- | --- |
| `fan_on` | `fanOn` | fan | `CURRENT_SPEED` = `speed` when on, 0 when off (since #121, V32: 0 also while `wind` is true, Breeze mode) |
| `speed` | `fanSpeed` 1–6 | fan | |
| `direction` | `fanDirection` "forward"/"reverse" | direction | `DIRECTION` FORWARD/REVERSE |
| `light_on` | `lightOn` | light | `LIGHT_BRIGHTNESS_CHANGED` = `level` when on, 0 when off |
| `level` | `lightBrightness` 1–100 (kept while off, M0) | light | |
| `wind` | `wind` (boolean; since #111, V31) | breeze | none on the proxies: "Breeze blows" (`wind` and `fan_on`) drives the `Breeze` variable, the events, link 311's LED and the companion's tile; since #121 (V32) it also zeroes the main `CURRENT_SPEED` and darkens links 300 to 308 |
| `wind_speed` | `windSpeed` 1–3 (since #111) | breeze | `Status` only (S5); since #121 (V32) also the Breeze fan's `CURRENT_SPEED` in Breeze mode, through `MF_BREEZE_STATE`'s `STRENGTH` |
| read only | `awayModeEnabled`, `adaptiveLearning`, `schedule` (as set/empty), `fanTimer`/`lightTimer` (Gen 3, seconds left), `fanSleepTimer`/`lightSleepTimer` (Gen 1/2), `userData` (Gen 3), `clientId`; `wind` and `windSpeed` until #111 | — | rows only (V22) |

Per field the model keeps: **confirmed** (the last value the fan reported,
nil while unknown), **in flight** (the value in the request now on the
wire), **wanted** (dirty: asked for, not yet sent) and **told** (per
group, the value last reported to the proxies). **Shown** = wanted, else in
flight, else confirmed: what LEDs and Toggle/Cycle work from. A group is
**busy** while one of its fields is wanted or in flight.

Generation: `fanTimer` or `lightTimer` in the dynamic shadow → "3";
`fanSleepTimer` or `lightSleepTimer` → "1/2"; else unknown (VERIFIED: AIO
`_infer_generation()`, MFR §1). Breeze: the `wind` key exists; since #111
the group `breeze` is accepted only then (`want` refuses it with
`no_breeze`, and a strength outside 1 to 3 with `breeze_range`, V31).
Light kit:
`lightType` not empty (VERIFIED: HA `light.py`, MFR §2.4); without one the
light fields are ignored and the light is "not present" (ECM H4).

### 4.2 Sequence numbers and epochs

Every request gets `seq` (one counter for the device's life) and the current
`epoch` (bumped by an address change, Use Selected Fan, `Fan Address`
cleared, and `OnDriverDestroyed`). An answer whose epoch is not current, or
whose seq is not the one in flight, is dropped unread: the late answer of an
abandoned request never becomes state (ECM P9; ECC R2). With one request in
flight, answers cannot cross; the numbers make that checkable and survive an
address change in mid-flight.

### 4.3 What goes next

When the transport is idle (after the gap), the model sends, in this order:

1. the contact's info read, then its state read, while a contact is due;
2. a command, one group per request, groups in the order fan, direction,
   light, each from its wanted fields:
   - fan: wanted on at N → `{"fanOn":true,"fanSpeed":N}`; wanted off →
     `{"fanOn":false}`;
   - direction: `{"fanDirection":...}`;
   - breeze (since #111, V31): `{"wind":...}`, `{"windSpeed":N}` or both,
     always after the fan group, so Breeze On from off is the fan's body,
     then `{"wind":true}` 250 ms after its answer. **Since #121 (V32,
     BF-D6, BF-D13):** when one want holds fan and breeze fields, the fan
     group goes first only with `fan_on = false` (stop, then clear `wind`);
     otherwise the breeze group goes first (set or clear the mode, then
     start or change the speed); the second request only after the first
     is answered with success, a new want re-plans the pair, and a read
     between the two is held;
   - light: wanted off → `{"lightOn":false}`. Wanted on at N: if the
     light shows on, `{"lightBrightness":N}`; if it shows off,
     `{"lightBrightness":N}` first, unless N is already its kept level or a
     level of this turn-on has already been answered, and then
     `{"lightOn":true}` (V14). A light target is done when an answer shows
     it, or once its `{"lightOn":true}` has been answered: at most two
     requests, also when the confirmed state was stale or a hold keeps
     changing the wanted level (a newer level then follows as a plain level
     change);
3. the due read: info when `INFO_REFRESH_S` has passed, else state;
4. nothing.

Every wanted field is sent even when it equals the confirmed value (a
confirmed state can be up to one poll old). A wanted field equal to the
value its in-flight request carries is cleared when that answer confirms it
(a repeated press costs nothing). A target is done once its request (for
the light, its requests) has been answered, whatever the answer shows: a
difference left is logged once and never retried (ECM S9), so no loop can
form.

### 4.4 Applying an answer

- **A command's answer** is the full new shadow (VERIFIED: AIO `request()`
  takes every answer as the new state, MFR §3; M0 sent no command, so the
  house fan's echo is first seen in K11 and K12): every field becomes
  confirmed; the fields it set start
  a 2.5 s settle window holding the answer's values. A sent field the answer
  does not show is logged once and the answer wins (ECM S9).
- **A read's answer**: each field becomes confirmed, except a field inside
  its settle window whose value contradicts the command's answer: that value
  is **held**, and believed only when the next read agrees (the fast window
  brings it 2 s later); if the next read agrees with the command instead,
  the held value is dropped, logged at debug. After the window, one read is
  enough (MFR §6 item 3; ECC R3).
- **A failure** drops what was in flight; wanted fields stay for the next
  turn (each Control4 command is tried once, ECM P8). The shown state falls
  back, so LEDs revert at once (V10, ECC C13).

### 4.5 Settled reports (R1–R9)

After each answer or failure the model compares, per group that is not
busy, confirmed with told; on a difference it calls `settled(group, why)`
and told becomes confirmed. `why` is "start" (the first contact after late
init: every group once, R6), "command" (the group was in this request),
"outside" (it was not, and no command was wanted: someone else changed the
fan; `outside(...)` also fires) or "online" (the contact after offline, R8).
Separately, a group going from busy to not busy calls `idle(group)`,
whether or not its value changed (the light closes its `CHANGING` there).

| Rule | Where it is kept |
| --- | --- |
| R1 one notification per real change | `settled` only on a difference; `fanproxy` and `light` compare with what they last sent too |
| R2 never older after newer | seq and epoch (§4.2) |
| R3 settle after a command | §4.4 |
| R4 confirmed only | proxies hear `settled`; LEDs hear `shown` |
| R5 bursts coalesce, steps from the target | wanted fields replaced (§4.3); Cycle and Toggle read the shown state; a group is reported only once idle, so a burst's intermediate answers fire nothing |
| R6 start | nothing of the fan's state to the proxies before the first contact; then every group once and the light's `ONLINE_CHANGED` true (`PRESET_SPEED`, the driver's own setting, goes at late init) |
| R7 offline | [section 6](#6-offline-online-rebooting-and-the-wrong-fan); never `CURRENT_SPEED 0` for offline |
| R8 back online | the contact's differences reported with why "online" |
| R9 no `ON`/`OFF` notifications | `fanproxy` sends `CURRENT_SPEED` only (the proxy would assume the preset on `ON`, FAN `42/_4-ON.md`) |

**Since #111 (V31; [`breeze-design.md`](breeze-design.md#1-decisions) BZ8,
BZ9):** the gust guard: while the confirmed `wind` is true, a read whose
only change is `fanSpeed` is not told to the proxy or the links, is not
"outside" and opens no fast window (a debug line); the speed is told again
from the first read after `wind` goes false. A speed Control4 commands
during Breeze is sent and reported from its own answer. And an answer
counts as "command" for every group it changed, not only the group that
was sent, so a Breeze command that starts the fan or turns it forward is
not "outside". Since #121 (V32) the main tile shows 0 for all of Breeze
mode, so gusts never reach it; the guard stays for "outside", `Last Change
By` and the fast window.

### 4.6 The fan: commands and intents

`fan/fanproxy.lua` handles the fan proxy's commands on 5001 (FAN
`41_fan_proxy_commands/`) and offers the same intents to the links:

| Input | Effect (from the shown state) |
| --- | --- |
| `ON` | off → on at the preset; on → nothing |
| `OFF` | off |
| `TOGGLE` | on → off; off → on at the preset |
| `SET_SPEED {SPEED}` | 0 → off; 1–6 → on at that speed; anything else refused and logged |
| `CYCLE_SPEED_UP` | off → 1; N → N+1; 6 stays 6 (V11) |
| `CYCLE_SPEED_DOWN` | off → nothing; N → N−1; 1 stays 1, never off (V11) |
| `DESIGNATE_PRESET {PRESET}` | 1–6 stored (`mf_preset_speed`), answered with `PRESET_SPEED {SPEED}` (whether the proxy needs it is K8; it is sent anyway); else refused |
| `SET_DIRECTION {DIRECTION}` | FORWARD/REVERSE → `fanDirection` (V18; ignored, logged, when `can_reverse` is False). A parameter of another name holding FORWARD or REVERSE is accepted too (FAN `41/_8` leaves it unnamed; the name `DIRECTION` is Snap One's template's, FPR §1.3) |
| `TOGGLE_DIRECTION` | the other direction (V18) |
| `GET_CURRENT_STATE` | once the state is known: `CURRENT_SPEED`, `DIRECTION` (with `can_reverse`), `PRESET_SPEED`; before that nothing |
| `settled(fan)` | `CURRENT_SPEED {SPEED}` as a number (FAN `42/_1`), NOTIFY on 5001 (API `25_proxy/_6-SendToProxy.md`) |
| `settled(direction)` | `DIRECTION {DIRECTION = "FORWARD"/"REVERSE"}` (with `can_reverse`) |
| late init | `PRESET_SPEED {SPEED}` with the persisted preset, else 3 |

Writes of the proxy's read/write variables (Is On, Current Selected Speed;
FAN `46_fan_variables/_1-FANVARIABLES.md`) are expected to arrive as these
commands (ASSUMED, ECC P5).

**Since #121 (V32):** "on", "off" and the speed in this table are read from
fan mode (`fan/mode.lua`): in Breeze mode the main device is off, so ON and
TOGGLE start fan mode at the preset, CYCLE_SPEED_UP gives 1 and
CYCLE_SPEED_DOWN does nothing; every input that turns the fan on adds
`wind = false` while the shown `wind` is true, and OFF, SET_SPEED 0 and
TOGGLE to off add it too; `settled(fan)` reports `CURRENT_SPEED` 0 in
Breeze mode; `DIRECTION` is held while Breeze blows and told after. A fan
without Breeze is unchanged.

### 4.7 The light

`fan/light.lua` runs the `light_v2` side on 5002 on top of
`common/device.lua` (the press machine, keypad settings, LED colours).

- **Targets.** `SET_BRIGHTNESS_TARGET {LIGHT_BRIGHTNESS_TARGET, RATE}`
  (LV2 `10_light_v2_commands/_1.5-SETBRIGHTNESSTARGET.md`), `SET_LEVEL` and
  `RAMP_TO_LEVEL {LEVEL, TIME}`, `ON` (Default On Brightness), `OFF` (0),
  `TOGGLE` (shown on → 0, off → Default On Brightness) and the taps all end
  in one target: whole percent, 0 means off. The rate is not honoured: the
  light has no fade (MFR §9; ECM S4) and the target is sent at once.
  **Superseded by [`light-fades-design.md`](light-fades-design.md) (#141, 2026-11-09): the rate is now honoured, by a fade engine that steps the level (LF-D1 to LF-D8); a rate of 0 or a fade under about 1 s is still one request (LF-D5). The text above is kept as it was written.**
- **The protocol.** At a target: `LIGHT_BRIGHTNESS_CHANGING {LIGHT_BRIGHTNESS_CURRENT
  = told level (0 when off), LIGHT_BRIGHTNESS_TARGET = target, RATE = 0}`
  and the target wanted; a `CHANGING` is then open. `idle(light)` closes it
  with `LIGHT_BRIGHTNESS_CHANGED {LIGHT_BRIGHTNESS_CURRENT = confirmed}`.
  `settled(light)` while nothing is open sends `CHANGED` (a change made
  elsewhere). A target the model refuses closes at once with the told
  level. Never `LIGHT_LEVEL`, never a `CHANGED` per step (LV2
  `35/_12-LIGHTLEVEL.md`, `35/_10.3-LIGHTBRIGHTNESSCHANGING.md`). That
  `CHANGING` fires no programming is ASSUMED (the light's events follow
  `CHANGED`).
- **Default On Brightness** is device.lua's `preset` setting (default 100),
  set from Composer as `SET_PRESET_LEVEL {LEVEL}` because of
  `supports_default_on` (LV2 `10_light_v2_commands/_6-SET_PRESET_LEVEL.md`;
  VERIFIED-house, HUE #59) and answered with `PRESET_LEVEL` as device.lua
  does. Unlike the Hue Light, whose `ON` goes to 100 %, `ON` here goes to
  Default On Brightness (#6 decision 11).
- **Holds** (device.lua's machine; LSR §1.5): top, or Toggle while off,
  ramps up toward 100; bottom, or Toggle while on, down toward 1; bottom
  while off does nothing; from off the light turns on at 1 % and the ramp
  starts 600 ms later (`dev.dim_after_on`). The ramp sends `CHANGING
  {current, target = 100 or 1, RATE = hold rate × distance / 100}`, then
  every 500 ms wants the linear estimate (one request in flight, latest
  wins); the release freezes it, wants the estimate, and `idle` closes it.
  Hold rates are device.lua's `hold_up`/`hold_down` (default 5000 ms for the
  whole range, VERIFIED-doc LV2 `10/_10-SET_HOLD_RATE_UP.md`). Since 1.5
  (#141) a hold is a fade at the hold rates, not a 500 ms step
  ([`light-fades-design.md`](light-fades-design.md) LF-D19).
- **Advanced Lighting Scenes** (`reduced_als_support`, LV2
  `45_Light_V2_advanced_lighting_scene/_1.3-REDUCEDALSSUPPORT.md`): targets
  as above; `RAMP_SCENE_UP`/`RAMP_SCENE_DOWN {SCENE_ID}` start a ramp as a
  hold does, toward 100 or 1 at the hold rate; `SET_BRIGHTNESS_STOP`,
  `STOP_SCENE_RAMP` and `STOP_RAMP_SCENE` (the docs spell it both ways,
  `_4.2-STOPRAMPSCENE.md`) freeze a running ramp, else do nothing but close
  an open `CHANGING`. That the ramps are delivered is ASSUMED (the Hue Light
  never saw them; LSR §1.3).
- **`SYNCHRONIZE`**: `ONLINE_CHANGED {STATE}` and, once known, `CHANGED`
  (as the Hue Light; ASSUMED undocumented).
- **No light kit**: the light's `ONLINE_CHANGED` false for good, its
  commands refused and logged, `dev.is_on()` nil (its LEDs untouched).

## 5. Links and keypad LEDs

### 5.1 Fan links (300–308)

Each link keeps the time of its last `DO_PUSH`. `DO_PUSH` acts at once (the
SDK advises acting on the press when hold and click mean the same, KP
`62_keypad_button_link_bindings/_1-KEYPADBUTTONLINKBINDINGS.md`). `DO_CLICK`
acts only when no `DO_PUSH` arrived on that link in the last 10 s (a keypad
that sends clicks alone; FPR §7 item 5); `DO_RELEASE` does nothing. There is
no hold and no repeat. A double tap is two pushes and acts twice (V12).
Several keypads on one link share it (ECC C6).

| Link | Fan off | Fan on at N | Offline | Foreign, Gen 4, not a fan, unset, rebooting | LED lit while (shown) |
| --- | --- | --- | --- | --- | --- |
| 300 Fan Off | off (sent, V8) | off | tried once | refused; LED unchanged | fan off |
| 301–306 Fan Speed M | on at M | on at M | tried once | refused | fan on at speed M, or at the speed `Speed M Link Also Lit At` names (V26) |
| 307 Fan Toggle | on at the preset | off | tried once | refused | fan on |
| 308 Fan Cycle | on at 1 | N+1, at 6 nothing (V11, #77) | tried once, from the shown speed | refused | fan on |
| 311 Fan Breeze (since #111, V31) | Breeze On: the fan on at the preset first, then Breeze | blowing (shown): Breeze Off; else Breeze On | tried once | refused (L35) | Breeze blows (shown `wind` and shown `fan_on`); a fan without Breeze refuses the press (L33), the LED dark |

**Since #121 (V32):** "fan on" in this table means fan mode. In Breeze mode
the speed links, 307 and 308 act as from off (on at M, on at the preset, on
at 1) with `wind = false`, and 300 stops the motor and clears `wind`; 300
lights only while the motor is stopped, 301 to 308 only in fan mode, 311 in
Breeze mode. 311 follows V32's Breeze side: off in Breeze mode stops the
motor, on from stopped sends the breeze body first, so a double tap from
fan mode ends stopped (BF90). On a keypad with no button on 311 every fan
LED is dark while Breeze blows (BF93).

"Tried once" is ECM P8: sent as the reachability check, dropped if it
fails, never replayed.

**LEDs.** On every `shown` change, `MATCH_LED_STATE {STATE = true|false}` as
a COMMAND (the default below 1000, API `25_proxy/_6-SendToProxy.md`) goes to
each fan link whose lit state changed; all nine (ten since #111) after the first contact, on
`REQUEST_BUTTON_COLORS` (that link only) and when a keypad is bound to a
link (that link). While the fan state is unknown nothing is sent, except
`STATE` false to a link just bound (ECC C14). While offline the LEDs keep
the last state (ECC Q5). A change of a `Speed M Link Also Lit At` row
re-sends that link's LED.

**Colours.** With `Speed LED Colors` absent or `Keypad's own` (the default),
the fan links send no `BUTTON_COLORS`:
the button shows the on and off colours set on the keypad itself, one pair
per button, so a linked fan button takes its colours from the keypad's own
LED colour settings ([`migration-design.md`](migration-design.md#3-phases),
Phase 5). With V27 and `Per speed`: whenever a speed link becomes lit at
speed s, or is asked with `REQUEST_BUTTON_COLORS` while lit at s,
`BUTTON_COLORS {ON_COLOR = Speed s LED Color, OFF_COLOR = Speed LED Off
Color, CURRENT_COLOR = the colour now meant}` (6-digit hex, the form
`common/device.lua` sends after Snap One's template) goes on that link just
before its `MATCH_LED_STATE`; a dark link and the Off, Toggle and Cycle
links (and Fan Breeze since #111) get none. Whether a keypad takes them is K6. A `SET_BUTTON_COLOR`
arriving on a fan link (KP `62/_1` documents the command without saying who
sends it or what its `BUTTON ID` means there) is logged at debug and
ignored.

### 5.2 Light links (200–202)

`common/device.lua` unchanged in behaviour (LSR §1.6): taps (top → Default
On Brightness, bottom → off, toggle by the shown state), the 400 ms hold,
the 600 ms dim after the turn-on, the 1 s click guard after a hold, the LED
rule (top and toggle lit while on, bottom lit while off through its
inverted default colours), `BUTTON_COLORS`, `BUTTON_INFO` and the colours
from `SET_BUTTON_COLOR` (`has_leds`). `dev.is_on()` returns the light's
shown on state, so its LEDs, too, show the target at once (V10). Offline,
foreign and the rest: as the fan links' columns. A linked light button shows
the colours of the light's settings page if K6 finds that keypads take
`BUTTON_COLORS` over a link, else the keypad's own; the migration's Phase 5
sets them by K6's answer. In the second case device.lua's bottom link, which
counts on its inverted default colours to be lit while the light is off,
would be lit while it is on: device.lua then sends the bottom link the
inverted state instead (Lua only, the common agent's, if K6 says so).

### 5.3 Bindings and Keypad Links

`OnBindingChanged(id, class, bound, other_device, other_binding)` (API
`9_helper/_12-OnBindingChanged.md`; it arrives for control bindings such as
these) is wrapped by `dev.binding_changed`, so calls before late init wait
for it (as the Hue drivers). For 200–202 it calls `dev.update_leds(true)`,
for 300–308 the link's LED; for all twelve the `Keypad Links` bookkeeping.
Since #111 (V31) 311 is handled as 300–308 (thirteen links in the
bookkeeping), and binding 400 goes to `fan/breeze.lua` instead (§9.15).
At late init each link is read with `C4:GetBoundConsumerDevices(C4:GetDeviceID(),
id)` (API `32_serial_network_device/_3-GetBoundConsumerDevices.md`); a link
answering nil is read once more 5 s later (one nil is "unknown", ECC C15).
The table lists keypads, not buttons, and may lag behind an event, so the
bookkeeping counts each keypad's buttons per link from the events (#92): an
unbind takes a keypad off a link only with its last known button; a keypad
known only from the table (one button, which unknown) stays on an unbind and
the link is read again 3 s later (`links.REREAD_MS`), the table believed
then; a keypad an event bound stays while the table lags, until its unbind.
Since 1.7 (#185) that re-read counts Director's nil as unknown once and as
nothing bound the second time, so an unbound keypad leaves `Keypad Links`
([`keypad-leds-visibility-design.md`](keypad-leds-visibility-design.md)
KL-D11).
Names come from `C4:GetDeviceDisplayName` (API `32/_6`). Binding a link
turns the button's LED Behavior to Follow Connection by itself and
disconnecting does not turn it back (VERIFIED-house, HUE
`docs/composer-remote.md` "Learned 2026-10-27"); the driver never touches
a keypad's settings (ECC C4).

### 5.4 The house keypad

M0 (K3, #11): one keypad on a dimmer in the fan's room, seven buttons, all
in use, so none is spare; no Connections link reaches the fan today. Each
speed script lights its own button and darkens the others, and the timer
"Fan LED Settle" repaints all five after every "Fan Speed Changed": the
workaround the migration removes. The cutover binds them as below
([`migration-design.md`](migration-design.md#1-what-the-migration-replaces)
keeps the record and [its phases](migration-design.md#3-phases) the order):

| Button | Today | Its link | `Also Lit At` | Double Tap afterwards | Its LED afterwards |
| --- | --- | --- | --- | --- | --- |
| Low | Single Tap speed 2; Double Tap speed 1 and the LED blue | Fan Speed 2 (302) | `Speed 1` (V26) | the keypad's programming: the new fan to Level 1 (V12) | lit at speeds 2 and 1, in its own `#8000FF`, or blue at 1 with `Per speed` (V27) |
| Medium | speed 3 | Fan Speed 3 (303) | — | — | lit at 3 |
| Med-High | speed 4 | Fan Speed 4 (304) | — | — | lit at 4 |
| High | Single Tap speed 5; Double Tap speed 6 and the LED `#ff6000` | Fan Speed 5 (305) | `Speed 6` | the new fan to Level 6 | lit at 5 and 6, in `#8000FF`, or `#ff6000` at 6 with `Per speed` (V27) |
| Off | fan off | Fan Off (300) | — | — | lit while off, in its own `#800000` |
| Up, Down | Regular Buttons without an LED: the fan's light on, off | Light Top (200), Light Bottom (201) (K19: they have Button Links) | — | — | none |

- The speed buttons' on colour is `#8000FF` and the Off button's `#800000`,
  each set on the keypad (K3); with `Keypad's own` the links send no colours
  (§5.1), so each keeps its own. Blue at 1 and `#ff6000` at 6 are painted by
  programming today, which goes: they return with V27 (#31) and on the house
  `Speed LED Colors` = `Per speed`, `Speed 1 LED Color` `0,0,255`, `Speed 2`
  to `Speed 5 LED Color` `128,0,255`, `Speed 6 LED Color` `255,96,0`, and
  `Speed LED Off Color` the speed buttons' own off colour.
- Up and Down on the light's Top and Bottom links tap as today (on at
  Default On Brightness, off) and gain the links' holds (§5.2). The keypad
  proxy's documentation says a button's name updates its binding names (KP
  `61_keypad_protocol_notifications/_9-NEW_KEYPAD_BUTTON.md`) but says
  nothing of button types; the house keypad's Connections list has an
  *Up Button Link* and a *Down Button Link* row (K19, 2026-11-04, VERIFIED-house),
  so both bind to the light's Top and Bottom links, with no LED.
- Fan Toggle (307), Fan Cycle (308) and Light Toggle (202) stay unbound on
  this house: M0 found no programming that toggles or cycles the fan. Fan
  Breeze (311, #111) stays unbound too: the keypad has no free button.

## 6. Offline, online, rebooting and the wrong fan

### 6.1 Phases

| Phase | Entered | Online variable | Light `ONLINE_CHANGED` | Events | Commands |
| --- | --- | --- | --- | --- | --- |
| unset | `Fan Address` empty or not IPv4 | "0" | false | none | refused |
| waiting | start, a new address | persisted value | nothing sent (the proxy starts online, LV2 `35/_15`) | none | held until the contact's identity check |
| online | a contact succeeds | "1" | true | Fan Online, if the last phase was offline-like or the persisted flag was "0" (ECC D9) | sent |
| offline | the 3rd failure in a row | "0" | false | Fan Offline, if it was online or the persisted flag was "1" | tried once each |
| rebooting | Reboot Fan sent | unchanged | unchanged | none | refused |
| foreign, Gen 4, not a fan | §3.5, §3.6 | "0" | false | Fan Offline, as for offline | refused |

"Offline-like" is offline, foreign, Gen 4 and not a fan. `mf_online` is
written on every change of the Online variable. An offline-like phase is
also what arms the follower (V29, §9.14); a follow shows as offline-like,
then waiting at the new address, then online, so programming sees one Fan
Offline / Fan Online pair and nothing else.

Since #111 (V31): the `Breeze` variable keeps its last value through every
phase (offline reports no change, ECB BC20), and a change made meanwhile is
reported once at the contact that ends it; a Breeze command follows the
Commands column (L35 for a refusal); a Breeze switch is available
(`AVAILABLE` "1") only while the phase is online, waiting or rebooting and
the fan has Breeze, and greyed out otherwise (§9.15). Since #121 (V32) the
Breeze fan gets the same `AVAILABLE`, but a fan proxy cannot grey out: it
keeps its last value and its `Status` says why.

### 6.2 Offline (#6 decision 10)

The proxies keep their last values; nothing is sent to the fan proxy (it
has no online notion, FPR §1.4); the light's controls go grey through
`ONLINE_CHANGED` false, and since #111 so does a Breeze switch (V31; since
#121 the Breeze fan keeps its last value instead, V32); LEDs
keep the last state; Status S7, S8 or S9 names
the time it went quiet. The driver cannot tell a power cut from a stuck
Wi-Fi module while the blades turn (ECM P3, P4), which is why the state is
kept, not turned off.

### 6.3 Back online

The first success after a streak starts a contact: identity and firmware
(a new firmware is recorded with its date, ECM F1; a changed light kit
changes `Fan Model` and the light, ECM H3), then the state; differences are
reported with why "online", Fan Online fires once, the fast window opens.
Nothing is re-sent, whatever Control4 last commanded (ECM P2; a fan stopped
with the wall control's pull tab stays stopped).

### 6.4 Reboot Fan

Only while online: `{"reboot":true}` with a 3 s timeout, its outcome
ignored; phase rebooting; reads every 10 s; the first answer starts a
contact. After 120 s without one the phase is offline (with its event).
While offline: not sent (L12; the module cannot hear it, and power at the
wall is the remedy, ECM P4). Unset, foreign, Gen 4 or not a fan: L13; while
rebooting: L20.

## 7. Texts

Exact texts; `10.0.2.151` stands for the address, `MF_00005E005301` for a
client id, `...5302` for the last four hex digits of another fan's MAC,
`14:02` for a time (`HH:MM`, or `MM-DD HH:MM` once older than 24 h), `3`,
`40` and such for values. ASCII only, except where the Hue drivers already
showed a character on this house. `fan/texts.lua` holds every string; its
spec asserts them verbatim.

### 7.1 Status

| Id | When | Text |
| --- | --- | --- |
| S1 | unset, and the search's last window could not open or send (the list `failing`), or a fan is pinned and `Fan Address` is empty, which stops the search (V30, since #102); until then a build without Find Fans, which no build was | `Not set up: enter the fan's address in Fan Address` |
| S2 | unset, the search working (V30) | `Not set up: pick a fan in Found Fans, or enter Fan Address` (since #102; until then, with Find Fans, `Not set up: Find Fans, or enter the fan's address in Fan Address`) |
| S3 | `Fan Address` not IPv4 (the typed text cut to 24 characters) | `Fan Address "fan.local" is not an IPv4 address` |
| S4 | waiting | `Waiting for the fan at 10.0.2.151` |
| S5 | online | `Online: fan speed 3, light 40 %`; the grammar: `Online: fan ` + (`off` or `speed N`, then ` reverse` when reversed, ` Breeze` when `wind` is on) + `, ` + (`light off`, `light N %` or `no light kit`). For example `Online: fan off, light off`, `Online: fan speed 6 reverse Breeze, light 100 %`. **Since #111 (V31):** ` Breeze 2` while the fan runs with Breeze (`wind` and `fanOn`; the number is the strength, ` Breeze` alone when it is unknown), ` Breeze set` while `wind` is true and the fan is off; for example `Online: fan speed 3 Breeze 2, light 40 %`, `Online: fan off Breeze set, light off`. **Since #121 (V32, BF-D2):** the motor part is `fan speed N` in fan mode, `Breeze N` in Breeze mode (no speed) or `fan off` when stopped, with ` Breeze set` after it while a stored `wind` is true; for example `Online: Breeze 2, light 40 %` |
| S6 | online, a needed field missing (ECM F3) | `Online, but the fan reports no fanSpeed; speed control paused` (the key: `fanOn`, `fanSpeed` → speed; `fanDirection` → direction; `lightOn`, `lightBrightness` → light) |
| S7 | offline after timeouts or refusals, a state known | `Not answering at 10.0.2.151 since 14:02; showing last state` |
| S8 | the same, no state known in this run | `Not answering at 10.0.2.151 since 14:02; state unknown` |
| S9 | offline after unusable answers | `No usable answer from 10.0.2.151 since 14:02; showing last state` (or `; state unknown`) |
| S10 | rebooting | `Rebooting the fan's Wi-Fi module (sent 14:02)` |
| S11 | foreign | `Another fan (...5302) answers at 10.0.2.151; nothing is sent` |
| S12 | Gen 4 | `10.0.2.151 is a Gen 4 fan; this driver controls Gen 1 to 3 only` |
| S13 | not a fan | `10.0.2.151 answers, but not as a Modern Forms fan; nothing is sent` |
| S14 | controller older than 3.3.0, in place of S4 or S5 | `Controller OS 3.2.1 is older than 3.3.0; the light may misbehave` |

Priority when several apply: S3/S1/S2, then S11–S13, then S10, then S7–S9,
then S14, then S4–S6. The Status row is written only when its text changes.
The longest, S9 with a 15-character address and a date, stays at or under
75 (exactly 75 as built, §9.12).

### 7.2 Last Action

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

### 7.3 The other rows

| Row | Text |
| --- | --- |
| Fan ID | `MF_00005E005301 (MAC 00:00:5e:00:53:01)`; empty before the first contact |
| Fan Model | `Gen 3, Aviator 5 (1811-5-54), light kit F4IN-120V-R1-30, Breeze` (M0's values; the name from `fan/names.lua`, V28); `Gen 3, Aviator 5 (1811-5-54), no light kit`; a `fanType` without a name keeps today's form, `Gen 3, fan 9999-5-120, light kit F4IN-120V-R1-30, Breeze`; `Gen 1/2, ...`; `Gen ?, ...` |
| Firmware | `02.00.0052 (motor 03.00.0000) since 2026-10-27`; after a change `02.00.0060 (motor 03.00.0000) since 2026-11-02, was 02.00.0052` |
| Last Seen | `2026-10-27 18:02:10, answered in 0.31 s`, written at most every 10 s |
| Last Change By | `<who> at 14:05`, written on each change Control4 did not make. `<who>` from `userData`: `ble` → `Remote or wall control`; `local_wifi` → `Modern Forms app or another local client`; `cloud` → `Modern Forms cloud (app away, voice assistant)`; `sleep_timer` → `The fan's sleep timer`; `away_mode` → `The fan's away mode`; `schedule` → `A schedule in the Modern Forms app`; anything else, `none` or absent (Gen 1/2) → `Outside Control4 (source not reported)` (VERIFIED values: AIO `const.py`, MFR §2.2; what an RF remote reports is K16) |
| Fan Automations | `None`, or `Active: ` and the items joined by `, `: `schedule`, `away mode`, `adaptive learning`, `fan timer 25 min`, `light timer 10 min` (Gen 3, minutes rounded up), `fan timer set`, `light timer set` (Gen 1/2). Written when the text changes. `schedule` counts when the field is a non-empty string (ASSUMED: empty means none; one read-only VM read of the house fan's value, while the app shows no schedule, settles it, §16) |
| Keypad Links | items: `5 of 12 links bound` (since #111 `5 of 13 links bound`, V31), then one per bound keypad, `Fan Speed 3: Example Keypad (456)` or `Fan Breeze: Example Keypad (456)` (link name without "Button Link", the keypad's display name, its device id). Since 1.7 (#178) the first item ends `; LED settings shown` or `; LED settings hidden: bind a button to a Fan Speed link`, and since 1.9 (#207) `; LED animations paused: the keypad is dark` while the animations pause (since 1.11, #233, `; LED animations paused: room dark at night`) |
| Found Fans | since #102 (V30): the first item, and the value while no pick waits, is a summary of the searches (`Looking for Modern Forms fans on the network...`, `2 fans found: pick one and click Set to use it`, `This device's fan answered; no other fan found` and the others of the contract's section 3.1); then the items `MF_Fan_005302 at 10.0.2.152`, the pinned fan first with ` (this device: Aviator 5)`, or ` (this device's fan)` without a product name; at most 16 item rows, the 16th `... and 3 more: enter the address in Fan Address` when there are more. Until #102: the items only, with ` (this device's fan)`, at most 16, filled by Find Fans |
| Speed N Link Also Lit At | the dealer's choice among `No other speed`, `Speed 1` … `Speed 6`; no driver text |
| Speed LED Colors (V27) | the dealer's choice among `Keypad's own`, `Per speed`; no driver text |

## 8. Persistence and restore

| Key (`C4:PersistSetValue`) | Value | Written | Read |
| --- | --- | --- | --- |
| `mf_identity` | `{ client_id = "MF_00005E005301", mac = "00005E005301", generation = "3", address = "10.0.2.151", learned = <epoch s> }` | first contact, Use Selected Fan, a followed address | late init |
| `mf_info` | `{ fan_type, light_type, motor_type, firmware, mcu_firmware, firmware_since = "2026-10-27", firmware_was }` | when it changes | late init |
| `mf_wind` | `true` once a state answer of the pinned fan has shown Breeze (`wind`); `false` when Use Selected Fan re-points the device to another fan (#69) | when it changes | late init (only with a stored `mf_identity`), so Fan Model shows Breeze before the first answer |
| `mf_online` | `true`/`false` | when the Online variable changes | `OnDriverInit`, D9's comparison |
| `mf_breeze` | since #111 (V31): whether Breeze blew, the value of the `Breeze` variable | when the variable changes | `OnDriverInit`, to seed the variable, so a restart alone fires nothing and the first contact fires an event only on a difference (ECB BC22) |
| `mf_preset_speed` | 1–6 | `DESIGNATE_PRESET` | late init |
| `mf_names` | `{ fan = "Aviator 5", light = "Aviator 5 Light", at = <epoch s> }`: the names the driver last wrote and Director confirmed (V28); an item is written only after the read-back matches, so one of the two may be missing | the rename job, per item | the next rename job's guard |
| device.lua's `preset_level`, `hold_rate_up`, `hold_rate_down`, `button_<n>_<on/off>_color` (since 1.5, #141, also `click_rate_up`, `click_rate_down` and `brightness_rate_default`) | as device.lua | as device.lua | as device.lua |
| `mf_migration` | the Migration Report's verdict, kept by the builds before #45 (V16) | never since #45 | never: deleted at late init (`C4:PersistDeleteValue`, API `26.5_persistence/_2-PersistDeleteValue.md`) |

Read with `(C4:PersistGetValue(key))` (a never-written key returns no value
at all on the house: HUE #298). Not persisted: the fan's state (FUND
`24_persisting_driver_data/_1-PERSISTINGDRIVERDATA.md` names a light's on
state as data that does not belong there), anything private. `mf_names`
holds nothing private and does not exist on a device until its first
confirmed rename; a delete and re-add loses it, and the shipped names are
the driver's again then. After a restore a live name that matches neither a
shipped default nor `mf_names` is the owner's, so a store that is newer than
the backup, or empty, can only make the driver rename less (ECR RC14).

| Event | What survives | Basis |
| --- | --- | --- |
| update in place, Director restart, reboot | everything above and every property | VERIFIED-house (HUE `docs/design.md` "Storage"); FUND `24/_1` |
| project restore onto the same controller | properties from the backup; the store as it is | FUND `24/_1` [silent on the store] |
| project restore onto a new controller | properties (`Fan Address`, `Poll Interval (s)`, the `Fan ID` row); the store maybe empty: then the identity is parsed back from `Fan ID` and checked at the first contact (ECC D10); the light's keypad settings and colours fall back to defaults (a known limit, LSR Q6) | ASSUMED, parked to the first restore |
| delete and re-add | nothing: a new device id, empty store, links and programming gone | VERIFIED-house; the manual says never to do it (ECC D8) |

## 9. Modules and interfaces

### 9.1 Layout and routing

```
src/modernforms_fan/
  driver.lua          coordinator: wiring, lifecycle, properties, actions, events, variable, TestCondition
  driver.xml          coordinator: section 2
  fan/wire.lua        pure: bodies, answers, identity helpers
  fan/transport.lua   the one-request-in-flight HTTP slot over C4:url
  fan/model.lua       the state model, the scheduler, phases (sections 3.4-3.6, 4, 6)
  fan/texts.lua       every owner-visible string (section 7)
  fan/fanproxy.lua    the fan proxy (5001): commands, notifications, preset, intents
  fan/links.lua       the fan links (300-308), their LEDs, the Keypad Links bookkeeping
  fan/light.lua       the light_v2 side (5002) on common/device.lua
  fan/devcmds.lua     dev builds only: signed development commands, Dev State, Dev Names Plan, the redactor
  fan/discovery.lua   the mDNS query (V5a), its parser, candidates() for the follower (V29), usable() and on_window for the list (V30)
  fan/names.lua       pure: the fanType -> product name table and the name rules (V28, section 9.13)
  fan/rename.lua      the job that names the two items after the fan (V28, section 9.13)
  fan/follow.lua      pure: following the pinned fan to a new address it announces (V29, section 9.14)
  fan/search.lua      pure: when the driver asks the query by itself (V30, section 9.10)
  fan/found.lua       pure: the Found Fans list fed by every window, and the kept pick (V30, section 9.10)
  fan/breeze.lua      Breeze's Control4 face: the commands, link 311, the variable, events, condition, the companions (V31, section 9.15)
  fan/mode.lua        pure, since #121 (V32): stopped, fan mode or Breeze mode from the shown state, and the wind = false a fan-mode command adds
src/modernforms_breeze_fan/   since #121 (V32): the companion Breeze fan, a fan proxy with Breeze 1 to 3: driver.lua, driver.xml, www/ (section 9.15)
src/modernforms_breeze/   the companion Breeze switch (V31, #111) until #121, which removed it (its package stays on the v1.2 release)
src/common/           dispatch.lua (per-binding routing), device.lua (proxy binding option), log.lua, devloop.lua
```

Added since, each in its contract: `fan/breezeleds.lua` and `fan/sun.lua`
(1.4, [`breeze-leds-design.md`](breeze-leds-design.md)),
`fan/speedleds.lua` and `fan/ledhub.lua` (1.6,
[`speed-leds-design.md`](speed-leds-design.md)), `fan/ledrows.lua` (1.7,
[`keypad-leds-visibility-design.md`](keypad-leds-visibility-design.md)) and
`fan/ambient.lua` (1.9, [`ambient-pause-design.md`](ambient-pause-design.md);
replaced in 1.11 by `fan/roomdark.lua`,
[`room-dark-pause-design.md`](room-dark-pause-design.md)).

`require("fan.x")` resolves inside the package and in the specs (`.busted`
puts `src/modernforms_fan/` on the path; `tests/helpers/fake_c4.lua`
already forgets `fan.*` between loads). Modules take what touches Director
as arguments (`on`, `send`, `timer`, `now`, `store`), so each spec runs
without the others and without new fake-runtime calls.

| Entry point | Binding | Goes to |
| --- | --- | --- |
| `ReceivedFromProxy` | 5001 | `fan/fanproxy.lua` |
| `ReceivedFromProxy` | 5002 | `fan/light.lua` and device.lua's `BUTTON_ACTION`, `SET_BUTTON_COLOR`, `SET_PRESET_LEVEL`, `SET_HOLD_RATE_UP`/`DOWN` |
| `ReceivedFromProxy` | 200–202 | device.lua's `DO_PUSH`, `DO_CLICK`, `DO_RELEASE`, `REQUEST_BUTTON_COLORS` |
| `ReceivedFromProxy` | 300–308 | `fan/links.lua` |
| `ReceivedFromProxy` | 311 (since #111) | `fan/links.lua`, its press to `fan/breeze.lua` (V31) |
| `ReceivedFromProxy` | any other | dropped, one debug line |
| `OnBindingChanged` | 200–202, 300–308 (and 311 since #111) | §5.3 |
| `OnBindingChanged` | 400 (since #111) | `fan/breeze.lua` (V31, §9.15) |
| `ExecuteCommand` (LUA_ACTION) | — | `dispatch.commands` (the actions) |
| `ExecuteCommand` | — | since #111: the four Breeze commands and the companion's `MF_BREEZE_*` messages to `fan/breeze.lua` (V31, §2.9, §9.15) |
| `OnPropertyChanged` | — | `dispatch.properties` |
| `TestCondition` | — | `driver.lua` (§2.7); since #111 `BOOL_BREEZE` to `fan/breeze.lua` |
| `ReceivedFromNetwork` | 6001 | `fan/discovery.lua`; the scheduler's windows (V30) and the follower's (V29) share the one binding and its window (until #102, Find Fans and the follower), and every closed window feeds `fan/found.lua` |

### 9.2 `common/dispatch.lua` and `common/device.lua` (changes)

LSR §2.3 and §5.1 found that both proxies send `ON`, `OFF` and `TOGGLE`, so
proxy handlers are chosen by binding first (API `25_proxy/_5-ReceivedFromProxy.md`
passes the binding).

- `dispatch.binding(id)` returns the handler table of that binding
  (`tonumber(id)`), created on first use; handlers keep the signature
  `fn(binding, params)`.
- `dispatch.received_from_proxy(binding, command, params)`: when a table
  exists for the binding, only its handler is called (none: a debug line);
  when none exists, `dispatch.proxy[command]` as today, so a one-proxy
  driver is unchanged. Errors are contained as today.
- `device.new(opts)` gains `opts.proxy_binding` (default 5001, kept as
  `device.PROXY_BINDING`), used by `notify`, `BUTTON_INFO`, the settings'
  answers and `proxy_id()`; and registers through `dispatch.binding`: on
  the proxy binding `BUTTON_ACTION`, `SET_BUTTON_COLOR` (the light's
  settings page, LV2 `10_light_v2_commands/_12-SET_BUTTON_COLOR.md`) and
  each setting's command, on 200, 201 and 202 `DO_PUSH`, `DO_RELEASE`,
  `DO_CLICK` and `REQUEST_BUTTON_COLORS` (a `SET_BUTTON_COLOR` on a link,
  which today's command-only table would also take, is logged and ignored,
  as on the fan links). It no longer writes `dispatch.proxy`. Nothing
  else changes; `tests/spec/device_spec.lua` keeps pinning the behaviour.
- The fan driver creates it as `device.new({ prefix = "Modern Forms Fan",
  noun = "light", settings = { "preset", "hold_up", "hold_down" },
  proxy_binding = 5002 })`.

### 9.3 `fan/wire.lua` (pure)

```lua
wire.PATH, wire.G4_PATH = "/mf", "/device"
wire.HEADERS = { ["Content-Type"] = "application/json" }
wire.QUERY_STATE, wire.QUERY_INFO = '{"queryDynamicShadowData":1}', '{"queryStaticShadowData":1}'
wire.QUERY_G4, wire.REBOOT = '{"query":true}', '{"reboot":true}'
wire.body(fields) -> string | nil, why
  -- fields: exactly one group's: { fan_on = bool, speed = 1..6 } | { direction = "forward"|"reverse" }
  --   | { level = 1..100 } | { light_on = bool } | { away = false } | { learning = false }
  -- the bodies of section 3.1, keys in that order; refuses mixes, ranges and anything else
wire.decode(text) -> table | nil, "empty"|"json"   -- C4:JsonDecode in pcall; an object only
wire.state(obj) -> st | nil, "json"                 -- nil without clientId
  -- st = { client_id, fan_on, speed, direction, light_on, level, wind, wind_speed, away, learning,
  --        schedule_set, fan_timer, light_timer, fan_sleep_timer, light_sleep_timer, user_data,
  --        generation = "3"|"1/2"|nil, unknown = { "key", ... } }   -- missing = nil, private keys dropped
wire.info(obj) -> info | nil, "json"
  -- info = { client_id, mac (12 uppercase hex), fan_type, light_type, has_light, motor_type,
  --          firmware, mcu_firmware, brand }                       -- nothing else is copied
wire.is_g4(obj) -> bool                -- systemType contains "fan_g4"
wire.mac12(text) -> "00005E005301" | nil
wire.same_fan(pin, client_id) -> bool  -- case-insensitive
wire.ipv4(text) -> "10.0.2.151" | nil  -- trimmed dotted quad, each part 0..255
```

### 9.4 `fan/transport.lua`

```lua
local t = transport.new({ now = fn_ms, timer = fn(ms, cb) -> obj with :Cancel(),
                          url = fn() -> C4:url(), on_idle = fn(), log = log })
t:set_address(addr)          -- nil/"" or an IPv4 string; bumps t.epoch, also when addr is unchanged
t:send(req, cb) -> seq | nil, "busy"|"no address"|"stopped"
  -- req = { kind = "state"|"info"|"command"|"g4"|"reboot", path = wire.PATH|wire.G4_PATH,
  --         body = string, timeout = seconds (default 5) }
  -- cb(result) runs from OnDone, once; never for a stale epoch or after stop()
  -- result = { seq, epoch, kind, ok, code, json, err = nil|"timeout"|"connect"|"http"|"empty"|"json",
  --            detail, ms }
t:busy() -> bool             -- a request in flight, or the gap after it not over
t:stop()                     -- OnDriverDestroyed, Fan Address cleared
-- after each result's cb returns: GAP_MS later, on_idle()
```

`json` is the decoded object (`wire.decode`); the transport classifies per
§3.3 and knows nothing of fields.

### 9.5 `fan/model.lua`

```lua
local m = model.new({ transport = t, wire = wire, now = fn_ms, clock = fn_s (os.time),
                      timer = fn(ms, cb), store = { get = fn(k), set = fn(k, v) }, log = log,
                      listener = { ... } })
m:start(address, pin_from_row)   -- late init: loads mf_identity (else pin_from_row), mf_info, mf_wind, mf_online; a contact if an address is set
m:stop()
m:set_address(text) -> nil | "invalid"
m:set_poll_interval(seconds)     -- clamped to 10..120
m:want(fields) -> true | false, why
  -- fields: { fan_on, speed } | { direction } | { light_on, level } (any of the three groups at once)
  -- why: "unset"|"invalid address"|"foreign"|"gen4"|"notfan"|"rebooting"|"no light kit"|"no <key>"|"range"
  -- since #111 (V31) also { wind, wind_speed } (the group breeze), refused with "no_breeze" or "breeze_range"
m:use_fan(address, mac12_or_nil, cb)   -- Use Selected Fan; cb(result_key, args) for texts.result
m:follow(address, mac12, cb)     -- V29, address-follow-design 2.2: use_fan restricted to the pinned fan. One
  -- queryStaticShadowData to address; cb("followed", { address, was, client_id }) after the adoption of the
  -- "moved" path (new epoch, pin.address, mf_identity, firmware, phase waiting, persisted before the callback);
  -- otherwise cb("not_same"), cb("no_answer") or cb("busy") (a click's read under way, the phase not
  -- offline-like, no pin with a MAC), never now_using; a refused read restores the previous address as a failed
  -- Use Selected Fan does
m:reboot(cb)                     -- cb(result_key, args)
m:turn_off(which, cb)            -- which "away"|"learning"; cb(result_key, args)
m:phase() -> phase, detail       -- detail = { since, address, other_client_id, failure = "timeout"|"data", sent }
m:confirmed() -> st | nil        -- the fields of section 4.1
m:shown() -> { fan_on, speed, direction, light_on, level }   -- per field wanted > in flight > confirmed
m:busy(group) -> bool            -- "fan"|"direction"|"light"
m:identity() -> pin | nil        -- { client_id, mac, generation, address }
m:info() -> info | nil           -- mf_info plus has_light, has_wind
m:status_view() -> v             -- the table texts.status takes (section 9.6)
m:debug() -> table               -- seq, phase, told per group, busy groups, last ms (Dev State)

-- listener (each optional), all called after the model's own state is consistent:
listener.settled(group, st, why)      -- why "start"|"command"|"outside"|"online" (section 4.5)
listener.idle(group, st)              -- the group went from busy to not busy
listener.shown(shown)                 -- the shown state changed
listener.phase(phase, detail, old)    -- section 6.1; driver.lua hands it to the follower too (V29, section 9.14)
listener.info(pin, info)              -- identity, model or firmware learned or changed
listener.seen(at_s, ms)               -- an answer arrived
listener.outside(groups, user_data, at_s)   -- a change Control4 did not make
listener.automations(st)              -- away, learning, schedule or a timer changed
listener.result(key, args)            -- an automatic Last Action: L1, L2
```

### 9.6 `fan/texts.lua` (pure)

```lua
texts.status(v) -> string           -- v = { phase, address, typed, since, now, failure, known, other,
                                    --       sent, st, has_light, has_wind, missing, os, find_fans }; section 7.1
texts.result(key, args) -> string   -- keys "learned" L1, "moved" L2, "now_using" L3, "already" L4,
                                    -- "no_answer" L5, "not_a_fan" L6, "nothing_to_use" L7, "found" L8,
                                    -- "found_none" L9, "find_failed" L10, "reboot_sent" L11,
                                    -- "reboot_offline" L12, "reboot_refused" L13, "reboot_pending" L20, "away_off" L14,
                                    -- "away_already" L15, "learning_off" L16, "learning_already" L17,
                                    -- "not_answering" L18, "not_taken" L19, "not_picked" L21,
                                    -- "name_renamed" L22, "name_same" L23, "name_unknown" L24,
                                    -- "name_no_type" L25, "name_no_ids" L26, "name_unconfirmed" L27,
                                    -- "name_no_pin" L28, "name_busy" L29 (V28),
                                    -- "followed" L30, "follow_refused" L31 (V29)
texts.rename_suffix(outcome) -> string   -- V28: "renamed" -> "; items renamed", "kept" -> "; names kept",
                                    -- "no_name"|"no_type"|"no_ids"|"unconfirmed"|"busy" -> "; not renamed", else ""
texts.fan_id(pin) ; texts.fan_model(pin, info, has_wind) ; texts.firmware(info)
                                    -- fan_model puts names.lookup(info.fan_type) in front of the type when known (V28)
texts.last_seen(at_s, ms) ; texts.change_by(user_data, at_s, now_s) ; texts.automations(st, generation)
texts.keypad_links(rows) -> { "5 of 12 links bound", ... }   -- rows: { link_name, keypad_name, device_id }
texts.found_fans(list, pin) -> { ... }
texts.suffix(id) -> "...5302" ; texts.mac(mac12) -> "00:00:5e:00:53:01" ; texts.clock(at_s, now_s) -> "14:02"
```

**Since #102** (V30; [`auto-discovery-design.md`](auto-discovery-design.md#1-decisions), sections 5 and 6.4): `find_fans` in
`v` gives way to `failing` (S1 against S2); the keys `found`, `found_none`
and `find_failed` (L8 to L10) go and `picked_wait` (L32) comes;
`texts.found_rows(view) -> summary, items` replaces `texts.found_fans`.

**Since #111** (V31; [`breeze-design.md`](breeze-design.md#5-texts-fantextslua-piece-c), section 5): S5's Breeze
flag (` Breeze 2`, ` Breeze set`), one key for each of L33 to L40, and
`texts.keypad_links` counting 13. **Since #121** (V32; breeze-design
section 11.1): S5 per BF-D2 (`Breeze 2` in place of the speed in Breeze
mode), L36 to L40 with "Breeze fan" and the new L41.

### 9.7 `fan/fanproxy.lua`

```lua
local fp = fanproxy.new({ model = m, on = fn(binding, command, handler), send = fn(command, params),
                          store = store, can_reverse = bool, log = log })
-- registers on 5001: ON OFF TOGGLE SET_SPEED CYCLE_SPEED_UP CYCLE_SPEED_DOWN DESIGNATE_PRESET
--                    SET_DIRECTION TOGGLE_DIRECTION GET_CURRENT_STATE
fp:late_init()                     -- PRESET_SPEED
fp:settled(group, st, why)         -- CURRENT_SPEED / DIRECTION when different from what it last sent (or why "start")
fp:preset() -> 1..6
fp:speed(n) ; fp:on() ; fp:off() ; fp:toggle() ; fp:cycle(step) ; fp:direction("forward"|"reverse"|"toggle")
  -- each -> true | false, why (m:want's); the links call these
fp:debug() -> { told_fan, told_dir, notify_fan, notify_dir, preset }
```

`send` is `C4:SendToProxy(5001, command, params, "NOTIFY")`. Since #121
(V32) it decides "on" and the reported speed from fan mode with
`fan/mode.lua` (`mode.fan_on`, `mode.speed`, `mode.exit`; §4.6) and holds
`DIRECTION` while Breeze blows.

### 9.8 `fan/links.lua`

```lua
links.LINKS = { [300] = "Fan Off", [301] = "Fan Speed 1", ..., [306] = "Fan Speed 6", [307] = "Fan Toggle",
                [308] = "Fan Cycle" }   -- since #111 also [311] = "Fan Breeze" (V31): its press calls
                                        -- opts.breeze_toggle(), its LED is opts.breeze_blows()
links.LIGHT_LINKS = { [200] = "Light Top", [201] = "Light Bottom", [202] = "Light Toggle" }   -- bookkeeping only
local lk = links.new({ model = m, fan = fp, on = fn, send = fn(binding, command, params), now = fn_ms,
                       timer = fn, bound = fn(link) -> C4:GetBoundConsumerDevices table|nil,
                       display = fn(device_id) -> name, list = fn(items), log = log })
-- registers on 300..308: DO_PUSH DO_CLICK DO_RELEASE REQUEST_BUTTON_COLORS
lk:shown(shown)                    -- MATCH_LED_STATE on the fan links whose lit state changed
lk:refresh()                       -- all nine (after the first contact)
lk:set_also(speed, also)           -- V26: speed 1..6, also 1..6 or nil (from "Speed N Link Also Lit At")
lk:set_colors(mode, colors, off)   -- V27 only: mode "keypad"|"per_speed", colors[1..6] and off as "rrggbb"
lk:binding_changed(id, bound, other_device, other_binding)   -- any of the twelve link ids
lk:late_init()                     -- the GetBoundConsumerDevices reads and the 5 s second look
lk:stop()
lk:debug() -> { leds = { [300] = false, ... }, bound = n }
```

`send(binding, command, params)` is `C4:SendToProxy(binding, command, params,
kind)` with kind COMMAND for `MATCH_LED_STATE` and NOTIFY for
`BUTTON_COLORS` (as device.lua); `list` writes `Keypad Links`
(`C4:UpdatePropertyList(name, items joined by ",", items[1])`). The
coordinator's property handlers parse rows 15–28 (`Speed 2` → 2, `0,0,255` →
`0000ff`) and call `set_also` and `set_colors`. Since #121 (V32) the presses
decide from fan mode and the LEDs light from it (`fan/mode.lua`; §5.1): 300
while the motor is stopped, 301 to 308 in fan mode, 311 in Breeze mode.

### 9.9 `fan/light.lua`

```lua
local lt = light.new({ model = m, dev = dev, on = fn, now = fn_ms, timer = fn, log = log })
-- registers on 5002: ON OFF TOGGLE SET_LEVEL RAMP_TO_LEVEL SET_BRIGHTNESS_TARGET SET_BRIGHTNESS_STOP
--                    STOP_SCENE_RAMP STOP_RAMP_SCENE RAMP_SCENE_UP RAMP_SCENE_DOWN SYNCHRONIZE
-- sets dev.is_on, dev.on_click, dev.on_hold, dev.on_finish
lt:settled(st, why) ; lt:idle(st) ; lt:shown(shown) ; lt:phase(phase, detail, has_light) ; lt:stop()
lt:debug() -> { told_level, changing_open, notify_light, ramping }
```

The `dev` it uses: `dev.notify(command, params)` (to 5002), `dev.setting(name)`,
`dev.update_leds(force)`, `dev.dim_after_on(h, fn)`, `dev.holding(h)`; its
spec may stub exactly these.

### 9.10 `fan/devcmds.lua` and `fan/discovery.lua`

`devcmds.new({ model, fan, links, light, prop, inject = fn(binding, command, params), names, follow, log })`
returns the table for `devloop.set_signed_commands` ([section 12](#12-dev-loop-actions-and-toolsregresssh));
`names` is the rename job of [section 9.13](#913-fannameslua-and-fanrenamelua-v28-37), which only `Dev Names Plan`
uses (it prints `names:plan(mode)` and renames nothing); `follow` is the follower of
[section 9.14](#914-fanfollowlua-v29-39), whose `state()` is Dev State's `follow=` (section 12).
`devcmds.redactor(get_pin)` returns the function for `devloop.set_redactor`
(§3.7). `tools/build.sh` adds `fan/devcmds.lua` to its `DEV_ONLY_FILES`.

Only with V5a: `discovery.query()` → the bytes of one DNS question for
`_easylink._tcp.local` type PTR, class IN, the unicast-response bit clear
(QM, as K10 sent it; a QU question was not tried);
`discovery.parse(datagram)` → `{ { instance = "MF_Fan_005301", address =
"10.0.2.151", port = 80, mac = "00005E005301", firmware = "02.00.0052" }, ... }`
from the answer and additional records (PTR, SRV, TXT, A; name compression
followed at most 16 hops), keeping only TXT `Protocol=com.modernforms.fan`
(M0), never raising on a malformed datagram; `discovery.new({ open, send,
close, timer, log })` with `:find(cb)` (the query, sent twice 1 s apart,
answers collected for 3 s, the binding closed, `cb(list)`) and
`:received(binding, port, data, from)`. The calls behind `open`/`send`/`close`
are the ones K10 found working: a dynamic binding created with
`C4:CreateNetworkConnection`, `C4:NetConnect(binding, 5353, "MULTICAST")` to
224.0.0.251 (`C4:GetBindingAddress` returns that address), the query
through `C4:SendToNetwork`. A `UDP` connection with `MIRROR_UDP_PORT` off
worked as well and is the fallback if a controller refuses `MULTICAST`. The
answers are multicast datagrams of id 0 (flags: response, authoritative):
the first is 250 bytes with PTR (ttl 4500), SRV (ttl 120, port 80, target
`MF_Fan_005301.local`) and TXT (ttl 4500: `Protocol=com.modernforms.fan`,
`MAC=`, `Firmware Rev=`) as answers and the A record (ttl 120) as an
additional record, a second answer of 299 bytes followed with the same four
records. The controller's own queries were not echoed back and nothing else
arrived in the 3 s, so `parse` and `received` still skip every other record
and datagram.

For V29 ([`address-follow-design.md`](address-follow-design.md#21-fandiscoverylua-changed)
2.1): `find`'s callback gets a third value, `heard`, every distinct
(instance, address) pair of the window, each `{ instance, address, mac, port
}`, beside the unchanged first-answer-wins list (Find Fans and its spec stay
as they are); and `discovery.candidates(heard, mac12, current) -> { address,
... }`, pure, keeps the entries whose TXT MAC is the pinned MAC, whose SRV
port is 80 and whose address is private (RFC 1918) or link-local and not
`current`: their distinct addresses in the order heard, at most 3. A Find
Fans click during a follower window joins it (one binding, one window), and
the follower never writes `Found Fans` or the pick.

**Since #102 (V30)** ([`auto-discovery-design.md`](auto-discovery-design.md#1-decisions), section 6): there is no Find Fans
click. `discovery.new` also takes `now` and `on_window(list, err, heard)`,
called once after each window closes, whoever opened it, after its
callbacks and never after `stop()`; `Finder:last_closed()` and
`discovery.usable(entry)` (SRV port 80, a private or link-local address)
are added, and the log prefix is `Search:`. Two new pure modules sit beside
it: `fan/search.lua` opens the driver's own windows (the load window and
the ladder while no fan is pinned; the contract's section 2) and
`fan/found.lua` keeps the list every window feeds, the kept pick included
(its section 3). The follower's windows feed the list too; the follower
never acts on the list or the pick.

### 9.11 Message flows

A tap on a keypad button linked to **Fan Speed 3** while the fan runs at 1:

1. `ReceivedFromProxy(303, "DO_PUSH")` → `links` → `fp:speed(3)` →
   `m:want({ fan_on = true, speed = 3 })`; `shown` → `MATCH_LED_STATE` false
   on 301, true on 303; the transport is idle → `{"fanOn":true,"fanSpeed":3}`,
   seq 41.
2. `DO_CLICK` on 303, 0.2 s after the push: nothing.
3. 0.3 s later the answer (on at 3): confirmed; the fan group idle and
   different from told → `settled("fan", st, "command")` →
   `CURRENT_SPEED {SPEED = 3}`; the proxy fires `speed_changed`; settle
   window and fast window open.
4. Reads at +2, +4 … +20 s agree; nothing more is sent.

The remote sets speed 5 while idle: the next read (≤ 15 s) → `settled(...,
"outside")` → `CURRENT_SPEED 5`, LEDs 303 off and 305 on, `Last Change By`
`Remote or wall control at 14:05`, the fast window opens.

The wall switch cuts the power: a read times out (5 s), the next one 10 s
later too, and the third 20 s after that, about 45 s in all → offline:
`Online` "0", **Fan Offline**, the light's `ONLINE_CHANGED` false, S7; reads
every 60 s. Power back: a read answers → contact → differences reported with
why "online", **Fan Online**, `ONLINE_CHANGED` true; nothing re-sent.

A light slider from 40 to 70: `SET_BRIGHTNESS_TARGET {70, RATE 0}` →
`CHANGING {40 → 70, RATE 0}` → `{"lightBrightness":70}` → answer on at 70 →
`idle("light")` → `CHANGED {70}`.

A top tap with the light off, its kept level 100, Default On Brightness 50:
`CHANGING {0 → 50}`, LEDs on at once → `{"lightBrightness":50}` → answer
(off, 50) → `{"lightOn":true}` → answer (on, 50) → `CHANGED {50}`.

### 9.12 As built (M3, #26)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

### 9.13 `fan/names.lua` and `fan/rename.lua` (V28, #37)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

### 9.14 `fan/follow.lua` (V29, #39)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

### 9.15 `fan/breeze.lua` and the companion `modernforms_breeze.c4z` (V31, #111)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 10. Tests: fixtures and the fake runtime

### 10.1 Fixtures (`tests/fixtures/`, loaded as `require("fixtures.mf_gen3")`)

`tests/fixtures/mf_gen3.lua` returns JSON strings built from the M0
answers, which the coordinator hands the transport agent with every private
value already replaced; keys in the order the fan sent them, value types as
it sent them:

- `STATE_KEYS` (M0): `clientId`, `cloudPort`, `lightOn`, `fanOn`,
  `lightBrightness`, `fanSpeed`, `fanDirection`, `wind`, `windSpeed`,
  `rfPairModeActive`, `resetRfPairList`, `factoryReset`, `awayModeEnabled`,
  `fanTimer`, `lightTimer`, `decommission`, `schedule`, `adaptiveLearning`,
  `userData`, `timezone`, `FrCodes`, `cdebug`, `feedbackToneMute`;
  `state(overrides)` returns M0's state (fan on at 1, forward, light off at
  100, Breeze off, `cloudPort` 8883) with values replaced.
- `INFO` (M0's key order): `clientId` `MF_00005E005301`, `mac`
  `00:00:5e:00:53:01`, `lightType` `F4IN-120V-R1-30`, `fanType` `1811-5-54`,
  `fanMotorType` `DC125X20`, `brand` 1, `dateCode` `2021-12-02`, `owner`
  `owner@example.com`, `federatedIdentity`
  `us-east-1:00000000-0000-0000-0000-000000000000`, `deviceName` `Example
  Fan`, `firmwareVersion` `02.00.0052`, `esp-idf-version` `4.0.4`,
  `mainMcuFirmwareVersion` `03.00.0000`, `firmwareUrl` "", `wifiSignal`
  `-68`, `SSID` `example-ssid`, `BSSID` `00:00:5e:00:53:ff`, `isUvcFan`
  false, `built` `realHardware`, `dimTableId` 416020, `elecFreq` 60.
- `INFO_OTHER`: the same for `MF_00005E005302` / `00:00:5e:00:53:02`;
  `INFO_NO_KIT`: `lightType` "".
- Synthesized from the public code (marked so in the file): `GEN12_STATE`
  (M0's state without `wind`, `windSpeed`, `userData`, `fanTimer`,
  `lightTimer`, with `fanSleepTimer` and `lightSleepTimer` 0; MFR §2.2),
  `G4_DEVICE` (`systemType` `fan_g4`, `iotmVer` `01.00.0082`, `staMac`
  `00:00:5e:00:53:01`, `deviceName` `Example Fan`; MFR §4), `HTML` (a short
  page), `EMPTY` "", `NO_CLIENT` `{"fanOn":true}`.

No real address, MAC, client id, e-mail, identity, name or SSID, ever; the
`secrets` check (gitleaks) refuses them.

### 10.2 Specs

| Spec | Pins |
| --- | --- |
| `wire_spec` | every body of §3.1 byte for byte; refusals; `state`/`info` against the fixtures, private keys absent from the results; generation; IPv4 parsing |
| `transport_spec` | one in flight; the gap; options and headers on the transfer; every row of §3.3 (the fake's `t:respond(...)` and `t:done(err, msg)`); stale epochs dropped; `stop()` |
| `model_spec` | §3.4–§3.6, §4, §6 row by row, ECM/ECC case ids in the test names (N3, P1, P8, S7, S9, R1–R9, D9 …) |
| `texts_spec` | every text of §7 verbatim, lengths under 72 |
| `fanproxy_spec`, `links_spec` | §4.6, §5.1, the LED rule, the 10 s click rule, the Keypad Links rows |
| `light_spec` | §4.7: CHANGING/CHANGED pairing, default-on, the two-step on, holds and ramps, ALS stops, no light kit |
| `dispatch_spec`, `device_spec` | §9.2, the old behaviour unchanged |
| `devcmds_spec` | the Dev State line, the injection commands, the redactor, `Dev Names Plan` (V28) |
| `names_spec`, `rename_spec` (V28) | every table entry valid, the house's `1811-5-54` is `Aviator 5`, exact match only, fail closed; both modes of the job, the guard, each outcome, the confirm and the record, busy, stop, `pcall` around `rename` ([`fan-name-design.md`](fan-name-design.md#4-tests), section 4) |
| `v1_roundtrip_spec` (coordinator) | the whole driver on the fake: a press to a request to an answer to the notifications and LEDs; offline and back; a foreign fan |

### 10.3 Fake runtime additions (`tests/helpers/fake_c4.lua`, additions only)

1. Several proxies per driver: every `<proxy proxybindingid="N">` gets its
   own proxy device; `GetBoundConsumerDevices(device, N)` and
   `GetBoundProviderDevice(proxy, N)` answer each; `fake.proxy_id(env, N)`.
2. `SendToProxy` records its fourth argument (COMMAND/NOTIFY);
   `c4.proxy_messages(binding)` lists `{ command, params, kind }` in order.
3. `c4.advance(ms)`: moves `c4.now_ms` and fires the timers that fall due,
   in due order, including ones armed during the advance; repeating timers
   re-arm. `fire_timers()` stays as it is.
4. `t:fail(code, msg)` on a transfer (`OnDone` with that error and no
   response), `t.finished`, `c4.open_transfers()`.
5. `c4.json_decode_raises = true` makes `JsonDecode` raise on invalid JSON
   (the documented raise; the default stays nil and a message).
6. `fake.link_keypad(env, link, keypad_id, keypad_binding)` and
   `fake.unlink_keypad(...)`: a binding with the driver as provider and
   `OnBindingChanged` to the driver alone.
7. `C4:CreateNetworkConnection`, `C4:NetPortOptions`, `C4:NetConnect`,
   `C4:NetDisconnect`, `C4:SendToNetwork` recorded, and
   `fake.network_receive(env, binding, port, data, from)` calling
   `ReceivedFromNetwork` (for V5a; harmless otherwise).

## 11. Hardware checks before the first install

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

### 11.1 What the probe has shown so far (#17)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 12. Dev-loop actions and `tools/regress.sh`

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 13. M3 build split

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 14. The manual (Documentation tab)

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 15. Not in v1

- Gen 4 fans (`/device`, `/fixture`, two lights with colour temperature):
  refused (V4). Fans with fewer than six speeds: a package per speed count
  (`discrete_levels` is static).
- `proxy_fan_speed_connections`; Cycle Down and Direction links (309, 310
  reserved); a tap/double-tap/colour machine per link; more than one extra
  lit speed per link; fan LED colours from the driver, unless K6 and the
  owner bring V27 in (they did: V27 shipped from beta.2, #31).
- A subnet scan, ever; following to an address nobody announced, to a
  public address, or without the read that shows the pinned fan; adopting
  or learning another fan by itself, ever (V29 follows only the pinned fan:
  [`address-follow-design.md`](address-follow-design.md#1-decisions) F8).
  Taking a fan from `Found Fans` without the owner's pick (V30). A standing
  multicast listener; a "Fan Address Changed" event.
- Renaming the items by itself, ever: at start-up, after an update, a restore,
  a poll, a new address, a firmware or light-kit change, or from the first
  contact of a typed address; naming them after the app's `deviceName`; a
  number, room or suffix for two fans of one model; fuzzy or family-number
  matching of `fanType` (V28).
- Breeze on and off (**in since #111**, V31: the commands, link 311, the
  companion switch, since #121 the Breeze fan with the strengths, V32;
  still out: Breeze on the fan tile, which the fan proxy
  cannot show, gust speeds as speeds, a Breeze strength variable or event
  on the fan item, keypad links of the Breeze fan's own,
  an Extras page on the light, a UI Button companion, History entries, ECB
  3.3); UV-C; setting or clearing schedules and sleep timers; turning away
  mode or adaptive learning on; any destructive command (ECM §9).
- Fades and ramp rates on targets (the light has none; **in since 1.5**,
  simulated by the driver, [`light-fades-design.md`](light-fades-design.md));
  colour temperature.
- A "Changed Outside Control4" event (id 3 reserved); programming commands of
  the driver's own (since #111 the four Breeze commands, V31, and no
  others); History entries (ECC U11); detecting a second device on
  the same fan (ECC D17); several fans managed together.
- Restoring the light's keypad settings after a restore onto a new
  controller; `OnBindingValidate`.

## 16. What M0 and M1 may still change

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).

## 17. Open items for the owner

Moved to the archive: [archive/v1-design-history.md](archive/v1-design-history.md).
