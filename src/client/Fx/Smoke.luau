-- Smoke look (Rare, Wind + Shadow: "a smoke screen; you're hidden inside it", Wizard Combo Spells §4 row 21; Blind).
-- Server: Forms/Screen.luau (SpellFx "SpellStep" fx "Smoke": burst, fade; "SmokeHiddenUntil" (server time) on the
-- caster while they stand inside; anyone else inside is Blinded: Shadow's Blind, client/ShadowVision + Fx/Void).
-- Phase C/E look rules; colours: Config Elements.Smoke (violet-grey sheen, pale smoke edge, charcoal). Not Shadow's
-- void: real, heavy, rolling smoke, wind-driven, charcoal with a faint cold sheen. It is dark and big, but it does
-- not glow (nothing bright near the caster), and only the short burst flash is light.
--
-- In plain words, phase by phase:
--   charge   (pose "Smoke": a crouch, the right fist drawn up by the ear, the left hand low) smoke curls up the legs
--            from a dark pool spreading at the feet; grey wind wisps circle the ankles.
--   burst    the fist slams down to the ground: a small cold flash, a ring of air racing out, and a wall of
--            charcoal smoke rolls outward from the feet in every direction (fast, then slowing), a dark ring
--            following it over the ground.
--   screen   for its Duration a thick standing cloud (rolling charcoal smoke filling the whole volume, a churning
--            rim at the edge, wisps curling off the top, grey wind crescents turning through it slowly).
--            While the caster stands inside, other screens can't see them at all; on their own screen they are a
--            faint ghost (so they can still play). When they step out or it ends, they fade back in with a few wisps.
--   fade     the smoke stops rolling, thins and drifts up and away.
--
-- Interface: Smoke.charge(data, windUp) (Fx/Charge.luau OWN), Smoke.burst / fade (SpellStep).

local Players = game:GetService("Players")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Void = require(script.Parent.Void)
local Wind = require(script.Parent.Wind)

local Smoke = {}

local GHOST = 0.7 -- how see-through the caster is on their own screen while hidden
local FADE = 0.2 -- seconds to fade out / back in

local function smokeProps(el, props)
	local p = Void.smoke({
		-- charcoal grey, lit by the sun: near-black smoke turned the whole screen black (review 2026-12-10)
		Color = Common.seq(el.Primary:Lerp(el.Secondary, 0.2):Lerp(el.Dark, 0.35), el.Dark:Lerp(el.Primary, 0.45)),
		LightInfluence = 0.7,
	})
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

local function feetOf(char: Model): (Vector3?, Vector3)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil, Vector3.yAxis
	end
	local g = Kit.findGround(root.Position, Vector3.yAxis, 8, { char })
	if g then
		return g.position, g.normal
	end
	return root.Position - Vector3.new(0, 3, 0), Vector3.yAxis
end

-- ===== charge: smoke curling up the legs =====

function Smoke.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local feet = feetOf(char)
	if not feet then
		return nil
	end
	local lod = Kit.budget.lod(feet, Kit.isMine(char))
	local pad = Common.part({ Size = Vector3.new(3, 0.2, 3), CFrame = CFrame.new(feet), Transparency = 1 })
	Common.cleanup(pad, windUp + 2)
	local curl = Common.emitter(
		pad,
		smokeProps(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(2, 4),
			SpreadAngle = Vector2.new(15, 15),
			Lifetime = NumberRange.new(0.5, 0.8),
			Rate = 26 * lod,
		})
	)
	Void.rift(feet, Vector3.yAxis, 3, { life = windUp + 0.3, spin = 1.2, grow = { 0.3, 1 } })
	local t0 = os.clock()
	local done = false
	local nextWisp = 0
	Common.sound("CloudCast", pad)
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local f = feetOf(char)
		if f then
			pad.CFrame = CFrame.new(f)
		end
		if t >= nextWisp and f then
			nextWisp = t + 0.12
			local a = (os.clock() - t0) * 6
			Wind.crescent(Mesh.up(f + Vector3.new(0, 0.5, 0), Vector3.yAxis, a), {
				size = 3,
				time = 0.25,
				sweep = 1.4,
				color = el.Secondary,
				alpha = 0.6,
				dark = false,
				minor = true,
			})
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			curl.Enabled = false
			if cancelled then
				Common.sound("CastFizzle", pad.Position)
			end
		end,
	}
