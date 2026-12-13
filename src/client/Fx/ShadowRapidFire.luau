-- Shadow Rapid Fire look (Epic pilot, Element + Technique: Shadow + Rapid Fire = Beam + Bolt + Shadow; Source
-- "BothHands", pose "ShadowRapidFire"). "Quick stream of small bolts, in Shadow. Adds Blind." Server: Forms/Bolt
-- with Burst and the Epic option Burst.Finisher: after the stream, a short pause, then one big void bolt that hits
-- harder and knocks down (BoltFire carries big = true for it). Effects: Blind + Slow.
--
-- Its own look (W-038), not Rapid Fire recoloured: Rapid Fire is clean white-hot darts of light; these are knots of
-- darkness. Like Rapid Fire there is no gun: the bolts pour from the open palms, the hands taking turns.
-- Charge (Charge.luau OWN -> ShadowRapidFire.charge; pose: both hands cocked at the hips, palms forward, crouched):
--   darkness gathers in both palms: a small void knot on each hand sucking dark smoke and cold streaks in, a faint
--   violet edge, wisps curling off the fingers, a cold glint on both hands just before it lets go.
-- Stream (Fx/Bolt.luau Own; pose: fast alternating palm thrusts): each bolt leaves the palm thrust out at that
--   moment (it merges onto the server's line within a few studs). Per shot: that palm's knot swells, a cold 2-frame
--   star, a puff of dark smoke off the palm, cold streak sparks. Each bolt is a small black knot with a thin cold
--   rim, a lilac core streak and violet trail, shedding dark smoke behind it (reads on light and dark floors).
-- Finisher (the Epic part; pose: a short pull back, then both palms thrust together): both knots flow into one
--   between the hands; a cold star, a ring of darkness off the palms, the big void bolt: a large black knot in a
--   violet halo, shadow tendrils (Blender ShadowTendril) whipping round it, a thick smoke wake and cold specks.
-- Hits: small bolt: a cold star, a dark puff, a few cold streaks, a faint gouge; the body flashes violet (at most
--   every 0.3 s). Finisher: a 0.1 s world dim, the big Shadow burst (Void.burst), void splinters (VoidShard)
--   thrown out, a torn rift of void (VoidRift) left on the ground draining away, a dark stain. (The Blind on a
--   body is the shared status look, ElementFx -> ShadowVision.)

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)

local ShadowRapidFire = {}

local BLEND = 7 -- studs over which a drawn bolt merges from the palm onto the server's line
local COLD = Void.COLD

local function palmPoint(char: Model, side: string): Vector3?
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local fwd = if root then root.CFrame.LookVector else Vector3.zero
	local hand = char:FindFirstChild(side .. "Hand") :: BasePart?
	if hand and hand:IsA("BasePart") then
		return hand.Position + fwd * 0.45
	end
	local arm = char:FindFirstChild(side .. " Arm") :: BasePart?
	if arm and arm:IsA("BasePart") then
		return (arm.CFrame * CFrame.new(0, -1.1, 0)).Position + fwd * 0.4
	end
	return nil
end

-- per caster: the knot on each palm while the cast lasts, the shot count (which hand is next)
local states: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function palms(char: Model, lod: number)
	local st = states[char]
	if st and not st.gone then
		return st
	end
	st = { knots = {}, pulse = { Right = 0, Left = 0 }, build = 0, untilT = os.clock() + 1, gone = false, n = 0 }
	st.lastShot = -math.huge
	for _, side in ipairs({ "Right", "Left" }) do
		local p = palmPoint(char, side) or Vector3.zero
		st.knots[side] = Void.knot(p, 0.1, { lod = lod, rim = 0.75, violet = 0.8 })
	end
	states[char] = st
	Kit.every(function(dt, _t)
		if st.gone then
			return false
		end
		if not char.Parent or os.clock() > st.untilT then
			st.gone = true
			for _, k in pairs(st.knots) do
				k:stop(false)
			end
			if states[char] == st then
				states[char] = nil
			end
			return false
		end
		for side, k in pairs(st.knots) do
			local p = palmPoint(char, side)
			st.pulse[side] = math.max(st.pulse[side] - dt * 6, 0)
			if p then
				k:set(p, (0.12 + 0.3 * st.build + 0.35 * st.pulse[side]) * (1 + (math.random() - 0.5) * 0.1))
			end
		end
		return true
	end)
	return st
