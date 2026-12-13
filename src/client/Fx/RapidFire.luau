-- Rapid Fire look (Rare Technique, Bolt + Beam, cast in Arcane, Source "BothHands", pose "RapidFire"; Phase E
-- wave 2). "A quick stream of small bolts" (Wizard Combo Spells §5 row 2). Server: Forms/Bolt with Burst
-- (Burst.Count small bolts, Burst.Gap s apart, each from the Source point where it is then, a little scatter).
--
-- Owner review 2026-12-10: "rapid fire needs work, don't use a gun or anything like that. make it come out of the
-- character's hands." So there is no barrel any more: the bolts pour straight out of the open palms, the hands
-- taking turns (right, left, right...) like fast alternating palm strikes.
--
-- Charge (Charge.luau OWN -> RapidFire.charge; pose: both hands cocked back at the ribs, palms forward, a slight
--   crouch): arcane energy builds in BOTH palms: a white-hot point in a cyan-blue glow on each hand, streaks pulled
--   in, small arcs snapping between the two palms, a glint on both hands just before it lets go.
-- Firing (Fx/Bolt.luau Own, every bolt; pose: the arms pump, each shot a straight palm thrust with the other hand
--   pulled back to the ribs, the chest twisting with it): each bolt leaves the hand that is thrust out at that moment
--   (drawn from that palm and merging onto the server's line within a few studs). Per shot: that palm flares (its
--   glow swells, a 2-frame star, a tiny ring of force snapping off the palm, a spray of streak sparks, a puff of
--   navy smoke). The palms keep glowing while the stream lasts and dim a moment after the last shot.
--   Each bolt is a short white-hot dart: a white needle in a cyan rim, a thin white trail and a wider blue one.
-- Each hit: a small star, a little spray of sparks, a thin ring with a navy twin, a tiny gouge on the floor; the
--   body hit flashes blue (at most every 0.3 s, so the stream doesn't keep it lit).

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local RapidFire = {}

local WHITE = Arcane.WHITE
local BLEND = 7 -- studs over which a drawn bolt merges from the palm onto the server's line
local SIDES = { "Right", "Left" }

-- ===== the palms =====

-- Just in front of the open palm (R15 hand, or the R6 arm's end), pushed out along where the body faces.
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

-- Per caster: the glow on both palms (charge and stream), how many shots have left, which hand is next.
local states: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function handGlow(el, lod: number, withPull: boolean)
	local part = Common.part({ Size = Vector3.one * 0.2, Transparency = 1 })
	local att = Instance.new("Attachment")
	att.Parent = part
	local h = { part = part, pulse = 0 }
	h.glow = Common.emitter(att, { -- the cyan-blue glow round the palm
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 26,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(0.6),
		Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
		ZOffset = 0.4,
	})
	h.core = Common.emitter(att, { -- the white-hot point in the palm
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 30,
		Color = ColorSequence.new(el.Core),
		Brightness = 2,
		Size = NumberSequence.new(0.2),
		Transparency = Common.nseq({ { 0, 0.05 }, { 1, 0.6 } }),
		Lifetime = NumberRange.new(0.05, 0.08),
		ZOffset = 0.5,
	})
	if withPull then
		h.pull = Common.emitter(att, { -- streaks pulled into the palm
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.8 }, { 1, 2 } }),
			Rate = 0,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 1,
			Brightness = 2,
			Size = Common.nseq({ { 0, 0.08 }, { 1, 0.03 } }),
			Speed = NumberRange.new(-11, -8),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.13),
			LockedToPart = true,
		})
		h.pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		h.pullRate = 70 * lod
	end
	return h
end

local function palms(char: Model, el, lod: number)
	local st = states[char]
	if st and not st.gone then
		return st
	end
	st = { hands = {}, build = 0, untilT = os.clock() + 1, fade = 0, gone = false, n = 0, lastShot = -math.huge }
	for _, side in ipairs(SIDES) do
		st.hands[side] = handGlow(el, lod, true)
	end
	states[char] = st
	Kit.every(function(dt, _t)
		if st.gone then
			return false
		end
		local now = os.clock()
		if not char.Parent then
			st.gone = true
		end
		if now > st.untilT then
			st.fade += dt / 0.25
		end
		if st.gone or st.fade >= 1 then
			st.gone = true
			for _, h in pairs(st.hands) do
				for _, e in ipairs({ h.glow, h.core, h.pull }) do
					e.Enabled = false
				end
				Common.cleanup(h.part, 0.3)
			end
			if states[char] == st then
				states[char] = nil
			end
			return false
		end
		local dim = 1 - st.fade
		for side, h in pairs(st.hands) do
			local p = palmPoint(char, side)
			if p then
				h.part.CFrame = CFrame.new(p)
			end
			h.pulse = math.max(h.pulse - dt * 7, 0)
			local flick = 1 + (math.random() - 0.5) * 0.15
			local r = (0.25 + 0.45 * st.build + 0.9 * h.pulse) * dim * flick
			h.glow.Size = NumberSequence.new(r * 2.4)
			h.core.Size = NumberSequence.new(r * 0.8)
		end
		return true
	end)
	return st
