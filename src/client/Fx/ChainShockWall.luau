-- Chain Shock Wall look (Epic wave 4, Lightning + Wall + Water: "wall that stops spells and players, made of Chain
-- Shock"; Shock, chains). Server: Forms/Wall.luau (WallUp; it slides forward, W-039, and the instant it stops, W-046,
-- it crashes forward as a wave, Crash.Reach) with option Conduct (Forms/Conduct.luau, Shape "fan": as it crashes its
-- current leaps out to several bodies at once that the wave did not reach, and from each on to one more). Epic
-- waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Chain Shock's palette and pieces (Fx/ChainShockKit.luau), its
-- own shape: a standing sheet of churning charged water (real water particles, dense all along its width, no glass
-- slab) with lightning running through it, that topples over like a wave and throws its current out in a fan.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShockWall": a crouch, both palms pressed down at the floor, then flung up) water wells up out
--            of the floor along the line where the wall will rise: a wet sheen, droplets leaping, arcs skittering.
--   rise     a star along its foot, a spray thrown up; on frame one the sheet of water stands: churning spray all
--            along it, water streaming down its face, droplets raining off its top, a soft aqua glow behind it, a
--            white foam line at its foot. Lightning runs through it: arcs flickering inside the sheet every frame
--            and now and then a long jagged channel right across it.
--   advance  it slides forward (WallMove) leaving a wet sheen behind it; anyone touching it is Shocked.
--   crash    the instant it stops it rears up and topples forward like a wave: a white flash along its foot, a long
--            splash crashing down over the strip in front, a foam ring, a jagged electric ring and forks racing
--            forward over the wet floor, a short world dim (0.12 s, world only), a puddle.
--   fan      (the new behaviour) out of the fallen wave the current leaps to several bodies at once (one bright
--            channel each, from the point of the wall nearest them), and from each on to one more, thinner.
--   hit      the body flashes aqua (once a second at most), current crawls over it, droplets.
--
-- Interface: charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own), arc
-- (SpellStep from Forms/Conduct), hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)
local WallMove = require(script.Parent.WallMove)
local CK = require(script.Parent.ChainShockKit)

local ChainShockWall = {}

-- ===== charge: water welling up along the wall's line =====

function ChainShockWall.charge(data, windUp: number)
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
	local center = CK.ground(root.Position + look * spell.Distance, 8)
	local side = look:Cross(Vector3.yAxis).Unit
	local w: number = spell.Width
	return CK.groundCharge(data, windUp, {
		points = function()
			local pts = {}
			for i = 1, 6 do
				local x = ((i - 0.5) / 6 - 0.5) * w
				table.insert(pts, center + side * x)
			end
			return pts
		end,
		light = center + Vector3.new(0, 0.5, 0),
		lightRange = w * 0.8,
		sheen = 5,
	})
end

-- ===== the wall of charged water =====

function ChainShockWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = math.max(budget.lod, 0.5)
	local up = cf.UpVector
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local parts: { BasePart } = {}
	local emitters: { ParticleEmitter } = {}
	local function keep(p: BasePart, onGround: boolean?): BasePart
		m.add(p, onGround)
		Common.cleanup(p, life)
		table.insert(parts, p)
		return p
	end
	local function add(e: ParticleEmitter): ParticleEmitter
		table.insert(emitters, e)
		return e
	end

	-- frame one: a star along the foot, spray thrown up
	Kit.starFlash(basePos + up * 1.5, el.Primary, 8, 3)
	for _, sx in ipairs({ -0.35, 0.35 }) do
		local p = (cf * CFrame.new(sx * w, -h / 2 + 1, 0)).Position
		Kit.starFlash(p, CK.WHITE, 4, 2, { pop = false })
		Water.splash(p, 1, el, { Size = Common.nseq({ { 0, 3 }, { 1, 4.5 } }) }, budget)
	end
	Common.sound("WallUp", basePos)
	Common.sound("SplashCast", basePos)
	Common.sound("ZapStrike", basePos)
	Common.shake(0.25, 0.2, basePos, 35)

	-- the sheet: churning spray all along it (dense enough to read as a wall everywhere)
	local sheet = keep(Common.part({
		Size = Vector3.new(w * 0.96, h * 0.9, 0.6),
		CFrame = cf * CFrame.new(0, -h * 0.03, 0),
		Transparency = 1,
	}))
	add(Common.emitter(
		sheet,
		Kit.flip("WaterSplash", {
			LockedToPart = true,
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.45,
			EmissionDirection = Enum.NormalId.Top,
			Rate = math.clamp(w * h * 0.45, 30, 70) * lod,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(2, 5),
			Size = Common.nseq({ { 0, 2.6 }, { 1, 3.8 } }),
			Transparency = Common.nseq({ { 0, 0.28 }, { 0.6, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.45),
			Rotation = NumberRange.new(-15, 15),
			RotSpeed = NumberRange.new(0),
		})
	))
	add(Common.emitter(sheet, { -- water streaming down its face
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		LockedToPart = true,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.4,
		LightInfluence = 0.4,
		EmissionDirection = Enum.NormalId.Bottom,
		Rate = math.clamp(w * 4, 30, 70) * lod,
		Speed = NumberRange.new(6, 12),
		Acceleration = Vector3.new(0, -30, 0),
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.07 } }),
		Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.4),
	}))
	add(Common.emitter(sheet, { -- a soft aqua glow behind it (reads in a dark arena; faint, no outline)
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = math.clamp(w * h * 0.03, 3, 8),
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 0.8,
		Size = Common.nseq({ { 0, 3 }, { 0.5, 4.5 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.35, 0.84 }, { 0.65, 0.86 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.8, 1.2),
		ZOffset = -1,
	}))
	-- droplets raining off its top edge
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
		Acceleration = Vector3.new(0, -CK.G, 0),
		Size = Common.nseq({ { 0, 0.24 }, { 1, 0.14 } }),
		Lifetime = NumberRange.new(0.6, 0.9),
	}))
	budget:take("emitters", #emitters)
	-- a thin white foam line on the ground at its foot
	local foam = keep(
		Common.part({
			Size = Vector3.new(w, 0.12, 1),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.07, 0),
			Color = el.Secondary,
			Material = Enum.Material.SmoothPlastic,
			Transparency = 0.4,
		}),
		true
	)
	local light = if budget.lod > 0.3 then Common.light(sheet, el.Light, math.max(w, h) * 0.8, 1.2) else nil

	-- lightning running through the sheet; a wet sheen left behind as it slides
	local nextArc, nextChannel, nextWet = 0, 0.15, 0
	Kit.every(function(_dt, t)
		if not sheet.Parent or m.crashing then
			return false
		end
		local v = m.vis()
		local function at(x: number, y: number): Vector3
			return (v * CFrame.new(x * w * 0.46, y * h * 0.44, 0)).Position
		end
		if t >= nextArc then
			nextArc = t + (if budget.lod >= 1 then 0.03 else 0.06)
			local x, y = math.random() * 2 - 1, math.random() * 2 - 1
			CK.spark(at(x, y), at(x + (math.random() - 0.5) * 0.5, y + (math.random() - 0.5) * 0.6), 0.06, 4)
		end
		if t >= nextChannel then -- a long jagged channel right across the sheet
			nextChannel = t + 0.3 + math.random() * 0.3
			local y0, y1 = math.random() * 1.6 - 0.8, math.random() * 1.6 - 0.8
			local s = if math.random() < 0.5 then 1 else -1
			Shock.bolt(at(-s, y0), at(s * 0.2, (y0 + y1) / 2), 0.35, 0.12, nil, el.Primary)
			Shock.bolt(at(s * 0.2, (y0 + y1) / 2), at(s, y1), 0.3, 0.12, nil, el.Primary)
			if light then
				light.Brightness = 2
				Common.tween(light, 0.15, { Brightness = 1.2 })
			end
		end
		if m.moving() and t >= nextWet then
			nextWet = t + 0.15
			local p = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, 1)
			Water.sheen(p.Position, Vector3.yAxis, 3 + math.random() * 2, 2.5, el)
		end
		return true
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		local fall = math.max(d.fall or 0.3, 0.15)
		-- it rears up and topples forward like a wave (the sheet's particles fall with it)
		m.crash(d, function()
			for _, e in ipairs(emitters) do
				e.Enabled = false
			end
			if light then
				Kit.fade(light, 0.3)
			end
			Kit.fade(foam, 0.4)
			for _, p in ipairs(parts) do
				if p ~= foam then
					Common.cleanup(p, 1.2)
				end
			end
			local zcf, zw, zl = WallMove.zone(d)
			local g = zcf.Position
			local n = zcf.UpVector
			local fwd = zcf.LookVector
			Kit.stage({ from = g, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
			Kit.floorLight(g, el.Light, math.max(zw, zl) * 1.3, 2, 0.7)
			-- a long splash crashing down over the strip, a white flash along its line
			local count = if budget.lod >= 1 then 6 elseif budget.lod >= 0.5 then 4 else 3
			local calls = {}
			for i = 1, count do
				local x = ((i - 0.5) / count - 0.5) * zw
				local p = (zcf * CFrame.new(x, 0, 0)).Position
				calls[i] = function()
					Water.splash(p + n * 1.2, 2, el, { Size = Common.nseq({ { 0, 3.4 }, { 1, 5 } }) })
					Water.drops(p + n, 6, el, { Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(60, 60) })
				end
			end
			Kit.spread(calls, 2)
			Kit.starFlash(g + n * 0.8, el.Primary, 7, 3)
			CK.ringOut(g, n, 1.5, math.max(zw, zl) * 0.6, 0.32, el)
			local forks = if budget.lod >= 0.5 then 4 else 2
			for i = 1, forks do
				local x = ((i - 0.5) / forks - 0.5) * zw
				local p = (zcf * CFrame.new(x, 0.2, 0)).Position
				Shock.fork(
					p,
					p + fwd * zl * (0.6 + math.random() * 0.4) + CK.randomUnit() * 1.2,
					0.24,
					CK.ARC,
					0,
					0.14,
					true
				)
			end
			Water.puddle(g, n, zw * 0.45, el, 3)
			Shock.burn(g, n, zw * 0.35, el, { life = 3 })
			Common.sound("WallBreak", g)
			Common.sound("SplashCast", g)
			Common.sound("ZapStrike", g)
			Common.shake(if mine then 0.45 else 0.2, 0.3, g, 45)
		end)
		Common.sound("ZapCharge", (d.cframe or m.cf()).Position)
		task.delay(fall + 2, function()
			for _, p in ipairs(parts) do
				if p.Parent then
					p:Destroy()
				end
			end
		end)
	end
	return state
end

-- ===== the crash (server "WallCrash") =====

function ChainShockWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
		return
	end
	-- no wall drawn here (joined late): just the wave landing
	local el = Common.element(data.spell)
	task.delay(data.fall or 0.3, function()
		local zcf = WallMove.zone(data)
		Water.splash(zcf.Position + zcf.UpVector, 3, el, { Size = Common.nseq({ { 0, 3.4 }, { 1, 5 } }) })
		Shock.spark(zcf.Position + zcf.UpVector, 2, 2, el.Primary)
	end)
end

-- ===== the fan of arcs (SpellStep "arc", kind "fan") =====

function ChainShockWall.arc(data)
	local el = Common.element(data.spell)
	local first = (data.n or 1) == 1
	local a, b, budget = CK.arc(data, {
		width = if first then 0.9 else 0.55,
		time = if first then 0.28 else 0.2,
		splash = if first then 1.1 else 0.8,
	})
	if not a or not b or not budget then
		return
	end
	if first then -- where it leaves the fallen wave: a splash and a star on the water
		Water.splash(a + Vector3.new(0, 0.5, 0), 1, el, { Size = NumberSequence.new(2.6) }, budget)
		Shock.spark(a, 1.6, 2, el.Primary)
		Kit.floorLight(b, el.Light, 10, 1.3, 0.35, { budget = budget })
	end
end

-- ===== a struck body =====

function ChainShockWall.hit(point: Vector3, el, data)
	CK.hit(point, el, data)
end

return ChainShockWall