end

local shotHand: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

-- the hand this shot leaves (they take turns, right first); the finisher leaves from between both palms
local function pickHand(data, gap: number): (string?, Vector3?)
	local cached = shotHand[data]
	if cached then
		return cached.side, cached.at
	end
	local char = data and data.caster
	if typeof(char) ~= "Instance" or not char:IsA("Model") then
		return nil, nil
	end
	local rp, lp = palmPoint(char, "Right"), palmPoint(char, "Left")
	local side, at
	if data.big then
		side = "Both"
		at = if rp and lp then (rp + lp) / 2 else nil
	else
		local st = states[char]
		local n = 1
		if st then
			if os.clock() - st.lastShot > gap * 3 then
				st.n = 0
			end
			st.n += 1
			st.lastShot = os.clock()
			n = st.n
		end
		side = if n % 2 == 1 then "Right" else "Left"
		at = if side == "Right" then rp else lp
	end
	shotHand[data] = { side = side, at = at }
	return side, at
end

-- ===== charge =====

function ShadowRapidFire.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or not palmPoint(char, "Right") or not palmPoint(char, "Left") then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local st = palms(char, lod)
	local burst = spell.Burst
	local fin = burst.Finisher
	st.build = 0
	st.untilT = os.clock() + windUp + (burst.Count - 1) * burst.Gap + (if fin then fin.Pause or 0 else 0) + 0.35
	local light = Kit.floorLight(root.Position, el.Light, 8, 0.9, 0.3, { grow = windUp })
	Common.sound("CastCharge", root.Position)
	local done = false
	local glinted = false
	local nextWisp = 0
	Kit.every(function(dt, t)
		if done or st.gone then
			return false
		end
		if t > windUp + 2 then
			done = true
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		st.build = 1 - (1 - k) ^ 2
		nextWisp -= dt
		if nextWisp <= 0 and lod >= 0.5 then
			nextWisp = 0.09
			-- a cold arc of darkness crawling off a palm
			local side = if math.random() < 0.5 then "Right" else "Left"
			local p = st.knots[side].part.Position
			local d = Arcane.randomUnit()
			Common.arc(p + d * 0.15, p + d * (0.6 + 0.5 * k), COLD, 0.03, 0.06, nil, 3)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			for _, kn in pairs(st.knots) do
				Kit.starFlash(kn.part.Position, COLD, 2.2, 2, { pop = false })
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done and not cancelled then
				Kit.popLight(light)
				return
			end
			done = true
			if cancelled then
				st.untilT = 0
				Kit.popLight(light, true)
				for _, kn in pairs(st.knots) do
					kn:stop(true)
				end
			else
				st.build = 1
				Kit.popLight(light)
			end
		end,
		position = function(): Vector3
			return (st.knots.Right.part.Position + st.knots.Left.part.Position) / 2
		end,
	}
end

-- ===== each shot =====