end

-- Which hand this shot leaves: they take turns (right first), but if the other hand is clearly the one thrust out
-- right now (a late or early message), the bolt comes out of that one, so it always leaves the extended palm.
local shotHand: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

local function pickHand(data, gap: number): (string?, Vector3?)
	local cached = shotHand[data]
	if cached then
		return cached.side, cached.at
	end
	local char = data and data.caster
	if typeof(char) ~= "Instance" or not char:IsA("Model") then
		return nil, nil
	end
	local st = states[char]
	local now = os.clock()
	local n = 1
	if st then
		if now - st.lastShot > gap * 3 then
			st.n = 0
		end
		st.n += 1
		st.lastShot = now
		n = st.n
	end
	local side = if n % 2 == 1 then "Right" else "Left"
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rp, lp = palmPoint(char, "Right"), palmPoint(char, "Left")
	if root and rp and lp then
		local look = root.CFrame.LookVector
		local fr = (rp - root.Position):Dot(look)
		local fl = (lp - root.Position):Dot(look)
		if side == "Right" and fl > fr + 0.6 then
			side = "Left"
		elseif side == "Left" and fr > fl + 0.6 then
			side = "Right"
		end
	end
	local at = if side == "Right" then rp else lp
	shotHand[data] = { side = side, at = at }
	return side, at
end

-- ===== charge: energy building in both palms =====

function RapidFire.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rp, lp = palmPoint(char, "Right"), palmPoint(char, "Left")
	if not root or not rp or not lp then
		return nil
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local st = palms(char, el, lod)
	local burst = spell.Burst
	st.build = 0
	st.fade = 0
	st.untilT = os.clock() + windUp + (burst.Count - 1) * burst.Gap + 0.3
	for _, h in pairs(st.hands) do
		if h.pull then
			h.pull.Enabled = true
		end
	end
	Kit.starFlash(rp, el.Secondary, 1.2, 2, { pop = false, streak = false })
	Kit.starFlash(lp, el.Secondary, 1.2, 2, { pop = false, streak = false })
	local light = Kit.floorLight((rp + lp) / 2, el.Light, 9, 1.2, 0.3, { grow = windUp })
	Common.sound("CastCharge", st.hands.Right.part)
	local done = false
	local nextArc = 0
	local glinted = false
	Kit.every(function(dt, t)
		if done or st.gone then
			return false
		end
		if t > windUp + 2 then -- safety: the release / cancel never came
			done = true
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		st.build = 1 - (1 - k) ^ 2
		for _, h in pairs(st.hands) do
			if h.pull then
				h.pull.Rate = h.pullRate * (0.4 + 0.6 * k)
			end
		end
		local r = st.hands.Right.part.Position
		local l = st.hands.Left.part.Position
		nextArc -= dt
		if nextArc <= 0 and lod >= 0.5 then
			nextArc = 0.08 - 0.04 * k
			if (r - l).Magnitude < 4 and math.random() < 0.5 + 0.4 * k then
				-- energy jumping between the two palms
				Common.arc(r, l, el.Core, 0.04, 0.05, nil, 4)
			else
				local from = if math.random() < 0.5 then r else l
				local d = Arcane.randomUnit()
				Common.arc(from + d * 0.15, from + d * (0.5 + 0.5 * k), el.Secondary, 0.035, 0.05, nil, 3)
			end
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(r, el.Secondary, 2.4, 3, { pop = false })
			Kit.starFlash(l, el.Secondary, 2.4, 3, { pop = false })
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
			for _, h in pairs(st.hands) do
				if h.pull then
					h.pull.Enabled = false
					h.pull:Clear()
				end
			end
			if cancelled then
				st.untilT = 0
				Kit.popLight(light, true)
				for _, h in pairs(st.hands) do
					Kit.sparks(
						h.part.Position,
						6,
						{ el = el, speed = { 6, 14 }, gravity = 50, life = { 0.25, 0.45 }, lod = lod }
					)
				end
				Common.sound("CastFizzle", st.hands.Right.part.Position)
			else
				st.build = 1
				Kit.popLight(light)
			end
		end,
		position = function(): Vector3
			return (st.hands.Right.part.Position + st.hands.Left.part.Position) / 2
		end,
	}
end

-- ===== each shot: the palm flares =====

