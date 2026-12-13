-- Frostbite look (Rare reaction Frost + Shadow, Wizard Combo Spells §4 row 12: "a cold dark mist that hurts more
-- the longer you stay"; Slow + Blind). Source "BothHands", pose "Frostbite" (cupped hands at the mouth, a dark cold
-- breath blown out). Server: Forms/IceField.luau (Field "Mist"), which sends SpellStep cast and tick to this module.
-- Colours: Elements.Frostbite (cold indigo glow, pale ice edge, near-black mist). Shadow's look rules hold: never
-- an opaque black blob; the darkness has depth and a thin cold rim of pale ice light.
--
--   charge  a knot of cold darkness gathers in the cupped hands at the mouth (Void.knot), frost specks and cold
--           breath are pulled into it, pale frost glints flicker on the fingers.
--   release frame one: a cold white star at the hands; a stream of dark breath rolls out along the ground to the
--           spot (navy smoke with cold glints in it). The warning: a cold rune at the mist's edge, the ground under
--           it frosts and darkens.
--   mist    the mist stands at full size at once: low rolling navy-black smoke (lit a little from inside so it reads
--           on a dark floor), a thin pale-ice rim rolling at its edge, cold glints hanging in it, thin pale wisps
--           curling up. The frost THICKENS the longer it stands: every ~0.8 s more ice needles crust up out of the
--           ground inside it, so the place looks worse and worse to stay in. A dim indigo floor light.
--   bodies  each bite (tick) flashes the body cold indigo (at most once a second) and grows frost needles on it,
--           more the longer they have stayed (the server's count); the Blind and Slow looks are the status ones.
--   end     the mist drains into the ground, the needles heat up and pop one by one, a dark stain stays and fades.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local Frostbite = {}

local WHITE = Color3.new(1, 1, 1)
-- the hit overlay: a saturated cold indigo (a pale fill reads as a white ghost: review 2026-12-10)
local OVERLAY = Color3.fromRGB(85, 105, 235)
local LIMBS = { "UpperTorso", "LeftUpperArm", "RightUpperArm", "LeftLowerLeg", "RightLowerLeg", "Head", "Torso" }

local lastOverlay: { [Instance]: number } = {}

local function mouth(char: Model, spellId: string): Vector3?
	local head = char:FindFirstChild("Head") :: BasePart?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		local p = rh.Position:Lerp(lh.Position, 0.5)
		if head and head:IsA("BasePart") then
			p += head.CFrame.LookVector * 0.5
		end
		return p
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function Frostbite.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = mouth(char, data.spell)
	if not p0 then
		return nil
	end
	local mine = Kit.isMine(char)
	local budget = Kit.budget.new(p0, mine)
	local knot = Void.knot(p0, 0.3, { lod = budget.lod, rim = 0.72, violet = 0.5 })
	local _, att = Common.anchor(CFrame.new(p0), windUp + 1.2)
	local holder = att.Parent :: BasePart
	local frost = Common.emitter(att, {
		Texture = Common.Tex.Spark4,
		Color = Common.seq(WHITE, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0 }, { 0.3, 0.18 }, { 1, 0.04 } }),
		Speed = NumberRange.new(-8, -5),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25, 0.3),
		Rate = math.max(budget:take("particles", 26) / math.max(windUp, 0.1), 1),
		LockedToPart = true,
	})
	frost.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local breath = Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.EDGE),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -3, 0),
			Lifetime = NumberRange.new(0.5, 0.7),
			Rate = 10,
		})
	)
	Common.sound("CloudCast", holder)
	local t0 = os.clock()
	local done = false
	local nextGlint = 0
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local p = mouth(char, data.spell)
		if p then
			local k = math.min(t / windUp, 1)
			knot:set(p, 0.3 + 0.55 * k)
			holder.CFrame = CFrame.new(p)
			if t >= nextGlint then
				nextGlint = t + 0.12
				local g = p + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.1
				Kit.starFlash(g, el.Secondary, 0.6, 2, { pop = false, streak = false })
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			frost.Enabled = false
			breath.Enabled = false
			knot:stop(cancelled)
		end,
	}
end

-- ===== release + warning =====

-- the breath stream rolling along to the spot (one moving emitter of navy smoke and cold glints)
local function stream(from: Vector3, to: Vector3, time: number, el)
	local holder, att = Common.anchor(CFrame.new(from), time + 1.5)
	local smoke = Common.emitter(
		att,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.DEEP),
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 0.6, 0.65 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			Lifetime = NumberRange.new(0.5, 0.8),
			Rate = 45,
		})
	)
	local glints = Common.emitter(att, Void.specks({ Color = Common.seq(WHITE, el.Secondary), Rate = 30 }))
	local tr = Frost.trail(holder, 0.25, 0.2, 0.3)
	Kit.every(function(_dt, t)
		if not holder.Parent then
			return false
		end
		local k = math.min(t / time, 1)
		local e = 1 - (1 - k) ^ 2
		holder.CFrame = CFrame.new(from:Lerp(to, e) + Vector3.new(0, math.sin(k * math.pi) * 1.5, 0))
		if k >= 1 then
			smoke.Enabled = false
			glints.Enabled = false
			tr.Enabled = false
			return false
		end
		return true
	end)