function ShadowRapidFire.muzzle(origin: Vector3, dir: Vector3, el, data)
	local char = data and data.caster
	local lod = Kit.budget.lod(origin, Kit.isMine(char, nil))
	local _, spell = Common.element(data.spell)
	local st = if typeof(char) == "Instance" and char:IsA("Model") then palms(char, lod) else nil
	local side, at = pickHand(data, spell.Burst.Gap)
	local p = at or origin
	if st then
		st.build = 1
		st.untilT = math.max(st.untilT, os.clock() + spell.Burst.Gap + 0.3)
		if side == "Both" then
			st.untilT = os.clock() + 0.15 -- the finisher takes both knots with it
			st.pulse.Right, st.pulse.Left = 1, 1
		elseif side then
			st.pulse[side] = 1
		end
	end
	local big = data.big == true
	Kit.starFlash(p, COLD, if big then 5 else 2, 2, { pop = big })
	Kit.flipBurst(
		p,
		"SmokeRoll",
		if big then 3 else 1,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.DEEP),
			Speed = NumberRange.new(2, if big then 7 else 4),
			EmissionDirection = Enum.NormalId.Front,
			Size = Common.nseq({ { 0, if big then 1 else 0.4 }, { 1, if big then 3 else 1.3 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.55),
			SpreadAngle = Vector2.new(40, 40),
		})
	)
	if big then
		-- a ring of darkness off the palms (a lilac rim on a dark band), a slight shove of the world
		Arcane.ring(Mesh.up(p + dir * 0.4, dir), 0.3, 3.2, 0.18, el.Secondary, { thick = 1.4, alpha = 0.15 })
		Arcane.ring(
			Mesh.up(p + dir * 0.35, dir),
			0.35,
			3.4,
			0.2,
			Void.MID,
			{ thick = 1.8, alpha = 0.3, material = Enum.Material.SmoothPlastic }
		)
		Kit.sparks(p, 14, { el = el, color = COLD, dir = dir, spread = 25, speed = { 40, 70 }, lod = lod })
		Common.sound("BeamFire", p)
	else
		Kit.sparks(
			p,
			4,
			{ el = el, color = COLD, dir = dir, spread = 25, speed = { 30, 55 }, life = { 0.06, 0.14 }, lod = lod }
		)
		Common.sound("BoltCast", p)
	end
end

-- ===== the bolt: a knot of darkness =====

local drawn: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function trail(core: BasePart, width: number, life: number, color: ColorSequence, alpha: NumberSequence)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = core
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = core
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = life
	tr.FaceCamera = true
	tr.LightEmission = 1
	tr.Color = color
	tr.Transparency = alpha
	tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	tr.Parent = core
end

