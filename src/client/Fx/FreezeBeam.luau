-- Freeze Beam look (Epic wave 3, Frost + Water + Beam: "straight beam held ~1.5 s, made of Freeze"; Freeze).
-- Server: Forms/Beam.luau with option Chain (Forms/Chain.luau: from a body the beam freezes, the freeze jumps on to
-- the nearest other body; SpellStep "jump"). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Freeze's
-- palette and recipe (Fx/FreezeKit.luau), its own shape: not a thin ray (Freeze Ray), a jet of freezing water from
-- both palms that turns to ice where it lands, building a crust of ice there while it is held.
--
-- In plain words, phase by phase:
--   charge   (pose "FreezeBeam": palms facing round the ball) a ball of water between the palms; frost needles
--            crystallise round it.
--   fire     a star at the hands, a spray of drops; the jet: a white core in a freezing-blue rim and a wide soft
--            halo (visible on the dark floor), water streaks racing along it, frost glitter peeling off it.
--            Where it lands the water freezes: frost spreading, short crystals building up one after another, chips
--            and spray thrown off. A held body flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--   jump     (Chain) from the frozen body a line of frost crystals races over the floor to the nearest other body,
--            and it freezes too (a white star on it).
--   end      the jet thins out in 0.15 s; the ice it built cracks white and pops one by one.
--   hit      freezing spray off the body; it flashes ice blue and jagged ice crystals grow over it (the Freeze status, W-041).
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Beam.luau Own), jump (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local BeamRig = require(script.Parent.BeamRig)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local FR = require(script.Parent.FireReactions)
local FK = require(script.Parent.FreezeKit)

local FreezeBeam = {}

local MAX_CRYSTALS = 9

local function bodyOf(inst: Instance?): Model?
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	while m and not m:FindFirstChildOfClass("Humanoid") do
		m = m:FindFirstAncestorOfClass("Model")
	end
	return m
end

-- between the palms
local function between(char: Model, spellId: string): Vector3?
	local r = FR.palm(char, spellId, 0.3)
	local l = FR.leftPalm(char, 0.3)
	if r and l then
		return (r + l) * 0.5
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function FreezeBeam.charge(data, windUp: number)
	return FK.palmCharge(data, windUp, {
		point = function(ch: Model): Vector3?
			return between(ch, data.spell)
		end,
		r1 = 1.25,
		wet = 3,
	})
end

-- ===== the jet =====

function FreezeBeam.cast(data)
	local el = Common.element(data.spell)
	local root = (data.caster :: Model):FindFirstChild("HumanoidRootPart")
	if root then
		Common.sound("BeamCharge", root)
	end
	local mine = Kit.isMine(data.caster)
	local beams = {}
	local startPart, endPart, jetAtt, endAtt, endLight
	local emitters: { ParticleEmitter } = {}
	local crystals = {}
	local nextCrystal, nextSpray = 0, 0
	local lastCrystal: Vector3? = nil
	local budget

	BeamRig.run(data, {
		start = function(s, e, n, hit)
			budget = Kit.budget.new(e, mine)
			startPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(s, e) })
			endPart = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(e, e + n) })
			local a0 = Instance.new("Attachment")
			a0.Parent = startPart
			local a1 = Instance.new("Attachment")
			a1.Parent = endPart
			endAtt = Instance.new("Attachment")
			endAtt.Parent = endPart
			-- the white core, the freezing-blue rim, the wide soft halo (visible on the dark floor)
			for _, w in ipairs({
				{ 0.32, FK.WHITE, 0, 1, nil },
				{ 1, el.Primary, 0.45, 0.8, nil },
				{ 3.4, el.Light, 0.78, 0.5, Common.Tex.Glow },
			}) do
				local b = Instance.new("Beam")
				b.Attachment0 = a0
				b.Attachment1 = a1
				b.FaceCamera = true
				b.LightEmission = w[4]
				b.LightInfluence = 0
				b.Segments = 1
				b.Width0, b.Width1 = w[1] * 0.8, w[1] * 1.2
				b.Color = Common.seq(w[2])
				b.Transparency = NumberSequence.new(w[3])
				if w[5] then
					b.Texture = w[5]
					b.TextureMode = Enum.TextureMode.Stretch
				end
				b.Parent = startPart
				table.insert(beams, { beam = b, width = w[1] })
			end
			jetAtt = Instance.new("Attachment")
			jetAtt.Parent = startPart
			local len = (e - s).Magnitude
			table.insert( -- water streaks racing along it
				emitters,
				Common.emitter(
					jetAtt,
					FK.iceStreak(el, {
						Rate = 60 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(2, 2),
						Speed = NumberRange.new(90, 110),
						Drag = 0,
						Size = Common.nseq({ { 0, 0.2 }, { 1, 0.08 } }),
						Lifetime = NumberRange.new(math.clamp(len / 100, 0.08, 0.55)),
					})
				)
			)
			table.insert( -- spray rolling along the outside of the jet
				emitters,
				Common.emitter(
					jetAtt,
					Kit.flip("WaterSplash", {
						Color = Common.seq(el.Core, el.Secondary),
						LightEmission = 0.25,
						LightInfluence = 0.45,
						Rate = 20 * math.max(budget.lod, 0.4),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(4, 4),
						Speed = NumberRange.new(60, 75),
						Size = Common.nseq({ { 0, 0.9 }, { 1, 2.2 } }),
						Transparency = Common.nseq({ { 0, 0.45 }, { 0.6, 0.6 }, { 1, 1 } }),
						Lifetime = NumberRange.new(math.clamp(len / 70, 0.1, 0.8)),
						Rotation = NumberRange.new(0, 360),
						RotSpeed = NumberRange.new(-60, 60),
					})
				)
			)
			table.insert( -- frost glitter peeling off it
				emitters,
				Common.emitter(
					jetAtt,
					Frost.glitterProps({
						Rate = 30 * budget.lod,
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(6, 6),
						Speed = NumberRange.new(20, 50),
						Drag = 3,
						Lifetime = NumberRange.new(0.4, 0.8),
					})
				)
			)
			-- where it lands: frost mist and chips thrown off
			table.insert(
				emitters,
				Common.emitter(
					endAtt,
					FK.coldMist(el, {
						Rate = 5 * math.max(budget.lod, 0.5),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(60, 60),
						Speed = NumberRange.new(2, 5),
						Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
						Lifetime = NumberRange.new(0.6, 0.9),
					})
				)
			)
			budget:take("emitters", #emitters)
			endLight = if budget:take("lights", 1) > 0 then Common.light(endPart, el.Light, 10, 1) else nil
			Kit.starFlash(s, el.Core, 4, 2)
			local _, sAtt = Common.anchor(CFrame.lookAt(s, e), 1.5)
			Water.drops(sAtt, Kit.budget.count(12, budget.lod), el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(16, 30),
			})
			Kit.floorLight(s, el.Light, 9, 1.3, 0.4, { budget = budget })
			if hit then
				Kit.starFlash(e + n * 0.5, el.Core, 3, 2, { pop = false })
			end
			Common.sound("BeamFire", s)
			Common.sound("SplashCast", s)
		end,
		step = function(dt, t, s, e, n, hit)
			startPart.CFrame = CFrame.lookAt(s, e)
			endPart.CFrame = CFrame.lookAt(e, e + n)
			local flick = 0.9 + math.random() * 0.2
			for _, b in ipairs(beams) do
				b.beam.Width0 = b.width * 0.8 * flick
				b.beam.Width1 = b.width * 1.2 * flick
			end
			if endLight then
				endLight.Brightness = (if hit then 1.1 else 0.5) * flick
			end
			-- spray and chips thrown off where it lands
			nextSpray -= dt
			if hit and nextSpray <= 0 then
				nextSpray = 0.1
				Water.splash(e + n * 0.8, 1, el, {
					Size = NumberSequence.new(2 + math.random()),
					Lifetime = NumberRange.new(0.25, 0.35),
					SpreadAngle = Vector2.new(30, 30),
				})
				local _, att = Common.anchor(Mesh.up(e + n * 0.4, n, 0), 1.5)
				Frost.chips(att, Kit.budget.count(4, budget.lod), {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(60, 60),
				})
			end
			-- a held body flashes ice blue (once a second); elsewhere the water freezes into a crust of crystals
			local victim = hit and bodyOf(hit.Instance)
			if victim then
				FR.overlay(victim, FK.OVERLAY)
			elseif hit then
				nextCrystal -= dt
				if nextCrystal <= 0 and (not lastCrystal or (e - lastCrystal).Magnitude > 0.8) then
					nextCrystal = 0.12
					lastCrystal = e
					local out = Frost.outDir(n, math.random() * math.pi * 2)
					local c = Frost.crystal(
						if #crystals % 3 == 0 then "CrystalSpireB" else "CrystalShardC",
						Mesh.along(e + out * math.random() * 1.2 - n * 0.2, (n * 1.5 + out).Unit, math.random() * 6),
						0.9 + math.random() * 0.9 + math.min(t, 1.5) * 0.4,
						if #crystals % 3 == 0 then 0.7 else 1.2
					)
					if c then
						Frost.grow(c)
						table.insert(crystals, c)
						if #crystals > MAX_CRYSTALS then
							Frost.popInOrder({ table.remove(crystals, 1) }, 0, el, budget)
						end
					end
					Kit.groundMark("frost", e, n, 3.5, { el = el, life = 3, budget = budget })
				end
			end
			if t < 0.05 then
				Common.shake(0.15, 0.1, s, 30)
			end
		end,
		stop = function(s, _e, _n, fired)
			if not fired then
				return
			end
			for _, em in ipairs(emitters) do
				em.Enabled = false
			end
			for _, b in ipairs(beams) do
				Kit.fade(b.beam, 0.15)
			end
			if endLight then
				Common.tween(endLight, 0.3, { Brightness = 0 })
			end
			Common.cleanup(startPart, 2)
			Common.cleanup(endPart, 2)
			Water.drops(s, Kit.budget.count(8, budget.lod), el, {
				SpreadAngle = Vector2.new(180, 180),
				Speed = NumberRange.new(3, 8),
			})
			-- the ice it built cracks and pops a moment later
			task.delay(0.9, function()
				Frost.popInOrder(crystals, 0.04, el, Kit.budget.new(s, mine))
			end)
		end,
	})
