-- Geyser Dash look (Epic wave 2, Fire + Water + Dash: "zip forward, hitting anyone in the path, made of Geyser";
-- Launch, Burn). Server: Forms/Dash.luau with option EndSlam (Fx = "GeyserDash": where the dash ends a ring of
-- geysers bursts up round the caster, Forms/TechniqueKit.endSlam, SpellStep "slam"). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe (Fx/GeyserKit.luau), its own shape: the caster
-- rides a roaring jet of boiling water low over the ground, and lands in a ring of geysers. Nothing tall stands on
-- the caster: the eruption is a ring AROUND him, his own spot only splashes.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserDash": a low crouch, weight on the back foot, both palms pushed back and down) the ground
--            boils round the feet: wet sheen, orange cracks, bubbles, water spitting up.
--   kick-off a star at the feet, a spout of water blasted back, a foam ring racing over the floor.
--   dash     a jet of water roaring back from the feet (streaks and spray), a white foam glow at the feet, the heat
--            orange in it, droplets flung off, thin steam left hanging, a wet sheen along the path.
--   landing  (the new behaviour, EndSlam) a ring of geysers bursts up round the caster: stars, spouts of real water
--            particles flying up and raining back, a splash crown at his feet, a foam ring racing out to the reach,
--            the ground soaked with orange cracks cooling. Bodies inside the reach are launched (never him).
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second).
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), cast(data) (Fx/Dash.luau OWN_NAMES), slam(data) (SpellStep),
-- hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local GK = require(script.Parent.GeyserKit)

local GeyserDash = {}

-- ===== charge: the ground boils round the feet =====

function GeyserDash.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local back = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	back = if back.Magnitude > 1e-3 then -back.Unit else Vector3.zAxis
	return GK.groundCharge(data, windUp, {
		points = function()
			local side = back:Cross(Vector3.yAxis)
			return {
				feet + back * 1.2 + side * 0.9,
				feet + back * 1.2 - side * 0.9,
				feet + back * 2.4,
				feet + side * 1.7,
				feet - side * 1.7,
			}
		end,
		light = feet + Vector3.new(0, 0.5, 0),
		lightRange = 9,
		crack = 1.8,
	})
end

-- ===== the dash =====