end

-- ===== hiding the caster =====

local function setHidden(char: Model, amount: number)
	for _, d in ipairs(char:GetDescendants()) do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = amount
		end
	end
end

local watching: { [Model]: boolean } = {}

-- Fade the caster out on every screen while "SmokeHiddenUntil" (server time) is ahead (it is renewed by the
-- server while they stand inside the smoke); back in with a few wisps when it runs out.
local function watchHidden(char: Model, el, untilAbout: number)
	if watching[char] then
		return
	end
	watching[char] = true
	local me = Players.LocalPlayer
	local mine = me ~= nil and char == me.Character
	local full = if mine then GHOST else 1
	local level = 0
	Kit.every(function(dt)
		if not char.Parent or os.clock() > untilAbout + 3 then
			setHidden(char, 0)
			watching[char] = nil
			return false
		end
		local attr = char:GetAttribute("SmokeHiddenUntil")
		local hidden = typeof(attr) == "number" and attr > workspace:GetServerTimeNow()
		local was = level
		level = math.clamp(level + (if hidden then dt else -dt) / FADE, 0, 1)
		setHidden(char, full * level)
		if was > 0.5 and level <= 0.5 then
			-- stepping out: a few wisps peel off
			local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				Kit.flipBurst(
					root.Position,
					"SmokeRoll",
					4,
					smokeProps(el, {
						Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
						Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
						Speed = NumberRange.new(1, 3),
						SpreadAngle = Vector2.new(180, 180),
						Lifetime = NumberRange.new(0.6, 0.9),
					})
				)
			end
		end
		return true
	end)
end

-- ===== burst: the smoke screen =====

type Screen = { alive: boolean, emitters: { ParticleEmitter }, box: BasePart }
local screens: { [Instance]: Screen } = {}

