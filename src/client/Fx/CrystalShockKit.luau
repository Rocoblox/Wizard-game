-- Crystal Shock family kit (Epic wave 2: Crystal Shock = Frost + Lightning carried into every Form). The pieces the
-- eight Crystal Shock Epics share, built from the Rare Crystal Shock (Fx/CrystalShock.luau): clear quartz ice (the
-- Blender ShockCrystal mesh with its own texture, lit from inside through the emissive, never a Neon block), blue-
-- white current running up INSIDE it (the emissive flickers pale gold-white while an arc runs up through it), gold
-- glints, frost and a dark Lichtenberg burn at their feet. Colours: Elements.CrystalShock (ice cyan body, pale
-- electric gold current, cold storm-blue dark).
--
--   CSK.crystal(foot, dir, length, wide?, name?)   one charged crystal (hidden until Frost.grow / CSK.rise)
--   CSK.rise(c, budget, el)       it punches up: grows, a star at its tip, a puff of frost, current up through it
--   CSK.current(c, el, strong?)   one jolt of current running up inside a crystal (arc + emissive flicker)
--   CSK.palmCharge(data, windUp, opts)   a quartz cluster growing on the open right palm, current up the forearm
--   CSK.bothCharge(data, windUp, opts)   a geode of crystals growing between both palms, arcs hand to hand
--   CSK.groundCharge(data, windUp, opts) frost veins and crackling at points on the ground (Ground-source spells)
--   CSK.burst(point, normal, el, size, budget)   an impact: white star, gold star, electric ring, frost, chips
--   CSK.seed(from, to, time, el)  a crystal seed streaking to a spot (white-hot head, cyan trail)
--   CSK.field(data)  SpellStep "crystals" (server Forms/ShockCrystals.luau): the standing shock crystals of a cast,
--                    laid out by data.kind (cluster, ring, line, scatter, row, drop, body, trail); they hum, discharge
--                    and pop one by one at the end.
--   CSK.touch(data)  SpellStep "touch": a crystal lashes a bolt into whoever touched it
--   CSK.overlay(victim, el) / CSK.hit(point, el, data)   a struck body: electric-blue overlay (once a second),
--                    current crawling over it, a few ice chips

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local CSK = {}

local WHITE = Color3.new(1, 1, 1)
local ARC = Shock.ARC -- the blue-white of the current
local OVERLAY = Color3.fromRGB(70, 160, 255) -- saturated electric blue (a pale fill reads as a white ghost)
local HOLD_TINT = Color3.fromRGB(90, 195, 240) -- the crystal's resting inner glow (Frost's emissive tint)
local CURRENT_TINT = Color3.fromRGB(255, 246, 205) -- the inside lit pale gold-white by a jolt of current

CSK.WHITE = WHITE
CSK.ARC = ARC
CSK.OVERLAY = OVERLAY
CSK.randomUnit = Shock.randomUnit

-- ===== bodies =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

-- the overlay at most once a second per body (lingering effects must not keep bodies lit)
function CSK.overlay(victim: Model?, el)
	if not victim then
		return
	end
	local t = os.clock()
	if t - (lastOverlay[victim] or -9) < 1 then
		return
	end
	lastOverlay[victim] = t
	Shock.hit(victim, el, { color = OVERLAY, time = 0.4, arcs = 4 })
end

function CSK.hit(point: Vector3, el, data)
	local victim = data and data.victim
	CSK.overlay(victim, el)
	Shock.spark(point, 2, 2, ARC)
	local budget = Kit.budget.new(point, Kit.isMine(data and data.caster, victim))
	local _, att = Common.anchor(CFrame.new(point), 1.2)
	Frost.chips(att, budget:take("particles", 8), { Speed = NumberRange.new(6, 12) })
end

-- ===== the crystal =====

-- A charged crystal standing on `foot`, pointing along `dir`. Hidden until it rises.
function CSK.crystal(foot: Vector3, dir: Vector3, length: number, wide: number?, name: string?)
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.yAxis
	return Frost.crystal(name or "ShockCrystal", Mesh.along(foot - d * 0.3, d, math.random() * 6.28), length, wide or 1)
end