function GeyserDash.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char, nil))
	local lod = budget.lod
	local time: number = spell.DashTime

	-- kick-off: a star, a spout of water blasted back, a foam ring racing over the floor
	Kit.starFlash(feet + Vector3.new(0, 0.8, 0), el.Core, 3.5, 2, { pop = false, streak = false })
	Water.foamRing(feet, Vector3.yAxis, 0.8, 5, 0.35, el, 0.15)
	local _, backAtt =
		Common.anchor(CFrame.lookAt(feet + Vector3.new(0, 0.8, 0), feet + Vector3.new(0, 1.4, 0) - dir), 3)
	Common.burst(
		backAtt,
		Kit.budget.count(16, lod),
		GK.waterStreak(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(20, 12),
			Speed = NumberRange.new(25, 40),
			Thick = 0.18,
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	Water.splash(feet + Vector3.new(0, 1, 0), 1, el, { Size = NumberSequence.new(3.6) }, budget)
	if look then
		Water.wetGround(look.position, look.normal, 4, 2.5, el)
	end
	Common.sound("DashCast", root)
	Common.sound("SplashCast", root)

	-- the ride: a jet of water roaring back from the feet, foam glowing at the feet, droplets, thin steam
	local legs = Instance.new("Attachment")
	legs.Position = Vector3.new(0, -2.4, 0.4)
	legs.CFrame = CFrame.lookAt(legs.Position, legs.Position + Vector3.new(0, 0.25, 1)) -- facing back (root space)
	legs.Parent = root
	local center = Instance.new("Attachment")
	center.Position = Vector3.new(0, -1, 0)
	center.Parent = root
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			legs,
			GK.waterStreak(el, { -- the jet: water streaks blasting back and falling
				Rate = 70 * math.max(lod, 0.4),
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(14, 10),
				Speed = NumberRange.new(28, 40),
				Thick = 0.2,
				Lifetime = NumberRange.new(0.35, 0.55),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			legs,
			Kit.flip("WaterSplash", { -- spray churning at the feet
				LockedToPart = true,
				Color = Common.seq(el.Core, el.Secondary),
				LightEmission = 0.25,
				LightInfluence = 0.45,
				Rate = 30,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 2.2 }, { 1, 3.2 } }),
				Transparency = Common.nseq({ { 0, 0.25 }, { 0.7, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.18, 0.26),
				Rotation = NumberRange.new(-20, 20),
				RotSpeed = NumberRange.new(0),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			legs,
			GK.foamGlow(el, {
				LockedToPart = true,
				Acceleration = Vector3.zero,
				Rate = 18,
				Speed = NumberRange.new(0.2, 0.5),
				Size = NumberSequence.new(3.2),
				Lifetime = NumberRange.new(0.1, 0.15),
			})
		)
	)
	table.insert(
		list,
		Common.emitter(legs, GK.heatGlow({ LockedToPart = true, Rate = 14, Size = NumberSequence.new(2.6) }))
	)
	table.insert(
		list,
		Common.emitter(center, { -- droplets flung off
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.5,
			Rate = 40 * lod,
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -GK.G, 0),
			Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
			Lifetime = NumberRange.new(0.4, 0.7),
		})
	)
	if lod >= 0.5 then
		table.insert(
			list,
			Common.emitter(
				center,
				GK.steam(el, { -- thin steam left hanging (see-through)
					Rate = 18,
					Speed = NumberRange.new(0.5, 1.5),
					SpreadAngle = Vector2.new(180, 180),
					Acceleration = Vector3.new(0, 2, 0),
					Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
					Lifetime = NumberRange.new(0.7, 1),
				})
			)
		)
	end
	budget:take("emitters", #list)

	local t0 = os.clock()
	local nextWet = 0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= nextWet and root.Parent then -- a wet sheen along the path
			nextWet = t + 0.06
			local g = Ground.find(root.Position, Vector3.yAxis, 6)
			if g then
				Water.sheen(g.position, g.normal, 3.2, 2.5, el)
			end
		end
		if t > time + 0.05 or not root.Parent then
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			Common.cleanup(legs, 1.5)
			Common.cleanup(center, 1.5)
		end
	end)
end

-- ===== the landing: a ring of geysers round the caster (EndSlam, SpellStep "slam") =====

function GeyserDash.slam(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 8
	local mine = Kit.isMine(data.caster)
	for _, v in ipairs(data.victims or {}) do
		mine = mine or Kit.isMine(nil, v)
	end
	local budget = Kit.budget.new(point, mine)
	-- his own spot only splashes: a low crown at the feet, a foam ring racing out to the reach
	Kit.starFlash(point + n * 0.8, el.Core, 5, 2)
	Water.crown(point, n, 4, el, { time = 0.45, tall = 0.6 })
	Water.foamRing(point, n, 1.5, radius, 0.5, el, 0.12)
	Water.puddle(point, n, radius * 0.7, el, 3)
	Kit.groundMark("magma", point, n, radius * 0.5, {
		color = GK.HEAT.Primary,
		core = GK.HEAT.Core,
		dark = GK.WET,
		budget = budget,
		coolTime = 1.8,
	})
	Kit.floorLight(point, el.Light, radius * 1.6, 1.8, 0.7, { budget = budget })
	Common.sound("PillarRise", point)
	Common.sound("SlamImpact", point)
	Common.shake(if mine then 0.45 else 0.18, 0.3, point, 45)
	-- the ring of geysers, a few studs out (never on the caster)
	local count = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 3
	local a0 = math.random() * math.pi * 2
	local calls = {}
	for i = 1, count do
		local a = a0 + i / count * math.pi * 2
		local p = point + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.55
		local g = Ground.find(p + n * 3, n, 6)
		local gp = if g then g.position else p
		calls[i] = function()
			GK.spout(gp, n, el, 11, Kit.budget.new(gp, mine), { width = 2.2, steam = i % 2 == 0 })
		end
	end
	Kit.spread(calls, 2)
end

-- ===== a struck body =====

function GeyserDash.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserDash
