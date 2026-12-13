-- Lava Bolt look (Epic wave 1, Earth + Fire + Bolt: "fast, dodgeable projectile, made of Lava"; Strong Burn).
-- Server: Forms/Bolt.luau with option Linger without Explode (where it strikes a body or the ground, a small molten
-- puddle stays that burns whoever stands in it, Forms/Linger.luau). Lava's palette and pieces (Fx/Lava.luau,
-- Fx/LavaWall.luau, shared Fx/MoltenKit.luau), its own shape: Lava heaves a glob on a high arc into a pool; Lava Bolt
-- is a fast, tumbling slug of magma thrown flat from the palm, shedding its crust as it flies.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaBolt": the right arm cocked back at the shoulder, palm up, the left hand forward to aim) magma
--            wells up in the right palm and swells into a glob, its crust forming red-hot and cooling black, white-
--            hot seams showing through; drops fall off the hand and hiss, heat smoke curls up, a red floor light grows.
--   release  a hard star and a cone of fire thrown forward, streak sparks, the crust cracking off the hand.
--   flight   a tumbling glob of magma in a cracked black crust, its seams glowing; a ribbon of fire and dark smoke
--            behind it, molten drops raining off it, and every ~0.12 s a glowing chunk of crust breaks off and falls.
--   impact   a molten splash (star, crown of lava, fire, chunks and black crust plates, streak sparks, thin ring);
--            on a body: a heavy splash of drops and the body flashes molten orange.
--   puddle   (the server's Linger) where it struck, lava spreads into a small pool on the ground under drifting
--            crust for Linger.Duration seconds, bubbling and smoking, then cools to black.
--   status   Strong Burn on a body is Lava's (molten patches cooling to crust, fire, drips: Fx/Lava.luau).
--
-- Interface: charge (Fx/Charge.luau OWN), muzzle / make / step / stop / late / impact (Fx/Bolt.luau Own), hit (BodyHit).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local MK = require(script.Parent.MoltenKit)

local LavaBolt = {}

local R = 0.85 -- the flying glob's radius (big enough to read from the showcase camera)

-- ===== charge: magma wells up in the right palm =====

function LavaBolt.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = FR.palm(char, data.spell, 0.35)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false
	local core = MK.glob(p0, 0.1, el, MK.RED_HOT)
	local crust = core:FindFirstChild("Crust") :: BasePart?
	if crust then
		Common.tween(crust, windUp, { Color = el.Dark })
	end
	local att = Instance.new("Attachment")
	att.Parent = core
	local up = Instance.new("Attachment")
	up.Parent = core
	local lick = Common.emitter(
		up,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 18,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 5, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.12 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	local drips = Common.emitter(att, MK.drops(el, { Rate = 8 * lod }))
	local smoke = Common.emitter(
		up,
		FR.smoke(el.Dark, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 1.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	Kit.starFlash(p0, el.Secondary, 1.4, 2, { pop = false, streak = false })
	local light = Kit.floorLight(p0, el.Light, 9, 1.6, 0.35, { grow = windUp })
	Common.sound("FlameCast", core)

	local nextBubble = 0.1
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local r = 0.1 + 0.45 * e
		local palm = FR.palm(char, data.spell, 0.3)
		if palm then
			local at = palm + Vector3.new(0, r * 0.8, 0)
			MK.placeGlob(core, CFrame.new(at) * CFrame.Angles(t * 1.5, t * 2.2, 0), r * (1 + math.sin(t * 22) * 0.05))
			up.WorldPosition = at + Vector3.new(0, r, 0)
			if t >= nextBubble then -- a molten bubble swells and pops on the glob's skin
				nextBubble = t + 0.12 + math.random() * 0.08
				MK.bubble(at + MK.randomUnit() * r, 0.3 + e * 0.3, el, lod)
			end
		end
		lick.Size = Common.nseq({ { 0, r * 1.4 }, { 1, r * 0.4 } })
		drips.Rate = (6 + 22 * e) * lod
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = core.Position
		lick.Enabled = false
		smoke.Enabled = false
		MK.dropGlob(core)
		if cancelled then -- the glob crusts over and falls off the hand
			Kit.popLight(light, true)
			Common.burst(att, 10, MK.drops(el, { Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180) }))
			Mesh.play("CrustPlate", {
				cf = CFrame.new(p) * Mesh.randomTurn(),
				scale = 0.5,
				vel = Vector3.new(0, 4, 0),
				gravity = 80,
				time = 0.8,
				hold = 0.6,
				color = el.Dark,
				material = Enum.Material.Basalt,
				alpha = { 0, 1 },
			})
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== release =====

function LavaBolt.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.6)
	Kit.starFlash(origin, el.Secondary, 4, 2)
	Kit.flipBurst(att, "FireBurstHD", 4, {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100)),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(22, 22),
		Speed = NumberRange.new(14, 22),
		Drag = 6,
		Size = Common.nseq({ { 0, 1.2 }, { 0.4, 2.4 }, { 1, 3 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.4),
		LightEmission = 0.5,
	}, { budget = budget })
	Kit.sparks(att, 14, { el = el, dir = dir, spread = 25, speed = { 30, 55 }, life = { 0.12, 0.25 }, budget = budget })
	Common.burst(
		att,
		Kit.budget.count(10, budget.lod),
		MK.drops(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(10, 20),
		})
	)
	Common.sound("BoltCast", origin)
	Common.sound("FlameCast", origin)
end

-- ===== flight =====

function LavaBolt.make(origin: Vector3, _dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core = MK.glob(origin, R, el)
	local att = Instance.new("Attachment")
	att.Parent = core
	-- a ribbon of fire streaming behind it, dark smoke under it, molten drops raining off it
	Common.emitter(
		att,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 45,
			Size = Common.nseq({ { 0, R * 2 }, { 0.5, R * 1.4 }, { 1, 0.3 } }),
			Speed = NumberRange.new(0.5, 1.5),
			Lifetime = NumberRange.new(0.18, 0.28),
			LightEmission = 0.45,
		})
	)
	if lod > 0.3 then
		Common.emitter(
			att,
			FR.smoke(el.Dark, {
				Rate = 22,
				Speed = NumberRange.new(0.3, 1),
				Acceleration = Vector3.new(0, 2.5, 0),
				Size = Common.nseq({ { 0, R * 1.4 }, { 1, R * 3.2 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
				ZOffset = -1,
			})
		)
	end
	Common.emitter(
		att,
		MK.drops(el, { Rate = 40 * lod, Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(180, 180) })
	)
	Common.emitter(
		att,
		FR.embers(el, { Rate = 18 * lod, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.5, 0.9) })
	)
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.2)
	end
	core:SetAttribute("Lod", lod)
	return core
end

function LavaBolt.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	local core = entry.core
	local t = os.clock()
	-- it tumbles end over end as it flies (the crust's cracks turn through the light)
	MK.placeGlob(core, CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-t * 9, t * 2, 0), R)
	if t >= (entry.nextChip or 0) then
		entry.nextChip = t + 0.12 + math.random() * 0.06
		if (core:GetAttribute("Lod") or 1) >= 0.5 then -- a glowing chunk of crust breaks off and falls
			Mesh.play("EmberChunk", {
				cf = CFrame.new(pos + MK.randomUnit() * R) * Mesh.randomTurn(),
				scale = 0.35 + math.random() * 0.3,
				vel = dir * 12 + MK.randomUnit() * 6,
				gravity = 80,
				spin = MK.randomUnit() * 12,
				time = 0.7,
				hold = 0.6,
				color = entry.el.Secondary,
				colorTo = entry.el.Dark,
				alpha = { 0, 1 },
			})
		end
	end
end

function LavaBolt.stop(entry, _data)
	MK.dropGlob(entry.core, 1.5)
end

-- ===== impact and the molten puddle =====

function LavaBolt.late(entry, data)
	if data.victim and not (entry and entry.overlaid) then
		if entry then
			entry.overlaid = true
		end
		FR.overlay(data.victim, Common.element(data.spell).Primary, 0.45)
	end
end

function LavaBolt.impact(data, el, entry)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local spell = Common.Config.Spells.List[data.spell]
	-- reached the end of its range in mid-air (the server sends the back of the flight as the normal): it just
	-- breaks up in a spray of drops, no puddle
	local dir = entry and entry.dir
	local spent = not data.victim and dir and (normal + dir).Magnitude < 0.02
	if spent then
		local _, att = Common.anchor(CFrame.new(point), 1.5)
		Kit.starFlash(point, el.Secondary, 2.5, 2, { pop = false })
		Common.burst(
			att,
			Kit.budget.count(14, budget.lod),
			MK.drops(el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(6, 14) })
		)
		return
	end
	MK.splash(point, normal, if data.victim then 1.1 else 1, el, budget)
	Common.sound("OrbImpact", point)
	Common.sound("SplashCast", point)
	Common.shake(0.2, 0.18, point, 30)
	if data.victim then
		LavaBolt.late(entry or {}, data)
		MK.hit(point, el, data, 1.3)
	end
	-- the molten puddle (the server's Linger), on the ground under where it struck
	local l = spell and spell.Linger
	if l then
		local g, gn = FR.ground(point, 12)
		task.delay(0.08, function()
			MK.pool(g, gn, l.Radius, l.Duration, el, budget, { grow = 0.25 })
		end)
	end
end

-- ===== a struck body =====

function LavaBolt.hit(point: Vector3, el, data)
	MK.hit(point, el, data)
end

return LavaBolt