-- One jolt of current running up inside the crystal: a thin white arc foot -> tip inside a blue-white one, and the
-- ice lit pale gold-white from inside for a moment.
function CSK.current(c, el, strong: boolean?)
	if not (c and c.part.Parent) then
		return
	end
	local tip = c.tip()
	local foot = c.part.Position - (tip - c.part.Position) * 0.6
	Common.arc(foot, tip, WHITE, if strong then 0.07 else 0.045, 0.08, nil, 4)
	Common.arc(foot, tip, ARC, if strong then 0.17 else 0.12, 0.07, nil, 4)
	c.glow(if strong then 4.5 else 3, CURRENT_TINT)
	task.delay(0.07, function()
		if c.part.Parent then
			c.glow(Frost.EMIT_HOLD, HOLD_TINT)
		end
	end)
	if strong and el then
		Kit.starFlash(tip, el.Secondary, 1.1, 1, { pop = false, streak = false })
	end
end

-- It punches up: grows (white -> cyan), a small white star at its tip, a puff of frost at its foot, current
-- through it on frame 3.
function CSK.rise(c, budget, el, foot: Vector3?)
	if not c then
		return
	end
	Frost.grow(c, { lavender = false })
	local tip = c.tip()
	Kit.starFlash(tip, WHITE, 1.8, 2, { pop = false, streak = false })
	Frost.puff(foot or c.part.Position, 1, 0.9, budget)
	Kit.afterFrames(3, function()
		CSK.current(c, el, true)
	end)
end

-- ===== charges =====

-- A quartz cluster growing on the open right palm out of frost motes; blue-white current crawls up the forearm and
-- snaps between its points. opts: length (main crystal, default 0.95), side (extra small crystals, default 0),
-- alongAim (the cluster points where the caster faces: a held spear-point).
function CSK.palmCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local len = o.length or 0.95
	local pieces = { { name = "ShockCrystal", rel = CFrame.new(0, -0.15, 0), length = len, wide = o.wide or 1 } }
	for i = 1, o.side or 0 do
		local a = i / (o.side or 1) * math.pi * 2
		table.insert(pieces, {
			name = "ShockCrystal",
			rel = CFrame.new(0, -0.2, 0) * CFrame.Angles(math.cos(a) * 0.6, 0, math.sin(a) * 0.6),
			length = len * 0.55,
			wide = 0.8,
		})
	end
	local handle = Frost.palmCharge(data, windUp, {
		pieces = pieces,
		alongAim = o.alongAim,
		formAt = o.formAt or 0.3,
		grow = function(k: number)
			return 0.55 + 0.45 * k
		end,
		motes = 22,
	})
	if not handle then
		return nil
	end
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent or Common.cancelledSince(char, t0) then
			return false
		end
		if t >= nextArc then
			nextArc = t + 0.08 + math.random() * 0.1
			local c = handle.crystals[1]
			if c and c.part.Parent and t > windUp * 0.3 then
				local base = c.part.Position
				local tip = c.tip()
				local a = base + Shock.randomUnit() * 0.45
				Common.arc(a, tip + Shock.randomUnit() * 0.3, WHITE, 0.04, 0.06, nil, 3)
				Common.arc(a, tip, ARC, 0.1, 0.05, nil, 3)
				if math.random() < 0.35 then
					CSK.current(c, nil, false)
				end
			end
			if math.random() < 0.45 then
				Shock.armArc(char)
			end
		end
		return t < windUp + 0.05
	end)
	return {
		crystals = handle.crystals,
		stop = function(cancelled: boolean)
			done = true
			handle.stop(cancelled)
		end,
	}
end

-- The point between both palms (or the right palm alone).
function CSK.between(char: Model, spellId: string): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2
	end
	return Common.castPoint(char, spellId)
end