end

-- data: caster, spell, origin, point, normal, warning, duration
function Frostbite.cast(data)
	local el, spell = Common.element(data.spell)
	local caster: Model? = data.caster
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.4
	local duration: number = data.duration or spell.Duration or 5
	local radius: number = spell.Radius or 10
	local mine = Kit.isMine(caster)

	local from = (caster and mouth(caster, data.spell)) or data.origin
	if from then
		Kit.starFlash(from, el.Secondary, 3.5, 2, { pop = false })
		stream(from, point + normal * 1.2, math.max(warning * 0.85, 0.15), el)
	end
	Common.sound("CloudCast", point)
	Kit.groundMark("rune", point, normal, radius * 2, { el = el, color = el.Primary, life = warning + 0.15 })
	Void.stain(point, normal, radius * 1.6, warning + duration + 1.5)
	task.delay(warning, function()
		Frostbite.mist(data, point, normal, radius, duration, el, mine)
	end)
end

-- ===== the mist =====

function Frostbite.mist(data, point: Vector3, normal: Vector3, r: number, duration: number, el, mine: boolean)
	local _, spell = Common.element(data.spell)
	local h: number = spell.Height or 9
	local budget = Kit.budget.new(point, mine)
	local base = point + normal * 0.3

	-- frame one: a cold star low over the ground, a pale rim ring rolling out, a dim indigo floor light
	Kit.starFlash(base + normal * 1.5, el.Secondary, 8, 2, { pop = false })
	Mesh.play(if Mesh.has("RingThin") then "RingThin" else "ThinRing", {
		cf = Mesh.up(base + normal * 0.2, normal),
		scale = Vector3.new(r * 0.6, 1, r * 0.6),
		grow = Vector3.new(1.75, 0.3, 1.75),
		time = 0.35,
		color = el.Secondary,
		alpha = { 0.1, 1 },
	})
	Kit.floorLight(point, el.Light, r * 1.2, 1.4, 0.9, { budget = budget })
	Kit.groundMark("frost", point, normal, r * 2, { el = el, life = duration + 1.4, coolDark = true })
	-- bodies already inside are bitten at once: the server's first tick sends them

	-- the mist's volume
	local vol = Common.part({
		Size = Vector3.new(r * 1.7, math.max(h * 0.35, 2), r * 1.7),
		CFrame = Mesh.up(base + normal * h * 0.18, normal),
		Transparency = 1,
	})
	Common.cleanup(vol, duration + 2.5)
	local rimPart = Common.part({
		Size = Vector3.new(r * 2, 0.5, r * 2),
		CFrame = Mesh.up(base + normal * 0.5, normal),
		Transparency = 1,
	})
	Common.cleanup(rimPart, duration + 2.5)
	local per = duration
	-- the low dark mist (navy, lit a little so it reads on a dark floor)
	local dark = Common.emitter(
		vol,
		Void.smoke({
			Color = Common.seq(Void.MID, Void.DEEP:Lerp(el.Primary, 0.12)),
			LightEmission = 0.05,
			LightInfluence = 0.35,
			Size = Common.nseq({ { 0, 3.5 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.45 }, { 0.75, 0.55 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -0.3, 0),
			Lifetime = NumberRange.new(1.4, 2),
			Rate = math.max(budget:take("particles", 60) / per, 3),
		})
	)
	-- the cold rim: pale ice mist rolling round the edge (ring-shaped part surface)
	rimPart.Shape = Enum.PartType.Cylinder
	rimPart.Size = Vector3.new(0.5, r * 2, r * 2)
	rimPart.CFrame = Mesh.up(base + normal * 0.5, normal) * CFrame.Angles(0, 0, math.pi / 2)
	local rimMist = Common.emitter(
		rimPart,
		Frost.mist({
			Color = ColorSequence.new(el.Secondary),
			LightEmission = 0.35,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 0.8),
			Lifetime = NumberRange.new(0.9, 1.3),
			Rate = math.max(budget:take("particles", 30) / per, 2),
		})
	)
	rimMist.Shape = Enum.ParticleEmitterShape.Cylinder
	rimMist.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	-- cold glints hanging in the dark
	local glints = Common.emitter(
		vol,
		Void.specks({
			Color = Common.seq(WHITE, el.Secondary),
			Rate = math.max(budget:take("particles", 30) / per, 2),
			Lifetime = NumberRange.new(0.4, 0.8),
		})
	)
	Common.sound("CloudCast", point)

	-- thin pale wisps curling up out of it
	local alive = true
	task.spawn(function()
		local n = 0
		while alive and n < 8 do
			n += 1
			local a = math.random() * math.pi * 2
			local start = base + Frost.outDir(normal, a) * r * math.random() * 0.8 + normal * 0.6
			local holder = Common.anchor(CFrame.new(start), 1.8)
			local tr = Frost.trail(holder, 0.1, 0.5, 0.2)
			tr.Color = ColorSequence.new(el.Secondary, el.Primary)
			local curl = (math.random() - 0.5) * 4
			Kit.every(function(_dt, t)
				if not holder.Parent then
					return false
				end
				holder.CFrame =
					CFrame.new(start + normal * (t * 4) + Frost.outDir(normal, a + t * curl) * math.sin(t * 3) * 0.8)
				if t > 1.1 then
					tr.Enabled = false
					return false
				end
				return true
			end)
			task.wait(duration / 8)
		end
	end)

	-- the frost thickens: more ice needles crust up out of the ground every wave
	local needles = {}
	local wave = 0
	task.spawn(function()
		while alive and wave < 6 do
			wave += 1
			local count = math.max(1, math.floor((1 + wave) * budget.lod + 0.5))
			for _ = 1, count do
				local a = math.random() * math.pi * 2
				local d = r * math.sqrt(math.random()) * 0.9
				local out = Frost.outDir(normal, a)
				local foot = Frost.groundUnder(base + out * d + normal * 3, nil, 8)
				local c = Frost.crystal(
					"CrystalShardC",
					Mesh.along(foot - normal * 0.15, (normal * 1.5 + out * (0.4 + math.random() * 0.5)).Unit, a),
					0.7 + wave * 0.18 + math.random() * 0.4,
					1.2
				)
				if c then
					Frost.grow(c, { lavender = false, hold = 1 })
					table.insert(needles, c)
				end
			end
			task.wait(0.8)
		end
	end)

	-- the end: the mist drains into the ground, the needles pop one by one
	task.delay(duration, function()
		alive = false
		dark.Enabled = false
		rimMist.Enabled = false
		glints.Enabled = false
		Frost.popInOrder(needles, 0.025, el, Kit.budget.new(point, mine))
		Common.sound("WallBreak", point)
		task.delay(3, function()
			for _, c in ipairs(needles) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
	end)
end

-- ===== ticks: the bite =====

-- frost needles on the body: `n` small crystals on limbs, riding them for `life` seconds, then popping
local function crust(victim: Model, n: number, life: number, el)
	local pieces = {}
	for i = 1, n do
		local limb = victim:FindFirstChild(LIMBS[(i - 1) % #LIMBS + 1]) :: BasePart?
		if limb and limb:IsA("BasePart") then
			local out = Vector3.new(math.random() - 0.5, math.random() * 0.6, math.random() - 0.5).Unit
			local rel = CFrame.new(out * limb.Size.X * 0.4)
			local c = Frost.crystal("CrystalShardC", Mesh.along(limb.Position, out, i), 0.6 + math.random() * 0.3, 1.1)
			if c then
				Frost.grow(c, { lavender = false })
				table.insert(pieces, { c = c, limb = limb, rel = rel, out = out })
			end
		end
	end
	local t0 = os.clock()
	Kit.every(function()
		for _, p in ipairs(pieces) do
			if p.c.part.Parent and p.limb.Parent then
				local cf = p.limb.CFrame * p.rel
				p.c.setBase(Mesh.along(cf.Position, p.limb.CFrame:VectorToWorldSpace(p.out), 0))
			end
		end
		return os.clock() - t0 < life + 0.4
	end)
	task.delay(life, function()
		local list = {}
		for _, p in ipairs(pieces) do
			table.insert(list, p.c)
		end
		Frost.popInOrder(list, 0.02, el, nil, 0.08)
	end)
end

-- data: caster, spell, point, hits = { { victim, level, damage } }, maxDamage
function Frostbite.tick(data)
	local el = Common.element(data.spell)
	for _, h in ipairs(data.hits or {}) do
		local victim: Model? = h.victim
		local vr = victim and Targets.root(victim)
		if victim and vr then
			local t = os.clock()
			if t - (lastOverlay[victim] or -9) >= 1 then
				lastOverlay[victim] = t
				Kit.hitOverlay(victim, OVERLAY, 0.35)
				-- deeper frostbite = more needles on the body (level = ticks stayed in a row, from the server)
				crust(victim, math.clamp(h.level or 1, 1, 6), 0.9, el)
				Kit.starFlash(
					vr.Position,
					el.Secondary,
					1.5 + math.min(h.level or 1, 6) * 0.3,
					2,
					{ pop = false, streak = false }
				)
			end
		end
	end
end

return Frostbite