function RapidFire.muzzle(origin: Vector3, dir: Vector3, el, data)
	local char = data and data.caster
	local lod = Kit.budget.lod(origin, Kit.isMine(char, nil))
	local _, spell = Common.element(data.spell)
	local st = if typeof(char) == "Instance" and char:IsA("Model") then palms(char, el, lod) else nil
	local side, at = pickHand(data, spell.Burst.Gap)
	local p = at or origin
	if side and st then
		st.build = 1
		st.untilT = math.max(st.untilT, os.clock() + spell.Burst.Gap + 0.25)
		st.hands[side].pulse = 1
	end
	Kit.starFlash(p, el.Secondary, 2.2, 2, { pop = false })
	if lod >= 0.5 then
		-- a tiny ring of force snapping off the palm
		Arcane.ring(Mesh.up(p + dir * 0.25, dir), 0.15, 0.8, 0.1, WHITE, { thick = 0.8, alpha = 0.1 })
		Kit.flipBurst(
			p,
			"SmokeRoll",
			1,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 0.4 }, { 1, 1.3 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.5),
				SpreadAngle = Vector2.new(40, 40),
			})
		)
	end
	Kit.sparks(
		p,
		5,
		{ el = el, color = el.Secondary, dir = dir, spread = 25, speed = { 30, 55 }, life = { 0.06, 0.14 }, lod = lod }
	)
	Common.sound("BoltCast", p)
end

-- ===== the bolt (a short white-hot dart) =====

local drawn: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function RapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local _, spell = Common.element(data.spell)
	local _, at = pickHand(data, spell.Burst.Gap)
	local start = at or origin
	local cf = CFrame.lookAt(start, start + dir)
	local core = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.32, CFrame = cf, Color = el.Core })
	for _, spec in ipairs({ { WHITE, 0, 0.11 }, { el.Secondary, 0.5, 0.32 } }) do
		local n = Arcane.neon("Needle", spec[1], spec[2])
		if n then
			n.Size = Vector3.new(spec[3], 1.2, spec[3])
			n:SetAttribute("Alpha", spec[2])
			n.Transparency = 1
			n.Parent = core
		end
	end
	local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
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
	trail(0.22, 0.08, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	if lod >= 0.5 then
		trail(0.7, 0.12, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.55 }, { 1, 1 } }))
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(2),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.08, 0.12),
	})
	drawn[core] = { off = start - origin, start = start, last = start }
	return core
end

function RapidFire.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local d = drawn[core]
	local at = pos
	local look = dir
	local tail = entry.origin or pos
	if d then
		-- leave the palm and merge onto the server's line within BLEND studs
		local k = math.clamp(1 - ((pos - (entry.origin or pos)).Magnitude / BLEND), 0, 1)
		k = k * k * (3 - 2 * k)
		at = pos + d.off * k
		local moved = at - d.last
		if moved.Magnitude > 1e-3 then
			look = moved.Unit
		end
		d.last = at
		tail = d.start
	end
	core.CFrame = CFrame.lookAt(at, at + look)
	local len = math.min(1.2, (tail - at).Magnitude)
	if len > 0.1 then
		local cf = Mesh.along(at - look * (len / 2 + 0.1), look)
		for _, c in ipairs(core:GetChildren()) do
			if c:IsA("MeshPart") then
				c.Size = Vector3.new(c.Size.X, len, c.Size.Z)
				c.CFrame = cf
				c.Transparency = c:GetAttribute("Alpha") or 0
			end
		end
	end
end

function RapidFire.stop(entry, _data)
	local core = entry.core
	core.Transparency = 1
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("BasePart") then
			c.Transparency = 1
		elseif c:IsA("ParticleEmitter") then
			c:Clear()
		end
	end
	Common.cleanup(core, 0.4)
end

-- ===== the hit =====

local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
local function overlay(victim: Instance?, el)
	if typeof(victim) ~= "Instance" or not victim:IsA("Model") then
		return
	end
	local now = os.clock()
	if now - (lastOverlay[victim] or -math.huge) >= 0.3 then
		lastOverlay[victim] = now
		Kit.hitOverlay(victim, el.Primary:Lerp(el.Secondary, 0.3))
	end
end

function RapidFire.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		overlay(data.victim, Common.element(data.spell))
	end
end

function RapidFire.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.fizzle then
		Kit.starFlash(point, el.Secondary, 1.2, 2, { pop = false, streak = false })
		return
	end
	if data.victim then
		if entry then
			entry.overlaid = true
		end
		overlay(data.victim, el)
	end
	local center = point + normal * 0.3
	Kit.starFlash(center, el.Secondary, if data.victim then 3.5 else 2.5, 2)
	Kit.sparks(center, if data.victim then 10 else 6, {
		el = el,
		color = el.Secondary,
		dir = normal,
		spread = 60,
		speed = { 20, 45 },
		life = { 0.08, 0.22 },
		gravity = 30,
		budget = budget,
	})
	local cf = Mesh.up(point + normal * 0.08, normal)
	Arcane.ring(cf, 0.2, 1.5, 0.15, el.Secondary, { thick = 1.2 })
	if budget.lod >= 0.5 then
		Arcane.ring(cf, 0.22, 1.6, 0.15, el.Dark, { thick = 1.2, alpha = 0.45, material = Enum.Material.SmoothPlastic })
	end
	if not data.victim and normal.Y > 0.6 and budget.lod >= 0.5 then
		Kit.groundMark("gouge", point, normal, 1.4, { el = el, budget = budget, coolTime = 0.9 })
	end
	if data.victim then
		Common.sound("BoltImpact", point)
	end
end

return RapidFire