function ShadowRapidFire.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, spell = Common.element(data.spell)
	local _, at = pickHand(data, spell.Burst.Gap)
	local big = data.big == true
	local start = at or origin
	local size = if big then 1.3 else 0.38
	local knot = Void.knot(start, size, { lod = lod, suck = false, rim = 0.7, violet = 1 })
	local core = knot.part
	-- a lilac streak through the core (the bolt's line, so it reads against a dark floor too)
	local streak = Arcane.neon("Needle", el.Secondary, 0.35)
	if streak then
		streak.Parent = core
	end
	trail(core, if big then 0.5 else 0.18, 0.1, Common.seq(COLD, el.Secondary), Common.nseq({ { 0, 0.1 }, { 1, 1 } }))
	if lod >= 0.5 or big then
		trail(
			core,
			if big then 2.2 else 0.7,
			if big then 0.3 else 0.14,
			Common.seq(el.Secondary, el.Primary),
			Common.nseq({ { 0, 0.5 }, { 1, 1 } })
		)
	end
	local att = knot.att
	Common.emitter(
		att,
		Void.smoke({ -- dark smoke shed behind (world space, so it hangs in the bolt's wake)
			Color = Common.seq(Void.MID, Void.DEEP),
			Rate = if big then 60 else 14 * lod,
			Speed = NumberRange.new(0.2, 1),
			Size = Common.nseq({ { 0, size * 1.2 }, { 1, size * 3 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25, if big then 0.7 else 0.4),
		})
	)
	local tendrils = {}
	if big then
		Common.emitter(
			att,
			Void.specks({ Rate = 30, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.3, 0.5) })
		)
		for i = 1, (if lod >= 0.5 then 3 else 1) do
			local t = Mesh.clone("ShadowTendril", { Material = Enum.Material.SmoothPlastic, Color = Void.DEEP })
			if t then
				local tpl = t.Size
				t.Size = tpl * (3.2 / math.max(tpl.X, tpl.Y, tpl.Z))
				t.Parent = core
				table.insert(tendrils, { part = t, a = i / 3 * math.pi * 2 })
			end
		end
	end
	drawn[core] = {
		off = start - origin,
		start = start,
		last = start,
		big = big,
		knot = knot,
		streak = streak,
		tendrils = tendrils,
		size = size,
		t = 0,
	}
	return core
end

function ShadowRapidFire.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	local d = drawn[core]
	if not d then
		core.CFrame = CFrame.lookAt(pos, pos + dir)
		return
	end
	d.t += dt
	-- leave the palm and merge onto the server's line within BLEND studs
	local k = math.clamp(1 - ((pos - (entry.origin or pos)).Magnitude / BLEND), 0, 1)
	k = k * k * (3 - 2 * k)
	local at = pos + d.off * k
	local look = dir
	local moved = at - d.last
	if moved.Magnitude > 1e-3 then
		look = moved.Unit
	end
	d.last = at
	local s = d.size * (1 + math.sin(d.t * 30) * 0.06)
	d.knot:set(at, s)
	if d.streak then
		local len = math.min(if d.big then 3 else 1.4, (d.start - at).Magnitude)
		d.streak.Size = Vector3.new(s * 0.3, math.max(len, 0.1), s * 0.3)
		d.streak.CFrame = Mesh.along(at - look * (len / 2), look)
	end
	for i, t in ipairs(d.tendrils) do
		-- whipping round the knot, trailing back from it
		local a = t.a + d.t * (7 + i)
		local side = CFrame.lookAt(at, at + look) * CFrame.Angles(0, 0, a)
		t.part.CFrame = side * CFrame.new(0, s * 0.6, s * 1.4) * CFrame.Angles(math.sin(d.t * 12 + i) * 0.4, 0, 0)
	end
end

function ShadowRapidFire.stop(entry, _data)
	local core = entry.core
	local d = drawn[core]
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") then
			c.Enabled = false
		end
	end
	if d then
		d.knot.done = true
		d.knot.part.Transparency = 1
	end
	core.Transparency = 1
	Common.cleanup(core, 0.6)
end

-- ===== hits =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local function overlay(victim: Instance?)
	if typeof(victim) ~= "Instance" or not victim:IsA("Model") then
		return
	end
	local now = os.clock()
	if now - (lastOverlay[victim] or -math.huge) >= 0.3 then
		lastOverlay[victim] = now
		Void.overlay(victim)
	end
end

function ShadowRapidFire.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		overlay(data.victim)
	end
end

function ShadowRapidFire.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local d = entry and drawn[entry.core]
	local big = d ~= nil and d.big
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, COLD, if big then 2 else 1, 2, { pop = false, streak = false })
		return
	end
	if data.victim then
		if entry then
			entry.overlaid = true
		end
		if big then
			Void.overlay(data.victim)
		else
			overlay(data.victim)
		end
	end
	if big then
		Kit.stage({ from = point, hold = 0.1, worldOnly = true })
		Void.burst(point + normal * 0.4, {
			el = el,
			size = 2,
			normal = normal,
			budget = budget,
			sound = "OrbImpact",
		})
		Void.shards(point, normal, if budget.lod >= 0.5 then 7 else 3, { speed = { 18, 34 }, up = 10 })
		local g = Kit.findGround(point + normal, Vector3.yAxis, 8)
		if g then
			Void.rift(g.position, g.normal, 6, { life = 1.6, grow = { 0.4, 1 } })
			Void.stain(g.position, g.normal, 7, 2.5)
		end
		Common.shake(0.45, 0.25, point, 60)
		return
	end
	local center = point + normal * 0.3
	Kit.starFlash(center, COLD, if data.victim then 3 else 2.2, 2)
	Kit.flipBurst(
		center,
		"SmokeRoll",
		1,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.DEEP),
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.35, 0.5),
		}),
		{ budget = budget }
	)
	Kit.sparks(center, if data.victim then 8 else 5, {
		el = el,
		color = COLD,
		dir = normal,
		spread = 60,
		speed = { 18, 40 },
		life = { 0.08, 0.2 },
		budget = budget,
	})
	if not data.victim and normal.Y > 0.6 and budget.lod >= 0.5 then
		Kit.groundMark("gouge", point, normal, 1.3, { color = el.Primary, budget = budget, coolTime = 0.7 })
	end
	if data.victim then
		Common.sound("BoltImpact", point)
	end
end

return ShadowRapidFire