-- A geode of charged crystals growing between both palms: frost motes pulled in, the crystals pop in at formAt and
-- swell, arcs snap from each hand into them and between their points. opts: size (studs across at full charge,
-- default 1.8), count (crystals, default 5), point (function -> Vector3, default between the palms).
-- Returns { stop(cancelled), crystals, center() }.
function CSK.bothCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local function center(): Vector3?
		if o.point then
			return o.point()
		end
		return CSK.between(char, data.spell)
	end
	local p0 = center()
	if not p0 then
		return nil
	end
	local budget = Kit.budget.new(p0, Kit.isMine(char))
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 2)
	local motes = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Light),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.25 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-12, -8),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.22, 0.28),
		Rate = math.max(budget:take("particles", 28) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local light = if budget:take("lights", 1) > 0 then Common.light(holder, el.Light, 2, 0.3) else nil
	local size = o.size or 1.8
	local count = o.count or 5
	local dirs: { Vector3 } = {}
	for i = 1, count do
		dirs[i] = Shock.randomUnit()
	end
	local crystals = {}
	local formAt = 0.3 * windUp
	local formed = false
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = center()
		if not p then
			return true
		end
		holder.CFrame = CFrame.new(p)
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		if light then
			light.Range = 2 + 8 * k
			light.Brightness = 0.3 + 1.2 * k
		end
		if not formed and t >= formAt then
			formed = true
			Kit.starFlash(p, el.Primary, 1.8, 2, { pop = false })
			Frost.puff(p, 2, 0.7, budget)
			for i, d in ipairs(dirs) do
				local c = CSK.crystal(p, d, size * 0.55, 0.9)
				if c then
					Frost.grow(c, { settle = 0.5, lavender = false })
					crystals[i] = c
				end
			end
		end
		if formed then
			local share = 0.5 + 0.5 * math.clamp((t - formAt) / math.max(windUp - formAt, 0.05), 0, 1)
			local spin = CFrame.Angles(0, t * 1.6, t * 0.7)
			for i, c in pairs(crystals) do
				if c.part.Parent then
					local d = spin:VectorToWorldSpace(dirs[i])
					c.setBase(Mesh.along(p - d * 0.2, d, i))
					if os.clock() - t0 - formAt > 0.33 then
						c.place(share)
					end
				end
			end
		end
		if t >= nextArc then
			nextArc = t + 0.07 + math.random() * 0.07
			for _, side in ipairs({ "RightHand", "LeftHand" }) do
				local h = char:FindFirstChild(side) :: BasePart?
				if h and h:IsA("BasePart") and math.random() < 0.6 then
					Common.arc(h.Position, p + Shock.randomUnit() * 0.4, WHITE, 0.04, 0.06, nil, 3)
					Common.arc(h.Position, p, ARC, 0.1, 0.05, nil, 3)
				end
			end
			local c = crystals[math.random(1, count)]
			if c and math.random() < 0.4 then
				CSK.current(c, nil, false)
			end
			if math.random() < 0.3 then
				Shock.armArc(char, if math.random() < 0.5 then "Right" else "Left")
			end
		end
		return t < windUp + 0.05
	end)
	Common.sound("ZapCharge", holder)
	local handle = { crystals = crystals, center = center }
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		motes.Enabled = false
		if light then
			light:Destroy()
		end
		local parts = {}
		for _, c in pairs(crystals) do
			table.insert(parts, c.part)
		end
		if cancelled then
			Kit.removeInOrder(parts, 0.03, "ice", { el = el, budget = budget })
			Frost.puff(holder.Position, 3, 0.8, budget)
			Common.sound("CastFizzle", holder)
		else
			for _, part in ipairs(parts) do
				part:Destroy()
			end
		end
	end
	return handle
end