end

-- ===== the freeze jumps on (Forms/Chain.luau, SpellStep "jump") =====

-- a line of frost crystals racing over the floor from the frozen body to the next one
function FreezeBeam.jump(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local to: Vector3 = data.to
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(to, mine)
	local a = FR.ground(from, 8)
	local b = FR.ground(to, 8)
	local d = b - a
	local len = d.Magnitude
	if len < 1 then
		return
	end
	local dir = d / len
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local n = math.clamp(math.floor(len / 1.6), 3, 10)
	local made = {}
	local race = 0.2
	for i = 1, n do
		task.delay(race * (i - 1) / n, function()
			local p = a + dir * (len * (i - 0.5) / n) + side * (if i % 2 == 0 then 0.35 else -0.35)
			local out = (dir * 0.6 + side * (if i % 2 == 0 then 0.6 else -0.6) + Vector3.yAxis * 1.4).Unit
			local c = Frost.crystal("CrystalShardC", Mesh.along(p - Vector3.yAxis * 0.2, out, i), 0.8 + i * 0.06, 1.2)
			if c then
				Frost.grow(c)
				table.insert(made, c)
			end
			if i % 2 == 1 then
				Kit.groundMark("frost", p, Vector3.yAxis, 2.6, { el = el, life = 2, budget = budget })
			end
		end)
	end
	task.delay(race, function()
		Kit.starFlash(to, FK.WHITE, 4, 2)
		Frost.streaks(to, 8, { spread = 180, budget = budget })
		Common.sound("ShardImpact", to)
	end)
	task.delay(race + 1, function()
		Frost.popInOrder(made, 0.025, el, budget)
	end)
	Common.sound("ShardCast", from)
end

-- ===== a struck body =====

function FreezeBeam.hit(point: Vector3, el, data)
	FK.hit(point, el, data)
end

return FreezeBeam
