-- Geyser Wall look (Epic wave 2, Fire + Water + Wall: "wall that stops spells and players, made of Geyser"; Launch,
-- Burn). Server: Forms/Wall.luau (WallUp, then WallCrash with Crash.Burst: the instant it stops, W-046, every vent
-- erupts at once). Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Geyser's palette and recipe
-- (Fx/GeyserKit.luau), its own shape: not a waterfall pouring down (Waterfall), a curtain of boiling water roaring UP
-- out of a row of vents in the ground, built from real water particles (the spray rises, hangs and rains back), dense
-- enough to read as a wall all along its width, with thin steam off its top.
--
-- In plain words, phase by phase:
--   charge   (pose "GeyserWall": a crouch, both palms pressed down at the ground, then flung up) along the line
--            where the wall will rise the ground boils: wet sheen, thin orange cracks, bubbles, water spitting up.
--   rise     a hard star along the base; on frame one the curtain stands: a row of geyser jets roaring up to the
--            wall's height, a churning sheet of spray between them so there are no gaps, white foam glowing up
--            their middles, droplets raining off the top edge, thin steam (see-through) drifting off it, the heat
--            glowing orange at the vents, a white foam line on the ground, a cool light.
--   advance  it slides forward (WallMove), leaving a wet, foaming strip behind it; anyone it runs into is soaked
--            and flashes hot-water blue.
--   crash    (the new behaviour, Crash.Burst) the instant it stops the jets choke off (Crash.Fall s: the water in
--            the air falls back), then EVERY vent erupts at once as a tall geyser: stars along the line, a foam ring
--            racing out to the burst's reach, a short world dim, water raining down, the ground soaked with cooling
--            orange cracks. Bodies within the reach are launched.
--   hit      scalding water and steam off the body; it flashes hot-water blue (once a second).
--
-- Interface: GeyserWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- GeyserWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Water = require(script.Parent.Water)
local WallMove = require(script.Parent.WallMove)
local GK = require(script.Parent.GeyserKit)

local GeyserWall = {}

-- ===== charge: the ground boils along the wall's line =====

function GeyserWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local side = look:Cross(Vector3.yAxis).Unit
	local w: number = spell.Width
	return GK.groundCharge(data, windUp, {
		points = function()
			local pts = {}
			local n = 5
			for i = 1, n do
				local x = ((i - 0.5) / n - 0.5) * w
				table.insert(pts, center + side * x - Vector3.new(0, 3, 0))
			end
			return pts
		end,
		light = center - Vector3.new(0, 2.5, 0),
		lightRange = w * 0.8,
		crack = 2,
	})
end

-- ===== the curtain =====

function GeyserWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local up = cf.UpVector
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local parts: { BasePart } = {}
	local emitters: { ParticleEmitter } = {}
	local function keep(p: BasePart): BasePart
		m.add(p, true)
		Common.cleanup(p, life)
		table.insert(parts, p)
		return p
	end
	local function add(e: ParticleEmitter): ParticleEmitter
		table.insert(emitters, e)
		return e
	end

	-- frame one: stars along the base, the sound of it bursting up
	Kit.starFlash(basePos + up * 1.5, el.Core, 9, 3)
	for _, sx in ipairs({ -0.35, 0.35 }) do
		Kit.starFlash((cf * CFrame.new(sx * w, -h / 2 + 1.2, 0)).Position, el.Secondary, 5, 2, { pop = false })
	end
	Common.sound("WallUp", basePos)
	Common.sound("PillarRise", basePos)
	Common.sound("SplashCast", basePos)
	Common.shake(0.25, 0.2, basePos, 35)

	-- the row of vents: each a geyser jet thrown up to the wall's height (water particles against gravity)
	local speed = GK.v0(h * 1.05)
	local rise = speed / GK.G
	local vents = math.clamp(math.floor(w / 2.4), 4, 7)
	local pitch = w / vents
	for i = 1, vents do
		local x = ((i - 0.5) / vents - 0.5) * w
		local vent = keep(Common.part({
			Size = Vector3.new(pitch * 0.7, 0.2, 0.8),
			CFrame = cf * CFrame.new(x, -h / 2 + 0.3, 0),
			Transparency = 1,
		}))
		add(Common.emitter(
			vent,
			GK.waterStreak(el, {
				LockedToPart = true,
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				Rate = 26 * math.max(lod, 0.5),
				SpreadAngle = Vector2.new(3, 3),
				Speed = NumberRange.new(speed * 0.8, speed),
				Thick = 0.2,
				Lifetime = NumberRange.new(rise * 1.1, rise * 1.5),
			})
		))
		if i % 2 == 1 or lod >= 1 then
			add(Common.emitter(
				vent,
				GK.foamGlow(el, {
					LockedToPart = true,
					EmissionDirection = Enum.NormalId.Top,
					Rate = 12,
					SpreadAngle = Vector2.new(2, 2),
					Speed = NumberRange.new(speed * 0.85, speed),
					Size = Common.nseq({ { 0, 1.6 }, { 1, 2.4 } }),
					Lifetime = NumberRange.new(rise * 0.9, rise * 1.05),
				})
			))
			add(Common.emitter(vent, GK.heatGlow({ LockedToPart = true, Rate = 8, Size = NumberSequence.new(2.4) })))
		end
	end
	-- the churning sheet of spray between the jets (so the wall reads solid all along its width)
	local sheet = keep(Common.part({
		Size = Vector3.new(w * 0.95, h * 0.85, 0.6),
		CFrame = cf * CFrame.new(0, -h * 0.05, 0),
		Transparency = 1,
	}))
	add(Common.emitter(
		sheet,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.25,
			LightInfluence = 0.45,
			EmissionDirection = Enum.NormalId.Top,
			Rate = math.clamp(w * h * 0.35, 20, 55) * math.max(lod, 0.5),
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, 2.4 }, { 1, 3.6 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 0.6, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			Rotation = NumberRange.new(-15, 15),
			RotSpeed = NumberRange.new(0),
		})
	))
	add(Common.emitter(sheet, { -- a soft water-blue glow behind it (reads in a dark arena; faint, no outline)
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = math.clamp(w * h * 0.03, 3, 8),
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 3 }, { 0.5, 4.5 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.35, 0.85 }, { 0.65, 0.87 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
		ZOffset = -1,
	}))
	-- droplets raining off the top edge, thin steam drifting off it
	local top = keep(Common.part({
		Size = Vector3.new(w, 0.3, 0.6),
		CFrame = cf * CFrame.new(0, h / 2, 0),
		Transparency = 1,
	}))
	add(Common.emitter(top, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.5,
		LightInfluence = 0.4,
		Rate = 40 * lod,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(50, 50),
		Speed = NumberRange.new(3, 8),
		Acceleration = Vector3.new(0, -GK.G, 0),
		Size = Common.nseq({ { 0, 0.24 }, { 1, 0.14 } }),
		Lifetime = NumberRange.new(0.6, 0.9),
	}))
	if lod > 0.3 then
		add(Common.emitter(
			top,
			GK.steam(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = math.clamp(w * 0.4, 3, 6),
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(1.5, 3),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Lifetime = NumberRange.new(1.1, 1.5),
			})
		))
	end
	budget:take("emitters", #emitters)
	-- a thin white foam line on the ground at its foot
	local foam = keep(Common.part({
		Size = Vector3.new(w, 0.12, 1),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.07, 0),
		Color = el.Secondary,
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.35,
	}))
	local light = if lod > 0.3 then Common.light(sheet, el.Light, math.max(w, h) * 0.8, 1.2) else nil

	-- as it slides: a wet, foaming strip left behind it
	local nextWet = 0
	Kit.every(function()
		if not foam.Parent or m.crashing then
			return false
		end
		if m.moving() and os.clock() >= nextWet then
			nextWet = os.clock() + 0.15
			local at = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 1)
			Water.sheen(at.Position, Vector3.yAxis, 3 + math.random() * 2, 2.5, el)
		end
		return true
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall = math.max(d.fall or 0.25, 0.1)
		local burst: number = d.burst or math.max(w, h)
		local final: CFrame = d.cframe or m.cf()
		m.stop()
		-- the jets choke off: what is in the air falls back
		for _, e in ipairs(emitters) do
			e.Enabled = false
		end
		if light then
			Kit.fade(light, fall)
		end
		Kit.fade(foam, fall + 0.3)
		Common.sound("PillarWarn", final.Position)
		task.delay(fall, function()
			for _, p in ipairs(parts) do
				if p ~= foam then
					Common.cleanup(p, 1.5)
				end
			end
			-- every vent erupts at once
			local g = Ground.find(final.Position, Vector3.yAxis, h)
			local gp = if g then g.position else (final * CFrame.new(0, -h / 2, 0)).Position
			local gn = if g then g.normal else Vector3.yAxis
			Kit.stage({ from = gp, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
			local calls = {}
			for i = 1, vents do
				local x = ((i - 0.5) / vents - 0.5) * w
				local p = (final * CFrame.new(x, -h / 2, 0)).Position
				local look = Ground.find(p + Vector3.new(0, 3, 0), Vector3.yAxis, 8)
				local vp = if look then look.position else p
				calls[i] = function()
					GK.spout(vp, gn, el, h * 1.5, Kit.budget.new(vp, mine), { width = 2.4, steam = i % 2 == 0 })
				end
			end
			Kit.spread(calls, 3)
			Water.foamRing(gp, gn, 2, burst, 0.55, el, 0.12)
			Water.puddle(gp, gn, w * 0.6, el, 3)
			Kit.groundMark("magma", gp, gn, w * 0.35, {
				color = GK.HEAT.Primary,
				core = GK.HEAT.Core,
				dark = GK.WET,
				coolTime = 1.8,
			})
			Kit.floorLight(gp, el.Light, burst * 1.4, 2, 0.8)
			Common.sound("WallBreak", gp)
			Common.sound("PillarRise", gp)
			Common.shake(if mine then 0.5 else 0.2, 0.3, gp, 45)
		end)
	end
	return state
end

-- ===== the crash (server "WallCrash") =====

function GeyserWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
		return
	end
	-- no wall drawn here (joined late): just the eruption
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	task.delay(data.fall or 0.25, function()
		local p = (cf * CFrame.new(0, -size.Y / 2, 0)).Position
		GK.column(p, Vector3.yAxis, el, { height = size.Y * 1.5, width = 3, time = 0.4 })
	end)
end

-- ===== a struck body =====

function GeyserWall.hit(point: Vector3, el, data)
	GK.hit(point, el, data)
end

return GeyserWall