-- Frost veins spreading at points on the ground while a Ground-source spell charges, little arcs crackling over them
-- faster and faster, a cold floor light growing. opts: points (function -> { Vector3 }), light (Vector3),
-- lightRange (default 10), vein (frost mark size, default 3).
function CSK.groundCharge(data, windUp: number, opts: any)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local pts: { Vector3 } = opts.points()
	if #pts == 0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(pts[1], mine)
	for i, p in ipairs(pts) do
		task.delay(windUp * 0.4 * (i - 1) / #pts, function()
			Kit.groundMark("frost", p, Vector3.yAxis, opts.vein or 3, { el = el, life = windUp + 1.2 })
		end)
	end
	local light = Kit.floorLight(opts.light or pts[1], el.Light, opts.lightRange or 10, 1.2, windUp + 0.2, {
		budget = budget,
		grow = windUp,
	})
	local done = false
	local t0 = os.clock()
	local nextArc = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent or Common.cancelledSince(char, t0) then
			return false
		end
		if t >= nextArc then
			local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
			nextArc = t + 0.16 - 0.1 * k
			local p = pts[math.random(1, #pts)]
			local a = p
				+ Frost.outDir(Vector3.yAxis, math.random() * 6.28) * (0.3 + math.random())
				+ Vector3.yAxis * 0.1
			local b = p
				+ Frost.outDir(Vector3.yAxis, math.random() * 6.28) * (0.3 + math.random())
				+ Vector3.yAxis * 0.1
			Common.arc(a, b, ARC, 0.08, 0.05, nil, 3)
			if k > 0.5 and math.random() < 0.4 then
				Common.arc(
					p,
					p + Vector3.new(0, 0.8 + k * 1.2, 0) + Shock.randomUnit() * 0.4,
					WHITE,
					0.05,
					0.05,
					nil,
					3
				)
			end
			if math.random() < 0.3 then
				Shock.armArc(char, if math.random() < 0.5 then "Right" else "Left")
			end
		end
		return t < windUp + 0.05
	end)
	Common.sound("ZapCharge", pts[1])
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			if light and cancelled then
				Kit.popLight(light, true)
			end
		end,
	}
end

-- ===== flight and impact pieces =====

-- A crystal seed flying from a to b: a white-hot head with a cyan trail and a gold glint.
function CSK.seed(from: Vector3, to: Vector3, time: number, el)
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(from) })
	Common.cleanup(holder, time + 0.6)
	local tr = Frost.trail(holder, 0.32, 0.14, 0)
	local headAtt = Instance.new("Attachment")
	headAtt.Parent = holder
	local head = Common.emitter(headAtt, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.9 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.06, 0.08),
		Rate = 60,
		Speed = NumberRange.new(0),
		LockedToPart = true,
	})
	local mid = from:Lerp(to, 0.5) + Vector3.new(0, (to - from).Magnitude * 0.18 + 1, 0)
	Kit.every(function(_dt, t)
		if not holder.Parent then
			return false
		end
		local k = math.min(t / time, 1)
		local a = from:Lerp(mid, k)
		local b = mid:Lerp(to, k)
		holder.CFrame = CFrame.new(a:Lerp(b, k))
		if k >= 1 then
			tr.Enabled = false
			head.Enabled = false
			return false
		end
		return true
	end)
end

-- An impact of charged ice: f0 a white star + a gold star, an electric ring racing out, a floor light; f2 frost
-- puff, gold streak sparks, ice chips, an electric splash. size ~1 (a bolt) .. 1.4 (an orb). Never a cloud.
function CSK.burst(point: Vector3, normal: Vector3, el, size: number, budget)
	local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local g = Kit.findGround(point, Vector3.yAxis, 6)
	local center = point + n * 0.6
	Kit.starFlash(center, WHITE, 4 * size, 2, { pop = false })
	Kit.starFlash(center, el.Secondary, 7 * size, 3)
	if g then
		Frost.groundFlash(g.position, g.normal, 5 * size)
		Shock.ring(g.position + g.normal * 0.1, g.normal, 1, 6 * size, 0.24, { color = el.Secondary })
		Kit.floorLight(g.position, el.Light, 12 * size, 1.8, 0.5, { budget = budget })
	else
		Shock.ring(center, n, 0.6, 4 * size, 0.2, { color = el.Secondary })
	end
	Shock.spark(center, 3 * size, 2, ARC)
	Kit.afterFrames(2, function()
		Frost.puff(center, 2, 1.2 * size, budget)
		Kit.sparks(center, 14, { el = el, core = WHITE, color = el.Secondary, gravity = 30, budget = budget })
		local _, att = Common.anchor(CFrame.lookAt(center, center + n), 1.5)
		Frost.chips(att, budget:take("particles", math.floor(16 * size)), {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(8, 18),
		})
		Shock.splash(center, 4 * size, budget, 2)
	end)
	Common.sound("ShardImpact", point)
	Common.sound("ZapStrike", point)
end

-- ===== the standing shock crystals (SpellStep "crystals" / "touch") =====

type Field = {
	crystals: { any },
	alive: boolean,
	el: any,
	follow: Model?,
	normal: Vector3,
}
local fields: { [Instance]: { [number]: Field } } = setmetatable({}, { __mode = "k" }) :: any

local function shape(kind: string, i: number, n: number, spot: Vector3, center: Vector3, from: Vector3?)
	local away = Vector3.new(spot.X - center.X, 0, spot.Z - center.Z)
	local out = if away.Magnitude > 0.3 then away.Unit else Frost.outDir(Vector3.yAxis, math.random() * 6.28)
	local up = Vector3.yAxis
	local jit = Shock.randomUnit() * 0.08
	if kind == "cluster" then
		local main = i == 1
		return (up + (if main then jit else out * 0.45 + jit)).Unit, if main then 3.8 else 2.6 + math.random() * 0.8
	elseif kind == "ring" then
		return (up + out * 0.28 + jit).Unit, 3.4 + math.random() * 1
	elseif kind == "scatter" then
		-- thrown shards stuck in the ground, leaning away from the blast
		local fromDir = if from then Vector3.new(spot.X - from.X, 0, spot.Z - from.Z) else away
		local o = if fromDir.Magnitude > 0.3 then fromDir.Unit else out
		return (up + o * (0.5 + math.random() * 0.25) + jit).Unit, 2.6 + math.random() * 0.9
	elseif kind == "row" then
		return (up + jit * 2).Unit, 3.6 + math.random() * 1.1
	elseif kind == "drop" then
		return (up + Shock.randomUnit() * 0.25).Unit, 2.9 + math.random() * 0.6
	end
	-- line / trail: leaning a little to alternate sides and forward along the row
	local along = if n > 1 and from then Vector3.new(center.X - from.X, 0, center.Z - from.Z) else Vector3.zero
	local side = if along.Magnitude > 0.1 then along.Unit:Cross(up) else Vector3.xAxis
	local lean = side * (if i % 2 == 0 then 0.3 else -0.3)
	if kind == "trail" and along.Magnitude > 0.1 then
		lean += along.Unit * 0.25
	end
	return (up + lean + jit).Unit, 2.6 + math.random() * 1 + (if kind == "line" then 0.4 else 0)
end

-- when each crystal of a kind rises (seconds after the message)
local function riseDelay(kind: string, i: number, n: number, spot: Vector3, center: Vector3): number
	if kind == "line" or kind == "trail" then
		return 0.035 * (i - 1)
	elseif kind == "row" then
		return 0.02 * math.abs(i - (n + 1) / 2)
	elseif kind == "ring" then
		return 0.012 * (i - 1)
	elseif kind == "scatter" then
		return 0.12 + (spot - center).Magnitude * 0.004
	end
	return 0.025 * (i - 1)
end