function Smoke.burst(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local radius: number = data.radius or spell.Radius or 10
	local height: number = data.height or spell.Height or 9
	local duration: number = data.duration or spell.Duration or 5
	local budget = Kit.budget.new(point, Kit.isMine(caster))

	-- the slam: a small cold flash, a ring of air, a wall of smoke rolling out from the feet
	Kit.starFlash(point + Vector3.new(0, 1, 0), el.Secondary, 3.5, 2, { pop = false })
	Common.sound("CloudCast", point)
	Common.sound("SlamImpact", point)
	Wind.ring(CFrame.new(point + Vector3.new(0, 0.3, 0)), 1, radius * 1.3, 0.4, el.Secondary, 0.3)
	local _, att = Common.anchor(CFrame.new(point + Vector3.new(0, 1, 0)), 3)
	Common.burst(
		att,
		Kit.budget.count(24, budget.lod),
		smokeProps(el, {
			Size = Common.nseq({ { 0, 2.5 }, { 1, 6 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(radius * 2.2, radius * 3),
			Drag = 4,
			SpreadAngle = Vector2.new(180, 12),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 1, 0),
			Lifetime = NumberRange.new(1, 1.4),
		})
	)
	Mesh.play("RingThin", {
		cf = Mesh.up(point + Vector3.new(0, 0.1, 0), Vector3.yAxis),
		scale = Vector3.new(1.5, 4, 1.5),
		grow = Vector3.new(radius / 1.5, 0.3, radius / 1.5),
		time = 0.5,
		hold = 0.2,
		color = el.Dark,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.2, 1 },
	})

	-- the standing cloud
	local box = Common.part({
		Size = Vector3.new(radius * 1.7, height * 0.9, radius * 1.7),
		CFrame = CFrame.new(point + Vector3.new(0, height * 0.45, 0)),
		Transparency = 1,
	})
	Common.cleanup(box, duration + 4)
	local emitters = {}
	table.insert(
		emitters,
		Common.emitter(
			box,
			smokeProps(el, { -- the body: rolling smoke filling the volume
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, radius * 0.55 }, { 1, radius * 0.85 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.12 }, { 0.8, 0.2 }, { 1, 1 } }),
				Speed = NumberRange.new(0.3, 1.2),
				SpreadAngle = Vector2.new(180, 180),
				RotSpeed = NumberRange.new(-20, 20),
				Lifetime = NumberRange.new(1.6, 2.2),
				Rate = if budget.lod >= 0.5 then 16 else 8,
			})
		)
	)
	local rim = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, radius * 2, radius * 2),
		CFrame = CFrame.new(point + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
	})
	Common.cleanup(rim, duration + 4)
	table.insert(
		emitters,
		Common.emitter(
			rim,
			smokeProps(el, { -- the churning rim at the edge
				Shape = Enum.ParticleEmitterShape.Disc,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 4.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.25 }, { 1, 1 } }),
				Speed = NumberRange.new(0.5, 1.5),
				Acceleration = Vector3.new(0, 1.2, 0),
				Lifetime = NumberRange.new(1, 1.5),
				Rate = 14 * budget.lod,
			})
		)
	)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, height * 0.45, 0)
	top.Parent = box
	table.insert(
		emitters,
		Common.emitter(
			top,
			smokeProps(el, { -- wisps curling off the top
				Color = Common.seq(el.Secondary:Lerp(el.Dark, 0.55), el.Dark),
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
				Speed = NumberRange.new(1.5, 3),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Lifetime = NumberRange.new(1, 1.4),
				Rate = 6 * budget.lod,
			})
		)
	)
	budget:take("emitters", #emitters)
	local state: Screen = { alive = true, emitters = emitters, box = box }
	screens[caster] = state
	-- grey wind crescents turning slowly through it
	local nextCrescent = 0.3
	Kit.every(function(_dt, t)
		if not state.alive or t > duration + 0.5 then
			return false
		end
		if t >= nextCrescent and budget.lod >= 0.5 then
			nextCrescent = t + 0.45
			local a = math.random() * math.pi * 2
			local r = radius * (0.4 + math.random() * 0.4)
			local p = point + Vector3.new(math.cos(a) * r, 1 + math.random() * height * 0.6, math.sin(a) * r)
			local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
			Wind.crescent(CFrame.lookAt(p, p + tangent), {
				size = 5,
				time = 0.5,
				sweep = 0.9,
				color = el.Secondary,
				alpha = 0.65,
				dark = false,
				minor = true,
			})
		end
		return true
	end)
	watchHidden(caster, el, os.clock() + duration + 1)
	-- safety: the smoke clears by itself if the fade message is lost
	task.delay(duration + 1, function()
		if screens[caster] == state then
			Smoke.fade({ caster = caster, spell = data.spell })
		end
	end)
end

function Smoke.fade(data)
	local state = screens[data.caster]
	if not state then
		return
	end
	screens[data.caster] = nil
	state.alive = false
	for _, e in ipairs(state.emitters) do
		e.Enabled = false
	end
	-- the last of it drifts up and away
	if state.box.Parent then
		local el = Common.element(data.spell)
		Common.burst(
			state.box,
			Kit.budget.count(8, Kit.budget.lod(state.box.Position)),
			smokeProps(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Size = Common.nseq({ { 0, 4 }, { 1, 7 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Speed = NumberRange.new(1, 2),
				Acceleration = Vector3.new(0, 2, 0),
				Lifetime = NumberRange.new(1.2, 1.6),
			})
		)
	end
end

return Smoke
