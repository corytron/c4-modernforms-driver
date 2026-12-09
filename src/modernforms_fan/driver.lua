-- Modern Forms Fan driver (docs/v1-design.md): the coordinator. It builds the
-- modules of fan/ and common/ (the wire and the transport, the state model,
-- the fan proxy, the fan links, the light, the fan search and its list, the
-- item names),
-- hands each what touches Director as arguments, and wires the DriverWorks
-- entry points, the properties, the actions, the events and the Online
-- variable to them. Nothing here decides what the fan does: the model does
-- (sections 3, 4 and 6); the texts are fan/texts.lua's (section 7).
--
-- Wired the way the owner's Hue drivers are (corytron/c4-hue-driver): the
-- entry points go through common/dispatch.lua, the log through common/log.lua,
-- the light_v2 plumbing through common/device.lua, and the dev loop hooks in
-- as in the Hue Bridge driver: a guarded require of common/devloop.lua, which
-- only a dev build ships, a Dev Server property handler, and the loop started
-- last in late init. The loop's reload runs OnDriverDestroyed, this file again,
-- then OnDriverInit and OnDriverLateInit("DIT_UPDATING"), so all of this may
-- run twice in one Lua state: handlers are registered at load into the fresh
-- dispatch module, and every timer armed here is cancelled in
-- OnDriverDestroyed.
--
-- UpdateProperty, SetTimer and SendToProxy are not safe before
-- OnDriverLateInit [verified: API 22/_25.2], so the objects are built at load
-- but start nothing: messages that arrive first wait in dev.after_late_init,
-- and the model's first request goes out from late init.

local log = require("common.log")
local dispatch = require("common.dispatch")
local device = require("common.device")
local wire = require("fan.wire")
local transport_mod = require("fan.transport")
local model_mod = require("fan.model")
local texts = require("fan.texts")
local fanproxy_mod = require("fan.fanproxy")
local links_mod = require("fan.links")
local light_mod = require("fan.light")
local discovery_mod = require("fan.discovery")
local names = require("fan.names")
local rename_mod = require("fan.rename")
local follow_mod = require("fan.follow")
local search_mod = require("fan.search")
local found_mod = require("fan.found")
local breeze_mod = require("fan.breeze")
local breezeleds_mod = require("fan.breezeleds")
local speedleds_mod = require("fan.speedleds")
local ledhub_mod = require("fan.ledhub")
local ledrows_mod = require("fan.ledrows")
local fanmode = require("fan.mode")
local sun_mod = require("fan.sun")
local roomdark_mod = require("fan.roomdark")
local keepon = require("fan.keepon")

-- Prefix of every line this driver logs.
local LOG_PREFIX = "Modern Forms Fan"
log.set_prefix(LOG_PREFIX)

-- Section 2.2 and 2.4: the proxies' bindings, the search's dynamic binding (V5a),
-- the two events (section 2.7) and the light's and the fan's links.
local FAN_BINDING, LIGHT_BINDING = 5001, 5002
local FIND_BINDING, MDNS_PORT, MDNS_GROUP = 6001, 5353, "224.0.0.251"
-- breeze-design BZ2 (#111): the companion's binding and its class; BF-D7 (#121):
-- the Breeze fan's package, and the driver name of 1.2's light-type switch, which
-- GetBoundConsumerDevices reports for a device still bound [verified: hardware,
-- the Hue project; API 32/_3].
local BREEZE_BINDING, BREEZE_CLASS, BREEZE_DRIVER = 400, "MODERNFORMS_BREEZE", "modernforms_breeze_fan.c4z"
local OLD_BREEZE_NAME = "Modern Forms Breeze"
local EVENT_FAN_OFFLINE, EVENT_FAN_ONLINE = 1, 2
local LIGHT_LINKS = { [200] = true, [201] = true, [202] = true }
local FAN_LINKS = { [311] = true } -- 311 Fan Breeze (breeze-design BZ4)
for id = 300, 308 do
	FAN_LINKS[id] = true
end

-- Dev builds only (tools/build.sh --dev ships common/devloop.lua and
-- fan/devcmds.lua): the driver fetches its code from a server on the LAN and
-- reloads itself. See docs/dev-loop.md. Release builds have no such modules,
-- so both are nil there.
local function optional(name)
	local ok, module = pcall(require, name)
	if ok then
		return module
	end
	-- Absent in release builds (expected); anything else is a real error that
	-- must be visible. A missing module reads "not found" under busted and
	-- "An unknown error occurred" on the controller [hardware 2026-10-24, the
	-- Hue project].
	local reason = tostring(module):lower()
	if not (reason:find("not found", 1, true) or reason:find("unknown error", 1, true)) then
		print("[ERROR] " .. LOG_PREFIX .. ": " .. name .. " failed to load: " .. tostring(module))
	end
	return nil
end
local devloop = optional("common.devloop")
local devcmds = optional("fan.devcmds")

-- Director -------------------------------------------------------------------

local function now_ms()
	return C4:GetTime()
end

-- A timer the modules can cancel; its callback takes no arguments.
-- SetTimer's delay must be greater than 0 [API 34_timer/_1], so a due-now
-- timer waits 1 ms.
local TIMER_MAX_MS = 86400000 -- #214: no delay longer than a day reaches SetTimer
local function timer(ms, callback)
	local delay = tonumber(ms) or 1
	if delay ~= delay or delay > TIMER_MAX_MS then
		delay = TIMER_MAX_MS
	end
	return C4:SetTimer(math.max(1, math.floor(delay)), function()
		-- #214 (S2-8): a failing callback is logged, never raised into Director.
		local ok, err = pcall(callback)
		if not ok then
			log.error("a timer callback failed: %s", tostring(err))
		end
	end)
end

-- A value never written reads as no value at all on the house (HUE #298), so
-- the call is wrapped in parentheses: exactly one result.
local store = {
	get = function(key)
		return (C4:PersistGetValue(key))
	end,
	set = function(key, value)
		C4:PersistSetValue(key, value)
	end,
}

local dev = device.new({
	prefix = LOG_PREFIX,
	noun = "light",
	-- #141 LF-D3, LF-D4: the click rates (taps fade) and the Default Brightness Rate.
	settings = { "preset", "click_up", "click_down", "hold_up", "hold_down", "brightness_rate" },
	proxy_binding = LIGHT_BINDING,
})
local prop = dev.prop

-- The handler of one proxy command or link command; a message that arrives
-- before late init waits for it (GET_CURRENT_STATE comes at the add, and
-- DESIGNATE_PRESET persists).
local function on(binding, command, handler)
	local waiting = dev.after_late_init(command .. " on " .. tostring(binding), function(params)
		return handler(binding, params)
	end)
	dispatch.binding(binding)[command] = function(_, params)
		return waiting(params)
	end
end

local started = false -- late init has started the model
local os_info = nil -- C4:GetVersionInfo(), read at late init (S14)

-- Rows: written only when the text changes, so Composer's rows are not
-- rewritten by every poll.
local rows = {}
local function set_row(name, text)
	text = text or ""
	if rows[name] ~= text then
		prop(name, text)
		rows[name] = text
	end
end

-- A dynamic list: the items and the row shown. On the house the list's default
-- alone did not move the shown row; UpdateProperty beside it did (the Hue
-- project, 2026-10), so every list is written with both.
local function prop_list(name, items, selected)
	C4:UpdatePropertyList(name, table.concat(items, ","), selected)
	C4:UpdateProperty(name, selected)
end

-- Last Action keeps the full text; the always-on log carries only the last four
-- hex digits of a client id or MAC (section 3.7).
-- shown_count counts the writes, so a line written later (the rename suffix)
-- can tell whether anything else wrote Last Action in between (review of #37).
local shown_count = 0
local function show_result(text)
	shown_count = shown_count + 1
	log.always("%s", (text:gsub("%x%x%x%x%x%x%x%x(%x%x%x%x)", "...%1")))
	prop("Last Action", text)
end

local function result(key, args)
	show_result(texts.result(key, args))
end

-- Linear: "^%s*(.-)%s*$" rescans a long run of inner blanks at every step (#49).
local function trimmed(value)
	local text = value or ""
	local first = text:find("%S")
	if not first then
		return ""
	end
	local last = #text
	while last > first and text:find("^%s", last) do
		last = last - 1
	end
	return text:sub(first, last)
end

-- The modules ------------------------------------------------------------------

local model, fan, links, light, discovery, names_job, follower, search, found_list, breeze, bleds, sleds, ledhub, lrows
local roomdark -- the room dark at night pauses the LED animations (room-dark-pause-design)
local keypad_items = {} -- the Keypad Links list as written; a pick snaps back to its first row
local keypad_raw = {} -- the same list as links.lua gave it, before the LED settings note (#178)
local update_rows -- the keypad LED rows follow the bindings and the fan (#178); defined with the links
-- Found Fans as last written (auto-discovery-design 3): the rows, the entry
-- behind each item row, and the text the row was written with.
local found_shown = { items = {}, entries = {}, key = nil }
local draw_found -- writes Found Fans; set once the list and the scheduler exist

local function refresh_status()
	if not model then
		return
	end
	local view = model:status_view()
	-- S1 rather than S2 when no search can help: the list is failing, or a pinned
	-- device's empty Fan Address stops the search (auto-discovery-design AD5).
	view.failing = (found_list ~= nil and found_list:failing())
		or (model:identity() ~= nil and trimmed(Properties["Fan Address"]) == "")
	view.os = os_info
	-- min-on-design MO-D11: the Control4 level beside the fan's.
	if light then
		view.min_on = light:min_on()
		view.light_level = light:c4_level(view.st)
	end
	set_row("Status", texts.status(view))
end

local function show_identity(pin, info)
	set_row("Fan ID", texts.fan_id(pin))
	set_row("Fan Model", texts.fan_model(pin, info, info and info.has_wind))
	set_row("Firmware", texts.firmware(info))
end

-- The Online variable and the condition share this value; the model persists
-- it (mf_online) itself.
local online_now = false
local function set_online_variable(online)
	online_now = online and true or false
	C4:SetVariable("Online", online_now and "1" or "0")
end

local last_seen_at = nil
local listener = {}

function listener.settled(group, st, why)
	fan:settled(group, st, why)
	if group == "light" then
		light:settled(st, why)
	end
	if breeze and (group == "fan" or group == "breeze") then
		breeze:settled(group, st, why)
	end
	refresh_status()
end

-- #141 LF-D15, LF-D16: the model dropped what a group wanted (a failed or given-up
-- step, a refusal, an off from outside); a fade of the light ends there.
function listener.dropped(group, why)
	if group == "light" then
		light:dropped(why)
	end
end

function listener.idle(group, st)
	-- BF-D13 (#121): what the fan proxy held half way goes out when nothing follows.
	fan:idle(group, st)
	if breeze then
		breeze:idle(group)
	end
	if group == "light" then
		light:idle(st)
	end
end

-- What the Breeze LEDs follow (breeze-leds-design BL-D9, BL-D11): Breeze
-- mode in the shown state, its strength, and whether the fan is online.
-- The fan's airflow for the gusts (BL-D30): forward blows down, reverse up.
local AIRFLOW = { forward = "down", reverse = "up" }

local function leds_view(shown, phase)
	return {
		breeze = fanmode.breeze(shown),
		strength = shown and shown.wind_speed,
		online = phase == "online",
		direction = shown and AIRFLOW[shown.direction] or nil,
	}
end

-- The chase at a fixed speed (#159, speed-leds-design 3.1): fan mode, the
-- shown speed, the airflow as the fan names it, and whether it is online.
local function speed_view(shown, phase)
	return {
		fan_mode = fanmode.fan_on(shown),
		speed = shown and shown.speed,
		online = phase == "online",
		direction = shown and shown.direction,
	}
end

function listener.shown(shown)
	if breeze then
		breeze:shown(shown) -- first: link 311's LED reads it (BZ4)
	end
	-- Before the links, so the pixels are held before they look (breeze-leds-design
	-- 3.3); the hub tells the chase first, so it lets go before Breeze takes them
	-- (speed-leds-design SL-D2).
	local phase = model:phase()
	ledhub:update(leds_view(shown, phase), speed_view(shown, phase))
	links:shown(shown)
	light:shown()
	update_rows()
	refresh_status()
end

-- Section 6.1: the phase carries what the driver applies (detail.online for
-- the Online variable and the light, detail.event for the two events).
function listener.phase(phase, detail, old)
	-- The follower first (address-follow-design F2, F5), so a fault further on
	-- cannot keep it from arming: online is the pinned fan answering at Fan
	-- Address, the contact that ends a pending typed address.
	if follower then
		if phase == "online" then
			follower:contact()
		end
		follower:phase_changed(phase)
	end
	-- The search's mode follows the phase and the follower (auto-discovery-design 2).
	if search and started then
		search:changed()
	end
	light:phase(phase, detail)
	if breeze then
		breeze:phase(phase)
	end
	local shown = model:shown()
	ledhub:update(leds_view(shown, phase), speed_view(shown, phase))
	if detail and detail.online ~= nil then
		set_online_variable(detail.online)
	end
	if detail and detail.event == "offline" then
		C4:FireEventByID(EVENT_FAN_OFFLINE)
	elseif detail and detail.event == "online" then
		C4:FireEventByID(EVENT_FAN_ONLINE)
	end
	update_rows()
	refresh_status()
	log.debug("phase %s -> %s", tostring(old), tostring(phase))
end

function listener.info(pin, info)
	show_identity(pin, info)
	if started and draw_found then
		draw_found()
	end
	refresh_status()
end

-- Last Seen is written at most every 10 s (section 7.3).
function listener.seen(at_s, ms)
	if last_seen_at == nil or at_s < last_seen_at or at_s - last_seen_at >= 10 then
		last_seen_at = at_s
		set_row("Last Seen", texts.last_seen(at_s, ms))
	end
end

function listener.outside(_, user_data, at_s)
	set_row("Last Change By", texts.change_by(user_data, at_s, os.time()))
end

function listener.automations(st)
	local pin = model:identity()
	set_row("Fan Automations", texts.automations(st, pin and pin.generation))
end

function listener.result(key, args)
	result(key, args)
end

local transport = transport_mod.new({
	now = now_ms,
	timer = timer,
	url = function()
		return C4:url()
	end,
	on_idle = function()
		if model then
			model:on_idle()
		end
	end,
	log = log,
})

model = model_mod.new({
	transport = transport,
	wire = wire,
	now = now_ms,
	timer = timer,
	clock = os.time,
	store = store,
	log = log,
	listener = listener,
})

-- Hardware K11 (2026-10-27): the fan runs in reverse and keeps answering, so
-- the capability is declared (driver.xml can_reverse True).
fan = fanproxy_mod.new({
	model = model,
	on = on,
	send = function(command, params)
		C4:SendToProxy(FAN_BINDING, command, params, "NOTIFY")
	end,
	store = store,
	can_reverse = true,
	log = log,
})

-- Keypad Links (section 7.3): the property list, the first row the pick.
local function write_keypad_links(items)
	keypad_raw = items
	-- The first row says whether the keypad LED rows are shown (#178, KL-D7).
	local shown = lrows and lrows:shown()
	if shown ~= nil and items[1] then
		local copy = {}
		for index, item in ipairs(items) do
			copy[index] = item
		end
		-- RD-D10: while the room is dark at night, the note says the animations are paused.
		copy[1] = items[1] .. texts.keypad_leds_note(shown, roomdark ~= nil and roomdark:paused())
		items = copy
	end
	keypad_items = items
	prop_list("Keypad Links", items, items[1])
end

-- The keypad LED rows (#178, keypad-leds-visibility-design): shown while a
-- button is bound to a fan speed link (KL-D2); the Breeze-only rows also need
-- a fan with Breeze, unknown until the fan has answered (KL-D3).
local speed_bound = false
function update_rows(list)
	if list then
		speed_bound = next(list) ~= nil
	end
	if not lrows then
		return
	end
	-- What the fan last said about Breeze, restored info included and kept while
	-- it is offline; nil only when it never said (KV27).
	local info = model and model:info()
	local has_breeze = nil
	if type(info) == "table" and info.has_wind ~= nil then
		has_breeze = info.has_wind == true
	end
	lrows:update({ speed_bound = speed_bound, has_breeze = has_breeze })
end

-- Breeze on the keypad LEDs (#137, breeze-leds-design): created before the
-- links, which reach it through closures, as it reaches them.
bleds = breezeleds_mod.new({
	paint = function(link, colour, with_state, preload)
		links:paint(link, colour, with_state, preload)
	end,
	settle = function(link)
		links:settle(link)
	end,
	light = function(link, lit)
		links:light(link, lit)
	end,
	timer = timer,
	now = now_ms,
	random = function(lo, hi)
		return math.random(lo, hi)
	end,
	log = log,
})

-- The chase at a fixed speed (#159, speed-leds-design): a second engine on the
-- same pixels, and the hub that gives each pixel one owner (SL-D1, SL-D2).
sleds = speedleds_mod.new({
	paint = function(link, colour, with_state, preload)
		links:paint(link, colour, with_state, preload)
	end,
	settle = function(link)
		links:settle(link)
	end,
	light = function(link, lit)
		links:light(link, lit)
	end,
	lit = function(link)
		return links:lit(link, model:shown()) == true
	end,
	colour = function(speed)
		return links:colour_for(300 + speed, speed)
	end,
	blocked = function(link)
		return bleds:held(link)
	end,
	timer = timer,
	now = now_ms,
	log = log,
})
ledhub = ledhub_mod.new({ breeze = bleds, speed = sleds, log = log })

-- room-dark-pause-design (#233): the speed chase and the Breeze animation
-- pause once every light in this room is off after sunset, and resume when one
-- comes on (RD-D3 to RD-D9). The room's lights are its light_v2 proxies [API
-- 22_miscellaneous/_9-GetDevices.md, _33-RoomGetID.md]; each one's Light State
-- (variable 1000, light_v2 proxy protocol 30_Light_v2_variables) is watched
-- [API 36_variable/_10-RegisterVariableListener.md, _11]. fan/roomdark.lua
-- decides and logs; nothing reaches it before late init.
local LIGHT_STATE_VARIABLE = 1000
local ROOM_DARK_KEY = "mf_room_dark_pause" -- build 244 saved the pause; deleted at the start since #240 (RD-D8)
local room_started = false

-- RD-D13 (#240): the lights picked in Pause Ignores Lights, by proxy or
-- device id (a DEVICE_SELECTOR value is a comma list of ids [FUND
-- 15_composerpro_interface_into_the_sdk/_3.1-DEVICESELECTOR.md]).
local function ignored_lights()
	local out = {}
	for id in tostring(Properties["Pause Ignores Lights"] or ""):gmatch("%d+") do
		out[tonumber(id)] = true
	end
	return out
end
-- #269: each light's verdict from its last readable keep-on programming, by device id. A read that fails keeps
-- that verdict (IL-D3: only a light never read counts), so one failed read neither ends nor starts a pause.
-- Not saved: a restart reads afresh (RD-D8).
local keepon_last = {}
roomdark = roomdark_mod.new({
	lights = function()
		local room = tonumber(C4:RoomGetId())
		if not room then
			return nil, "the driver's room is unknown"
		end
		local devices = C4:GetDevices({ C4iNames = "light_v2.c4i" }, tostring(room))
		local ignored = ignored_lights()
		local out, left = {}, {}
		for id, info in pairs(type(devices) == "table" and devices or {}) do
			local n = tonumber(id)
			if n ~= nil then
				local name = type(info) == "table" and type(info.deviceName) == "string" and info.deviceName
					or ("device " .. n)
				local skip = ignored[n] == true
				if not skip and type(info) == "table" and type(info.protocol) == "table" then
					for protocol_id in pairs(info.protocol) do
						skip = skip or ignored[tonumber(protocol_id)] == true
					end
				end
				-- IL-D1 to IL-D3 (#247): a light Control4 programming keeps on is left out; unreadable counts unless
				-- an earlier read said kept (#269).
				local why = skip and "in Pause Ignores Lights" or nil
				if not skip then
					local kept, reason = keepon.check(n, function(proxy, event)
						return C4:GetCodeItems(proxy, event)
					end)
					local unreadable = not kept and tostring(reason):find("programming unreadable", 1, true) == 1
					if not unreadable then
						keepon_last[n] = kept == true
					elseif keepon_last[n] == true then
						kept, reason = true, "kept on by Control4 programming, as last read (now " .. tostring(reason) .. ")"
					end
					if kept then
						why = reason
					end
				end
				if why then
					left[#left + 1] = { id = n, text = string.format("%s (%d): %s", name, n, why) }
				else
					out[n] = name
				end
			end
		end
		-- IL-D7: what was left out and why, in Composer and the log.
		table.sort(left, function(a, b) return a.id < b.id end)
		local lines = {}
		for i, item in ipairs(left) do
			lines[i] = item.text
		end
		local shown = #lines > 0 and table.concat(lines, "; ") or "None"
		prop("Pause Leaves Out", shown)
		log.info("Room lights: left out: %s", shown)
		return out
	end,
	listen = function(id)
		C4:RegisterVariableListener(id, LIGHT_STATE_VARIABLE)
		return true
	end,
	unlisten = function(id)
		C4:UnregisterVariableListener(id, LIGHT_STATE_VARIABLE)
	end,
	on_change = function(paused)
		sleds:configure({ paused = paused })
		bleds:configure({ paused = paused })
		write_keypad_links(keypad_raw)
	end,
	log = log,
})

links = links_mod.new({
	model = model,
	fan = fan,
	on = on,
	send = function(binding, command, params, kind)
		C4:SendToProxy(binding, command, params, kind)
	end,
	now = now_ms,
	timer = timer,
	bound = function(link)
		return C4:GetBoundConsumerDevices(C4:GetDeviceID(), link)
	end,
	display = function(id)
		return C4:GetDeviceDisplayName(id)
	end,
	list = write_keypad_links,
	-- Link 311, Fan Breeze (breeze-design BZ4): a press toggles, the LED shows Breeze.
	breeze_toggle = function()
		if breeze then
			breeze:toggle()
		end
	end,
	breeze_blows = function()
		return breeze ~= nil and breeze:blows_shown()
	end,
	-- The Breeze LEDs and the chase, through the hub (breeze-leds-design 3.2,
	-- BL-D15, BL-D16; speed-leds-design 3.2).
	held = function(link)
		return ledhub:held(link)
	end,
	repaint = function(link)
		ledhub:repaint(link)
	end,
	pixels = function(list)
		ledhub:set_pixels(list)
		update_rows(list)
	end,
	log = log,
})

-- The keypad LED rows (#178, keypad-leds-visibility-design 2.1): shown or
-- hidden by binding; display only (KL-D5).
lrows = ledrows_mod.new({
	set_hidden = function(name, hidden)
		C4:SetPropertyAttribs(name, hidden and 1 or 0)
	end,
	timer = timer,
	now = now_ms,
	-- L44 or L45 only when a binding changed it, not for the hide late init arms
	-- (KL-D7); Keypad Links' note follows either way.
	changed = function(shown, cause)
		if cause == "binding" then
			result(shown and "keypad_leds_shown" or "keypad_leds_hidden")
		end
		write_keypad_links(keypad_raw)
	end,
	log = log,
})

light = light_mod.new({
	model = model,
	dev = dev,
	on = on,
	now = now_ms,
	timer = timer,
	log = log,
})

-- The search (V5a, K10, auto-discovery-design): a dynamic binding to the mDNS
-- group, created once. Every closed window, the scheduler's or the follower's,
-- feeds the list (on_window).
local on_window -- set below, once the list exists
local find_connection = false
discovery = discovery_mod.new({
	open = function()
		local ok, err = pcall(function()
			if not find_connection then
				-- The binding survives a dev reload of this file and cannot be
				-- removed, so a second create is allowed to fail.
				pcall(C4.CreateNetworkConnection, C4, FIND_BINDING, MDNS_GROUP)
				find_connection = true
			end
			C4:NetConnect(FIND_BINDING, MDNS_PORT, "MULTICAST")
		end)
		if not ok then
			log.debug("Search: could not open the connection: %s", tostring(err)) -- warned once per streak by the list
		end
		return ok
	end,
	send = function(bytes)
		return (pcall(C4.SendToNetwork, C4, FIND_BINDING, MDNS_PORT, bytes))
	end,
	close = function()
		pcall(C4.NetDisconnect, C4, FIND_BINDING, MDNS_PORT)
	end,
	timer = timer,
	now = now_ms,
	on_window = function(list, err, heard)
		if on_window then
			on_window(list, err, heard)
		end
	end,
	-- #214 (S1-5): the pinned fan's answers keep places of their own in a window.
	pin = function()
		local p = model:identity()
		return p and p.mac or nil
	end,
	log = log,
})

-- Following the pinned fan to a new address (address-follow-design, #39):
-- search windows for the pinned MAC while the fan is not at Fan Address,
-- one read-only check of what answers, then the model moves.
follower = follow_mod.new({
	find = function(cb)
		return discovery:find(cb)
	end,
	candidates = discovery_mod.candidates,
	follow = function(address, mac12, cb)
		model:follow(address, mac12, cb)
	end,
	phase = function()
		return model:phase()
	end,
	identity = function()
		return model:identity()
	end,
	address = function()
		return trimmed(Properties["Fan Address"])
	end,
	enabled = function()
		return Properties["Follow Address Changes"] ~= "Off"
	end,
	timer = timer,
	now = now_ms,
	-- Read at the first arm, after late init: never at load (API 22/_11). The
	-- follower draws its jitter from a generator of its own, seeded from it.
	seed = function()
		return C4:GetDeviceID()
	end,
	on_followed = function(address, was)
		prop("Fan Address", address)
		result("followed", { pin = model:identity(), address = address, was = was })
		refresh_status()
	end,
	on_refused = function()
		result("follow_refused", { pin = model:identity() })
	end,
	log = log,
})

-- The fans heard, kept across windows (auto-discovery-design 3).
found_list = found_mod.new({
	usable = discovery_mod.usable,
	now = function()
		return now_ms() / 1000
	end,
	log = log,
})

-- The scheduler's mode (auto-discovery-design 2), in the contract's order. A
-- pinned fan that is away is the follower's (standby) or, with following Off or
-- a typed address waiting, nobody's (quiet: Off keeps meaning no windows, F7).
local function search_mode()
	local pin = model:identity()
	if pin and trimmed(Properties["Fan Address"]) == "" then
		return "stopped"
	end
	local state = follower:state()
	if type(state) == "string" and state:find("^armed") then
		return "standby"
	end
	if not pin or model:phase() == "unset" then
		return "seek"
	end
	return "quiet"
end

-- Writes Found Fans when its text changed, or always with force (a pick snaps
-- back: Composer then shows the picked row, whatever was written last). The
-- value is the waiting pick's row, else the summary.
local keep_timer = nil -- #214: redraws Found Fans when a waiting pick lapses
local function cancel_keep_timer()
	if keep_timer then
		pcall(function()
			keep_timer:Cancel()
		end)
		keep_timer = nil
	end
end

draw_found = function(force)
	if not found_list then
		return
	end
	local pin = model:identity()
	local state = "listed"
	if search_mode() == "stopped" then
		state = "stopped"
	elseif not found_list:heard_once() then
		state = "looking"
	elseif found_list:failing() then
		state = "failing"
	end
	local entries = found_list:entries(pin and pin.mac or nil)
	local summary, items = texts.found_rows({
		state = state, pinned = pin ~= nil, entries = entries, info = model:info(),
	})
	-- #214 (S1-5): two rows never read the same.
	items = found_mod.distinct(items or {}, entries, { summary })
	local shown = { summary }
	local behind = {}
	local overflow = #entries > texts.MAX_FOUND
	local kept = found_list:kept()
	local value = summary
	for index, item in ipairs(items) do
		shown[#shown + 1] = item
		local entry = entries[index]
		if entry and not (overflow and index == #items) then
			behind[item] = entry
			if kept and entry.key == kept.key then
				value = item
			end
		end
	end
	local key = table.concat(shown, "\n") .. "\n=" .. value
	if force or key ~= found_shown.key then
		prop_list("Found Fans", shown, value)
		found_shown = { items = shown, entries = behind, key = key }
	end
end

on_window = function(_, err, heard)
	found_list:window(heard, err)
	draw_found()
	refresh_status()
end

search = search_mod.new({
	find = function(cb)
		return discovery:find(cb)
	end,
	last_closed = function()
		return discovery:last_closed()
	end,
	mode = search_mode,
	timer = timer,
	now = now_ms,
	-- Read at the first plan, after late init: never at load (API 22/_11).
	seed = function()
		return C4:GetDeviceID()
	end,
	log = log,
})

-- Properties ---------------------------------------------------------------------

-- Fan Address: a new epoch and a contact, or S1 and S3 (section 3.5). Late init
-- reads the value itself, so an edit before it is ignored.
dispatch.properties["Fan_Address"] = function(value)
	if not started then
		return
	end
	-- The owner's typed address wins until the pinned fan answers there (F5).
	-- Two values are no such edit: an empty one is the stop switch (the
	-- follower never looks without an address), and the address the pinned fan
	-- was last seen at, typed back, resumes (v1-design 3.5): it is known to be
	-- the fan's, as a contact there would show.
	local typed = trimmed(value)
	local pin = model:identity()
	if pin and pin.address and typed == pin.address then
		follower:contact()
	elseif typed ~= "" then
		follower:address_edited()
	end
	model:set_address(value)
	search:changed()
	draw_found()
	refresh_status()
end

-- Follow Address Changes (F7): On by default; Off stops every window.
dispatch.properties["Follow_Address_Changes"] = function(value)
	follower:switch(value ~= "Off")
	if started then
		search:changed()
	end
end

dispatch.properties["Poll_Interval_(s)"] = function(value)
	local seconds = tonumber(value)
	if seconds then
		model:set_poll_interval(seconds)
	end
end

-- min-on-design MO-D9, MO-D10 (#195): late init's replay takes the value
-- without sending anything; an edit afterwards acts at once. A refused value
-- keeps the one in use and writes it back.
dispatch.properties["Light_Min_On_(%)"] = function(value)
	local ok, why = light:set_min_on(value, started and "property" or "load")
	if not ok then
		local kept = light:min_on()
		log.warn("Light Min On (%%) %s refused (%s); keeping %d", tostring(value), tostring(why), kept)
		prop("Light Min On (%)", tostring(kept))
	end
	refresh_status()
end

-- "Speed 3" -> 3, "No other speed" -> nil (V26).
for speed = 1, 6 do
	dispatch.properties["Speed_" .. speed .. "_Link_Also_Lit_At"] = function(value)
		local also = tonumber(tostring(value):match("^Speed (%d)$"))
		links:set_also(speed, also)
	end
end

-- Speed LED Colors (V27, #31). A COLOR_SELECTOR holds "r,g,b" in decimal
-- (Fundamentals, 15_composerpro_interface_into_the_sdk/_5-COLORSELECTOR.md);
-- links want "rrggbb". Anything else reads as nothing and links.lua warns.
local function color_hex(value)
	local text = tostring(value or "")
	local r, g, b = text:match("^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$")
	r, g, b = tonumber(r), tonumber(g), tonumber(b)
	if r and r <= 255 and g <= 255 and b <= 255 then
		return string.format("%02x%02x%02x", r, g, b)
	end
	return text:match("^#?(%x%x%x%x%x%x)$")
end

-- Every colour row is read together, so one change or the replay at late init
-- hands links.lua the whole set.
local function apply_colors()
	local function read(name)
		local raw = Properties[name]
		local hex = color_hex(raw)
		if hex == nil and trimmed(raw) ~= "" then
			log.warn("%s %s is not a colour (red,green,blue from 0 to 255); ignored", name, tostring(raw))
		end
		return hex
	end
	local colors = {}
	for speed = 1, 6 do
		colors[speed] = read("Speed " .. speed .. " LED Color")
	end
	local mode = Properties["Speed LED Colors"] == "Per speed" and "per_speed" or "keypad"
	links:set_colors(mode, colors, read("Speed LED Off Color"))
end

-- Night for the Breeze LEDs (breeze-leds-design BL-D28, BL-D29) and for the
-- pause in a dark room (room-dark-pause-design RD-D5): from the project's
-- location, the one Director computes its own sunrise and sunset from [API
-- 24_properties/_2], worked out again at every sunrise and sunset (and every
-- 6 h) while either needs it. The Breeze animation's colours are scaled; the
-- pause hears night or day, and the room's lights are read again at each look
-- (RD-D3).
local NIGHT_RECHECK_MS = 6 * 3600 * 1000
local PAUSE_AFTER_SUNRISE_S = 1800 -- RD-D5 (#240): the pause's window ends 30 min after sunrise
local CLOCK_SET_S = 1577836800 -- 2020-01-01: before it the controller's clock is not set
local night_timer, night_said = nil, nil

local function project_property(name)
	local ok, value = pcall(function()
		return C4:GetProjectProperty(name)
	end)
	return ok and value or nil
end

local function cancel_night_timer()
	if night_timer then
		pcall(function()
			night_timer:Cancel()
		end)
		night_timer = nil
	end
end

-- Each different line once, so the 6-hourly look does not repeat itself.
-- A line dropped because Debug Mode was Off is not remembered, so it is
-- written at the next look once Debug Mode is On (#240).
local function say_night(template, ...)
	local line = string.format(template, ...)
	if line ~= night_said and log.enabled("info") then
		night_said = line
		log.info("Night: %s", line)
	end
end

local apply_night
apply_night = function()
	cancel_night_timer()
	local percent = tonumber(Properties["Breeze LED Night Brightness (%)"]) or 50
	local gusts = Properties["Breeze LED Animation"] == "Gusts"
	local pause = Properties["Pause LED Animations"] ~= "Never"
	if not gusts and not pause then
		bleds:configure({ night = false, night_percent = percent })
		roomdark:set_night(false)
		return
	end
	local night, next_change = false, nil
	local window = false
	local now = os.time()
	local lat, lon_or_why = sun_mod.location(project_property("Latitude"), project_property("Longitude"))
	if not lat then
		say_night("never night: %s", tostring(lon_or_why))
	elseif now < CLOCK_SET_S then
		say_night("never night: the controller's clock is not set")
	else
		night, next_change = sun_mod.night(lat, lon_or_why, now)
		-- RD-D5 (#240): the pause's window ends 30 minutes after sunrise.
		local window_change
		window, window_change = sun_mod.night(lat, lon_or_why, now, PAUSE_AFTER_SUNRISE_S)
		if next_change then
			say_night("%s until %s; the LED pause's window %s until %s", night and "night" or "day",
				os.date("%H:%M", next_change), window and "open" or "closed",
				window_change and os.date("%H:%M", window_change) or "?")
		else
			say_night("%s: the sun neither rises nor sets today", night and "night" or "day")
		end
		if window_change and (not next_change or window_change < next_change) then
			next_change = window_change
		end
	end
	bleds:configure({ night = gusts and night == true, night_percent = percent })
	-- #268, IL-D5: the window opens on a fresh list (scan, then open) and closes before the scan, so no
	-- decision is ever taken on the last scan's list of lights.
	if window == true then
		if room_started then
			roomdark:scan("the look at the sun")
		end
		roomdark:set_night(true)
	else
		roomdark:set_night(false)
		if room_started then
			roomdark:scan("the look at the sun")
		end
	end
	local wait_ms = NIGHT_RECHECK_MS
	if next_change then
		wait_ms = math.min(wait_ms, math.max(1000, (next_change - now + 5) * 1000))
	end
	night_timer = timer(wait_ms, apply_night)
end

-- Breeze LED Animation, Bottom, Step and Night Brightness (breeze-leds-design
-- section 2, BL-D3, BL-D18, BL-D28): every row read together, with Speed LED
-- Colors' mode.
local function apply_breeze_leds()
	local enabled = Properties["Breeze LED Animation"] == "Gusts"
	local per_speed = Properties["Speed LED Colors"] == "Per speed"
	bleds:configure({
		enabled = enabled,
		per_speed = per_speed,
		bottom = Properties["Breeze LED Bottom"] == "Highest speed" and 6 or 1,
		step = tonumber(Properties["Breeze LED Step (ms)"]) or breezeleds_mod.STEP_DEFAULT,
	})
	apply_night()
	-- L42 for a change the owner makes, not for the late-init replay.
	if enabled and not per_speed and started then
		result("breeze_leds_need_per_speed")
	end
end

-- The chase at a fixed speed (speed-leds-design section 2, SL-D6, SL-D8, SL-D9),
-- with Speed LED Colors' mode and the keypad's orientation from Breeze LED Bottom.
local SPEED_LED_SPEEDS = { ["Speeds 2 to 5"] = "2-5", ["Speeds 1 to 6"] = "1-6" }
local function apply_speed_leds()
	local speeds = SPEED_LED_SPEEDS[Properties["Speed LED Animation"]] or "off"
	local per_speed = Properties["Speed LED Colors"] == "Per speed"
	sleds:configure({
		speeds = speeds,
		per_speed = per_speed,
		bottom = Properties["Breeze LED Bottom"] == "Highest speed" and 6 or 1,
		rest = tonumber(Properties["Speed LED Rest (s)"]) or speedleds_mod.REST_DEFAULT,
	})
	-- L43 for a change the owner makes, not for the late-init replay.
	if speeds ~= "off" and not per_speed and started then
		result("speed_leds_need_per_speed")
	end
end

dispatch.properties["Speed_LED_Colors"] = function()
	-- The LED engines first: leaving Per speed settles the pixels while the links
	-- still send the per-speed colours, so no frame colour stays on a button.
	apply_breeze_leds()
	apply_speed_leds()
	apply_colors()
end
dispatch.properties["Breeze_LED_Animation"] = apply_breeze_leds
dispatch.properties["Breeze_LED_Bottom"] = function()
	apply_breeze_leds()
	apply_speed_leds()
end
dispatch.properties["Speed_LED_Animation"] = apply_speed_leds
dispatch.properties["Speed_LED_Rest_(s)"] = apply_speed_leds
-- RD-D2: the pause in a dark room at night, on unless set to Never; the
-- look at the sun follows, and with it a scan of the room's lights.
-- Enabling looks at the sun (and scans) first, so the start is checked on a fresh list (#268); Never ends a
-- pause first, so it is named as the reason.
dispatch.properties["Pause_LED_Animations"] = function(value)
	if value == "Never" then
		roomdark:configure({ enabled = false })
		apply_night()
	else
		apply_night()
		roomdark:configure({ enabled = true })
	end
end
-- RD-D13 (#240): the lights that do not count, applied by reading the room again.
dispatch.properties["Pause_Ignores_Lights"] = function()
	if room_started then
		roomdark:scan("Pause Ignores Lights")
	end
end
dispatch.properties["Breeze_LED_Step_(ms)"] = apply_breeze_leds
dispatch.properties["Breeze_LED_Night_Brightness_(%)"] = apply_breeze_leds
-- A colour change during a chase ends it first (speed-leds-design SL-D11): the
-- chase relights the selected button with the colour it loaded, so the links
-- must send the new one themselves, which they do only to pixels nobody holds.
local function apply_colors_after_chase()
	for link = 301, 306 do
		if sleds:held(link) then
			sleds:repaint(link)
			break
		end
	end
	apply_colors()
end
dispatch.properties["Speed_LED_Off_Color"] = apply_colors_after_chase
for speed = 1, 6 do
	dispatch.properties["Speed_" .. speed .. "_LED_Color"] = apply_colors_after_chase
end

-- Keypad Links lists; a pick changes nothing and snaps back to the first row.
dispatch.properties["Keypad_Links"] = function()
	if keypad_items[1] then
		C4:UpdateProperty("Keypad Links", keypad_items[1])
	end
end


-- Dev loop -----------------------------------------------------------------------

if devloop then
	dispatch.properties["Dev_Server"] = function(value)
		local host = trimmed(value)
		if host == "" then
			devloop.stop()
		elseif started then
			log.always("dev loop: starting against %s", host)
			devloop.start(host)
		end
	end
end

-- Naming the two items after the fan's product name (fan-name-design, #37):
-- only on Use Selected Fan (guarded) and Name Items After Fan (forced).
local function one_consumer(binding)
	local found_id, count = nil, 0
	for id in pairs(C4:GetBoundConsumerDevices(C4:GetDeviceID(), binding) or {}) do
		found_id, count = id, count + 1
	end
	return count == 1 and found_id or nil
end

-- The id when it is one of this device's own proxies, as GetDevices lists them
-- under "proxies" (API 22_miscellaneous/_9, example 3), else nil.
local function own_proxy(proxies, id)
	if id == nil then
		return nil
	end
	for key in pairs(proxies) do
		if tonumber(key) == tonumber(id) then
			return id
		end
	end
	return nil
end

-- Both items, or neither: each must be the one bound consumer of its binding,
-- one of this device's own proxies, and not this device itself (review of #37,
-- finding 5). Anything else answers no_ids, so nothing else is ever renamed.
local function item_ids()
	local me = C4:GetDeviceID()
	local ok, devices = pcall(C4.GetDevices, C4, { DeviceIds = tostring(me) })
	if not ok or type(devices) ~= "table" then
		return nil, nil
	end
	local entry
	for key, value in pairs(devices) do
		if tonumber(key) == tonumber(me) then
			entry = value
		end
	end
	if type(entry) ~= "table" or type(entry.proxies) ~= "table" then
		return nil, nil
	end
	local fan_id = own_proxy(entry.proxies, one_consumer(FAN_BINDING))
	local light_id = own_proxy(entry.proxies, one_consumer(LIGHT_BINDING))
	if fan_id == nil or light_id == nil or tonumber(fan_id) == tonumber(light_id)
		or tonumber(fan_id) == tonumber(me) or tonumber(light_id) == tonumber(me) then
		return nil, nil
	end
	return fan_id, light_id
end

names_job = rename_mod.new({
	ids = item_ids,
	display_name = function(id)
		return C4:GetDeviceDisplayName(id)
	end,
	rename = function(id, name)
		C4:RenameDevice(id, name) -- API 22_miscellaneous/_32-RenameDevice.md: a proxy id
	end,
	fan_type = function()
		local info = model:info()
		return info and info.fan_type or nil
	end,
	pinned = function()
		return model:identity() ~= nil
	end,
	lookup = names.lookup,
	light = names.light,
	defaults = names.DEFAULTS,
	timer = timer,
	store = store,
	now = os.time,
	log = log,
})

-- Breeze (breeze-design, #111): the commands, the variable, the events, the
-- condition and the companion switch; link 311 goes through links.
local function fan_item_name()
	local id = one_consumer(FAN_BINDING)
	local name = id and C4:GetDeviceDisplayName(id) or nil
	if type(name) ~= "string" or name == "" then
		name = "Modern Forms Fan"
	end
	return name
end

breeze = breeze_mod.new({
	model = model,
	preset = function()
		return fan:preset()
	end,
	set_variable = function(value)
		C4:SetVariable("Breeze", value)
	end,
	fire = function(id)
		C4:FireEventByID(id)
	end,
	persist = function(key, value)
		store.set(key, value)
	end,
	recall = function(key)
		return store.get(key)
	end,
	result = result,
	companions = function()
		local ids = {}
		for id in pairs(C4:GetBoundConsumerDevices(C4:GetDeviceID(), BREEZE_BINDING) or {}) do
			ids[#ids + 1] = tonumber(id) or id
		end
		table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
		return ids
	end,
	send = function(id, command, params)
		C4:SendToDevice(id, command, params)
	end,
	-- API 9_helper/_0.1-AddDevice.md: for user-initiated use, as this click is.
	add_device = function(name, cb)
		C4:AddDevice(BREEZE_DRIVER, C4:RoomGetId(), name, cb)
	end,
	bind = function(id)
		return (pcall(C4.Bind, C4, C4:GetDeviceID(), BREEZE_BINDING, id, 1, BREEZE_CLASS))
	end,
	item_name = fan_item_name,
	-- BF-D10: a bound 1.2 switch gets L41 instead of L37.
	old_companion = function(id)
		local bound = C4:GetBoundConsumerDevices(C4:GetDeviceID(), BREEZE_BINDING) or {}
		local name = bound[id]
		if name == nil then name = bound[tonumber(id)] end
		if name == nil then name = bound[tostring(id)] end
		return name == OLD_BREEZE_NAME
	end,
	log = log,
})

-- The rename job's outcomes as Last Action keys (fan-name-design 2.3).
local NAME_RESULTS = {
	renamed = "name_renamed", same = "name_same", no_name = "name_unknown", no_type = "name_no_type",
	no_ids = "name_no_ids", unconfirmed = "name_unconfirmed", no_pin = "name_no_pin", busy = "name_busy",
}

local stop_devcmds = nil
if devloop and devcmds then
	local commands, stop = devcmds.new({
		model = model,
		names = names_job,
		follow = follower,
		search = search,
		fan = fan,
		links = links,
		light = light,
		prop = prop,
		inject = function(binding, command, params)
			return ReceivedFromProxy(binding, command, params)
		end,
		request = function(req, callback)
			return model:request(req, callback)
		end,
		log = log,
	})
	stop_devcmds = stop
	devloop.set_signed_commands(commands)
	devloop.set_redactor(devcmds.redactor(function()
		return model:identity()
	end))
end

-- Actions ------------------------------------------------------------------------

-- Takes the fan at `address` (mac: the one picked, or nil for Fan Address):
-- Use Selected Fan's path (section 3.5), also for a pick in Found Fans
-- (auto-discovery-design 4). A stale list answers not_picked or no_answer and
-- asks once more at once.
local function take_fan(address, mac)
	-- A window open now drops its candidates (address-follow-design F4).
	follower:clicked()
	model:use_fan(address, mac, function(key, args)
		found_list:drop()
		draw_found(true)
		if key == "nothing_to_use" then
			args = nil
		end
		if key == "moved" or key == "now_using" then
			prop("Fan Address", address)
		end
		-- min-on-design MO-D13: a new fan keeps the Min On; say so once.
		if key == "now_using" and light and light:min_on() > 0 then
			log.info("Light Min On is %d %%; check it for this fan's light", light:min_on())
		end
		result(key, args)
		refresh_status()
		search:changed()
		if key == "not_picked" or key == "no_answer" then
			search:poke("stale")
		end
		local shown = shown_count
		-- A fan pinned by the click: the guarded rename, then the same line again
		-- with its suffix (fan-name-design N4), unless something else wrote Last
		-- Action in the meantime: that line stays and the log has the ending.
		if key == "already" or key == "moved" or key == "now_using" then
			names_job:run("guarded", function(outcome)
				local suffix = texts.rename_suffix(outcome)
				if suffix == "" then
					return
				end
				if shown_count == shown then
					show_result(texts.result(key, args) .. suffix)
				else
					log.always("names: Use Selected Fan ended %q; Last Action has a later line", suffix)
				end
			end)
		end
	end)
end

-- Found Fans, after Set (auto-discovery-design 4): a fan's row takes it at
-- once; a different fan on a device already pinned waits for Use Selected Fan
-- (L32); the summary, the overflow row or a row of an older list do nothing.
-- The late-init replay comes before `started` and is ignored.
dispatch.properties["Found_Fans"] = function(value)
	if not started then
		return
	end
	local entry = found_shown.entries[value]
	if not entry then
		draw_found(true)
		return
	end
	if model:identity() and not entry.own then
		found_list:keep(entry.key)
		result("picked_wait", { instance = entry.instance })
		draw_found(true)
		-- #214 (S2-1): the pick waits KEEP_MS for Use Selected Fan; the row is
		-- redrawn once it has lapsed.
		cancel_keep_timer()
		keep_timer = timer(found_mod.KEEP_MS + 1000, function()
			keep_timer = nil
			draw_found(true)
		end)
		return
	end
	found_list:drop()
	take_fan(entry.address, entry.mac)
end

-- Use Selected Fan: the waiting pick, else Fan Address (section 3.5).
dispatch.actions["Use_Selected_Fan"] = function()
	local kept = found_list:kept()
	local address, mac
	if kept then
		address, mac = kept.address, kept.mac
	else
		address = trimmed(Properties["Fan Address"])
		if address == "" then
			address = nil
		end
	end
	if not address then
		follower:clicked()
		result("nothing_to_use")
		return
	end
	take_fan(address, mac)
end

-- Name Items After Fan: the forced rename (fan-name-design N5).
dispatch.actions["Name_Items_After_Fan"] = function()
	names_job:run("forced", function(outcome, args)
		result(NAME_RESULTS[outcome] or "name_unconfirmed", args)
	end)
end

-- Breeze (breeze-design BZ3, BZ11): the programming commands, the action and
-- the companion's messages (C4:SendToDevice lands in ExecuteCommand).
for _, name in ipairs({ "Breeze_On", "Breeze_Off", "Toggle_Breeze", "Set_Breeze_Strength" }) do
	dispatch.commands[name] = function(params)
		breeze:command(name, params)
	end
end
dispatch.actions["Add_Breeze_Fan"] = function()
	breeze:add_switch()
end
for _, name in ipairs({ "MF_BREEZE_SET", "MF_BREEZE_TOGGLE", "MF_BREEZE_CYCLE", "MF_BREEZE_HELLO" }) do
	dispatch.commands[name] = function(params)
		breeze:companion(name, params)
	end
end

dispatch.actions["Reboot_Fan"] = function()
	model:reboot(function(key, args)
		result(key, args)
		refresh_status()
	end)
end

dispatch.actions["Turn_Off_Away_Mode"] = function()
	model:turn_off("away", function(key, args)
		result(key, args)
	end)
end

dispatch.actions["Turn_Off_Adaptive_Learning"] = function()
	model:turn_off("learning", function(key, args)
		result(key, args)
	end)
end

-- #214: every action and command waits for late init, like the proxy and
-- link messages (on() above): before it, UpdateProperty, SendToDevice and the
-- model are not ready [API 22_miscellaneous/_25.2-SafeUsageTable.md]. A
-- Breeze fan's MF_BREEZE_HELLO at a Director restart or an action sent by
-- another driver are buffered and run in order
-- right after late init (common/device.lua, at most 200).
for _, handlers in ipairs({ dispatch.actions, dispatch.commands }) do
	for name, handler in pairs(handlers) do
		handlers[name] = dev.after_late_init("ExecuteCommand " .. name, handler)
	end
end

-- Lifecycle ----------------------------------------------------------------------

dispatch.install(_G)

-- Section 2.7: the Online variable, added in OnDriverInit in this order and
-- never reordered or renamed; its value is the persisted one, so the first
-- difference after a restart reads as a change (D9).
function OnDriverInit()
	-- #214: a release build locks Composer's Lua command window, which an
	-- unencrypted driver otherwise leaves open [FUND 6_Understanding .c4z
	-- Drivers/_3-C4ALLOWEXECUTE.md; API 22_miscellaneous/_2-AllowExecute.md,
	-- callable in OnDriverInit]. A dev build (it carries common/devloop.lua)
	-- keeps the window the packager opened for it.
	if not devloop then
		pcall(C4.AllowExecute, C4, false)
	end
	online_now = (C4:PersistGetValue("mf_online")) == true
	C4:AddVariable("Online", online_now and "1" or "0", "BOOL", true)
	-- breeze-design BZ3: second, never reordered; seeded so a restart alone
	-- changes nothing (BC22).
	C4:AddVariable("Breeze", (C4:PersistGetValue("mf_breeze")) == true and "1" or "0", "BOOL", true)
end

-- The identity rows come from the restored model state until the first answer
-- arrives.
local function show_restored()
	local pin, info = model:identity(), model:info()
	if pin then
		show_identity(pin, info)
	end
end

function OnDriverLateInit()
	dev.load_settings()
	dev.load_colors()
	-- The Migration Report's verdict, persisted by v1.0-beta.1 and beta.2, goes
	-- with the report (#45). Found Fans starts empty (lists are not persisted,
	-- FUND 15/_2); the search refills it (auto-discovery-design 2).
	pcall(C4.PersistDeleteValue, C4, "mf_migration") -- API 26.5_persistence/_2
	found_list:clear()
	dispatch.replay_properties(Properties)
	dev.show_driver_version(1)
	os_info = C4:GetVersionInfo()
	-- The proxy's preset before the model's first answers can tell it.
	fan:late_init()
	model:start(trimmed(Properties["Fan Address"]), texts.parse_fan_id(Properties["Fan ID"]))
	started = true
	show_restored()
	draw_found(true)
	refresh_status()
	-- Buffered proxy messages (GET_CURRENT_STATE at the add), then the links'
	-- reads of their keypads, before the binding changes that came early.
	dev.late_init()
	links:late_init()
	-- The load window, then the mode's schedule (auto-discovery-design 2).
	search:start()
	-- The companions hear the state (breeze-design 3).
	breeze:late_init()
	-- The keypad LED rows, once the links have read their keypads (#178, KL-D6).
	update_rows()
	lrows:start()
	-- RD-D8 (#240): nothing is restored; the room's lights decide as they report.
	pcall(C4.PersistDeleteValue, C4, ROOM_DARK_KEY)
	room_started = true
	roomdark:start()
	write_keypad_links(keypad_raw)
	-- Dev builds: the dev loop starts last, so a reload pushed through it sees
	-- a fully initialised driver.
	if devloop then
		local host = trimmed(Properties["Dev Server"])
		if host ~= "" then
			devloop.start(host)
		end
	end
	dev.replay_bindings()
end

-- A Button Link's binding changes (a keypad button bound or unbound): the
-- links' bookkeeping, and the light's links get their LED state at once. The
-- proxies' bindings are not links. A call before late init waits for it
-- (common/device.lua).
-- #214 (S2-8): each part runs on its own, so a failure in one is logged and
-- the others still happen.
local function contained(what, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		log.error("OnBindingChanged: %s failed: %s", what, tostring(err))
	end
end
OnBindingChanged = dev.binding_changed(function(binding, _, bound, other_device, other_binding)
	if FAN_LINKS[binding] or LIGHT_LINKS[binding] then
		contained("the links", function()
			links:binding_changed(binding, bound, other_device, other_binding)
		end)
	end
	if LIGHT_LINKS[binding] and bound then
		contained("the light's LEDs", dev.update_leds, true)
	end
	if binding == BREEZE_BINDING then
		contained("the Breeze fan", function()
			breeze:binding_changed(bound)
		end)
	end
end)

-- Section 2.7: the one condition, "Fan is online". With a VALUE (the text
-- picked) it compares; without, it answers the state itself.
local function test_condition(name, params)
	local answer = breeze:test_condition(name, params)
	if answer ~= nil then
		return answer
	end
	if name ~= "BOOL_ONLINE" then
		return false
	end
	params = params or {}
	local wanted = params.VALUE
	if wanted == nil then
		return online_now
	end
	local equal = online_now == (wanted == "True")
	if params.LOGIC == "NOT_EQUAL" then
		return not equal
	end
	return equal
end

-- #214 (S2-8): a failure is logged and answers false, never raised into Director.
function TestCondition(name, params)
	local ok, answer = pcall(test_condition, name, params)
	if not ok then
		log.error("TestCondition %s failed: %s", tostring(name), tostring(answer))
		return false
	end
	return answer
end

-- The search's answers: the dynamic binding's datagrams (the Finder's window).
function ReceivedFromNetwork(binding, port, data, from)
	if binding == FIND_BINDING then
		local ok, err = pcall(discovery.received, discovery, binding, port, data, from)
		if not ok then
			log.error("ReceivedFromNetwork failed: %s", tostring(err))
		end
	end
end

-- RD-D4: Director reports a watched Light State here, right after its
-- listener is set and at every change [API 36_variable/_10]. Only variable
-- 1000 of the room's lights is watched, and only after late init; a failure is
-- logged, never raised into Director.
function OnWatchedVariableChanged(device_id, variable_id, value)
	if tonumber(variable_id) ~= LIGHT_STATE_VARIABLE then
		return
	end
	local ok, err = pcall(roomdark.light, roomdark, tonumber(device_id), value)
	if not ok then
		log.error("OnWatchedVariableChanged failed: %s", tostring(err))
	end
end

-- Composer deletes the device: nothing to tell the fan, which keeps its state
-- (section 8: delete and re-add loses links and programming, the manual says
-- never to do it).
function OnDriverRemovedFromProject()
	log.always("removed from the project")
end

-- The dev loop keeps running: its reload calls this before it loads the new
-- code, and its state outlives the reload; Director kills every timer of a
-- driver that is really destroyed [verified: API 22/_24].
function OnDriverDestroyed()
	started = false
	if stop_devcmds then
		stop_devcmds()
	end
	follower:stop()
	search:stop()
	discovery:stop()
	names_job:stop()
	breeze:stop()
	cancel_night_timer()
	roomdark:stop()
	cancel_keep_timer()
	ledhub:stop() -- both LED engines, before the links (breeze-leds-design BL-D17)
	lrows:stop()
	links:stop()
	light:stop()
	model:stop()
	transport:stop()
	dev.cancel_timers()
end