-- the current inside a field: arcs crystal to crystal, up a crystal, down into the ground, gold glints
local function hum(f: Field)
	local nextArc = 0
	local nextGlint = 0
	local gap = if #f.crystals > 6 then 0.12 else 0.17
	Kit.every(function(_dt, t)
		if not f.alive then
			return false
		end
		local list = f.crystals
		if t >= nextArc and #list > 0 then
			nextArc = t + gap + math.random() * 0.1
			local a = list[math.random(1, #list)]
			if a and a.part.Parent then
				local r = math.random()
				if r < 0.4 and #list > 1 then -- a leap to a neighbour
					local b = list[math.random(1, #list)]
					if b ~= a and b.part.Parent then
						local pa = a.part.Position:Lerp(a.tip(), 0.5 + math.random() * 0.4)
						local pb = b.part.Position:Lerp(b.tip(), 0.5 + math.random() * 0.4)
						if (pa - pb).Magnitude < 10 then
							Shock.bolt(pa, pb, 0.3, 0.1, false, ARC)
						end
					end
				elseif r < 0.8 then -- current running up inside it
					CSK.current(a, f.el, false)
				else -- down into the ground (or out into the air round a body)
					local tip = a.tip()
					local g = a.part.Position + Frost.outDir(f.normal, math.random() * 6.28) * 2 - f.normal * 1.5
					Common.arc(tip, g, ARC, 0.1, 0.08, nil, 4)
				end
			end
		end
		if t >= nextGlint and #list > 0 then
			nextGlint = t + 0.4
			local c = list[math.random(1, #list)]
			if c and c.part.Parent then
				Kit.starFlash(c.tip(), f.el.Secondary, 1.1, 2, { pop = false, streak = false })
			end
		end
		return true
	end)
end

-- the end: one last discharge into the ground, then heat up and pop in the order they rose
local function finish(f: Field, point: Vector3, mine: boolean)
	if not f.alive then
		return
	end
	for _, c in ipairs(f.crystals) do
		if c.part.Parent then
			local tip = c.tip()
			Shock.bolt(tip, c.part.Position - f.normal * 1.2, 0.26, 0.12, false, ARC)
		end
	end
	Common.sound("ZapStrike", point)
	task.delay(0.25, function()
		f.alive = false
		Frost.popInOrder(f.crystals, 0.035, f.el, Kit.budget.new(point, mine))
		task.delay(3, function()
			for _, c in ipairs(f.crystals) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
	end)
end

-- Crystals grown out of a body (Hook): they ride the torso, current snaps out of them to the reach round it.
local BODY_SPOTS = {
	CFrame.new(0.65, 0.55, 0.2) * CFrame.Angles(0, 0, math.rad(-35)),
	CFrame.new(-0.7, 0.45, 0.25) * CFrame.Angles(math.rad(10), 0, math.rad(40)),
	CFrame.new(0.1, 0.3, 0.55) * CFrame.Angles(math.rad(70), 0, math.rad(-10)),
	CFrame.new(-0.3, -0.5, 0.5) * CFrame.Angles(math.rad(80), 0, math.rad(25)),
}

local function bodyField(data, f: Field, el, mine: boolean)
	local body: Model = data.follow
	local torso = Shock.torsoOf(body)
	if not torso then
		f.alive = false
		return
	end
	local budget = Kit.budget.new(torso.Position, mine)
	local reach: number = data.reach or 4
	for i, rel in ipairs(BODY_SPOTS) do
		Kit.afterFrames(i, function()
			if not f.alive or not torso.Parent then
				return
			end
			local cf = torso.CFrame * rel
			local c = Frost.crystal("ShockCrystal", cf, 2.6 + math.random() * 0.8, 1.15) -- (review: bigger)
			if c then
				Frost.grow(c, { lavender = false })
				table.insert(f.crystals, c)
				Kit.starFlash(c.tip(), WHITE, 1.4, 2, { pop = false, streak = false })
			end
		end)
	end
	Frost.puff(torso.Position, 2, 1, budget)
	CSK.overlay(body, el)
	local nextArc = 0
	Kit.every(function(_dt, t)
		if not f.alive or not torso.Parent then
			return false
		end
		for i, c in ipairs(f.crystals) do
			if c.part.Parent then
				c.setBase(torso.CFrame * BODY_SPOTS[i])
			end
		end
		if t >= nextArc and #f.crystals > 0 then
			nextArc = t + 0.11 + math.random() * 0.08
			local c = f.crystals[math.random(1, #f.crystals)]
			if c and c.part.Parent then
				-- current snapping out of a crystal into the air round the body (shows the reach that shocks)
				local tip = c.tip()
				local out = (tip - torso.Position)
				out = if out.Magnitude > 0.1 then out.Unit else Shock.randomUnit()
				local to = torso.Position + (out + Shock.randomUnit() * 0.6).Unit * reach * (0.6 + math.random() * 0.4)
				Common.arc(tip, to, WHITE, 0.04, 0.06, nil, 4)
				Common.arc(tip, to, ARC, 0.11, 0.06, nil, 4)
				if math.random() < 0.5 then
					CSK.current(c, nil, false)
				end
			end
		end
		return true
	end)
end

-- data: caster, spell, id, kind, spots, follow, from, duration, reach
function CSK.field(data)
	local el = Common.element(data.spell)
	local caster: Instance? = data.caster
	local spots: { Vector3 } = data.spots or {}
	local kind: string = data.kind or "cluster"
	local duration: number = data.duration or 4
	local mine = Kit.isMine(caster)
	local f: Field = { crystals = {}, alive = true, el = el, follow = data.follow, normal = Vector3.yAxis }
	if caster then
		local list = fields[caster]
		if not list then
			list = {}
			fields[caster] = list
		end
		list[data.id] = f
		task.delay(duration + 1, function()
			if list[data.id] == f then
				list[data.id] = nil
			end
		end)
	end

	if kind == "body" then
		if not data.follow then
			return
		end
		bodyField(data, f, el, mine)
		local torso = Shock.torsoOf(data.follow)
		task.delay(math.max(duration - 0.25, 0.1), function()
			finish(f, if torso then torso.Position else Vector3.zero, mine)
		end)
		return
	end
	if #spots == 0 then
		return
	end

	local center = Vector3.zero
	for _, s in ipairs(spots) do
		center += s
	end
	center /= #spots
	local budget = Kit.budget.new(center, mine)
	local from: Vector3? = data.from
	local n = #spots
	local seeded = kind == "scatter" and from ~= nil
	for i, s in ipairs(spots) do
		local delay = riseDelay(kind, i, n, s, center)
		if seeded and from then
			CSK.seed(from + Vector3.new(0, 1.5, 0), s, delay, el)
		end
		task.delay(delay, function()
			if not f.alive then
				return
			end
			local g = Kit.findGround(s + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
			local normal = if g then g.normal else Vector3.yAxis
			local dir, len = shape(kind, i, n, s, center, from)
			local c = CSK.crystal(s, (dir + normal - Vector3.yAxis).Unit, len, 1)
			if c then
				CSK.rise(c, budget, el, s + normal * 0.4)
				table.insert(f.crystals, c)
			end
			Kit.groundMark("frost", s, normal, 3.4, { el = el, life = duration + 1.5, budget = budget })
			if i <= 6 then
				Shock.burn(s, normal, 3, el, { life = duration + 1.5 })
			end
			if i == 1 or kind == "drop" or (kind ~= "ring" and i % 3 == 0) then
				Kit.sparks(
					s + normal * 1.5,
					6,
					{ el = el, core = WHITE, color = el.Secondary, gravity = 30, budget = budget }
				)
			end
		end)
	end
	if kind ~= "drop" then
		Common.sound("ShardImpact", center)
		Common.sound("ZapStrike", center)
	end
	task.delay(0.15, function()
		hum(f)
	end)
	task.delay(math.max(duration - 0.25, 0.1), function()
		finish(f, center, mine)
	end)
end

-- data: caster, spell, id, crystal (foot / body point), victim, outcome
function CSK.touch(data)
	local el = Common.element(data.spell)
	local victim: Model? = data.victim
	local vRoot = victim and Targets.root(victim)
	if not vRoot then
		return
	end
	local foot: Vector3 = data.crystal or vRoot.Position
	local from = foot + Vector3.new(0, 2.5, 0)
	local list = data.caster and fields[data.caster]
	local f = list and list[data.id]
	if f then
		local best, bd = nil, math.huge
		for _, c in ipairs(f.crystals) do
			local d = if f.follow then (c.tip() - vRoot.Position).Magnitude else (c.part.Position - foot).Magnitude
			if c.part.Parent and d < bd then
				best, bd = c, d
			end
		end
		if best then
			from = if f.follow then best.tip() else best.part.Position:Lerp(best.tip(), 0.75)
			CSK.current(best, el, true)
		end
	end
	local to = vRoot.Position
	if data.outcome == "hit" then
		Shock.bolt(from, to, 0.45, 0.15, false, ARC)
		Shock.spark(to, 2.4, 2, ARC)
		Kit.sparks(to, 10, { el = el, core = WHITE, color = el.Secondary, budget = Kit.budget.new(to, false) })
		CSK.overlay(victim, el)
		Common.sound("ZapStrike", to)
	else -- shielded or deflected: a short fizzle at the crystal only
		Common.arc(from, from + Shock.randomUnit() * 1.5, ARC, 0.08, 0.08, nil, 3)
	end
end

return CSK
