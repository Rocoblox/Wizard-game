-- Blizzard Wall look (Epic wave 3, Frost + Wall + Wind: "Wall that stops spells and players, made of Blizzard";
-- Strong Slow). Server: Forms/Wall.luau (WallUp, WallCrash; it slides forward, W-039, and collapses the instant it
-- stops, W-046) + Forms/MoltenSpill.luau (option Crash.Spill with Effect StrongSlow: where it collapses the snow lies
-- as a deep drift that keeps slowing whoever wades through it). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own shape: not a
-- sheet of ice, a standing wall of gale: driving snow whipped up out of a frosted line in the ground and torn
-- sideways across its face, wind ribbons running along it. It reads through its streaks and ribbons, never as a
-- white slab: every body behind it shows through (lesson from Steam Wall's review). It rises Distance studs ahead,
-- so nothing big rises at the caster.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardWall": a crouch, both palms pushed down, then flung up) snow swirls in low over the line
--            where the wall will rise, wind ribbons circling, frost on the floor.
--   rise     a white star at the base, then the wall is there on frame one: a frosted line on the ground, driven
--            snow whipped straight up out of it, more snow torn sideways across its face, flakes, a thin pale mist low
--            down, wind ribbons running along its top; a cold light.
--   advance  it walks forward combing wind lines into the floor behind it; anyone touching it flashes ice blue.
--   crash    the instant it stops it rears and falls forward: where it lands the snow slams down in three gusts and
--            a short dim (0.12 s); then the drift: low rounded banks of real snow (Snow material) lie on the strip
--            for Crash.Spill.Time s with snow skimming off their tops in the wind, then they sink away.
--   hit      the body flashes ice blue (once a second), snow bursts off it, a crescent of wind past it.
--
-- Interface: BlizzardWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- BlizzardWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local WallMove = require(script.Parent.WallMove)
local Wind = require(script.Parent.Wind)
local BK = require(script.Parent.BlizzardKit)

local BlizzardWall = {}

-- ===== charge: snow swirling in over the line =====

function BlizzardWall.charge(data, windUp: number)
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
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	return BK.groundCharge(data, windUp, {
		center = function()
			return pos
		end,
		radius = spell.Width * 0.4,
		light = spell.Width * 0.8,
	})
end

-- ===== the wall =====

function BlizzardWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local life = duration + 6
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(cf.Position, mine)
	local lod = budget.lod
	local basePos = (cf * CFrame.new(0, -h / 2, 0)).Position
	local parts: { BasePart } = {}
	local function keep(p: BasePart, onGround: boolean?): BasePart
		m.add(p, onGround)
		Common.cleanup(p, life)
		table.insert(parts, p)
		return p
	end

	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Core, 7, 2, { pop = false })
	-- the frosted line on the ground (a thin pale accent, not a neon slab)
	keep(
		Common.part({
			Size = Vector3.new(w, 0.1, 0.5),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.06, 0),
			Color = el.Secondary,
			Material = Enum.Material.Snow,
			Transparency = 0.2,
		}),
		true
	)
	-- invisible holders for the particles (they lean, advance and fall with the wall)
	local foot = keep(Common.part({
		Size = Vector3.new(w * 0.95, 0.4, t * 0.6),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.3, 0),
		Transparency = 1,
	}))
	local body = keep(Common.part({
		Size = Vector3.new(w * 0.92, h * 0.85, t * 0.6),
		CFrame = cf * CFrame.new(0, 0, 0),
		Transparency = 1,
	}))
	local leftEdge = keep(Common.part({ -- snow torn sideways across the face comes from one end
		Size = Vector3.new(0.4, h * 0.85, t),
		CFrame = cf * CFrame.new(-w / 2, 0, 0) * CFrame.Angles(0, -math.pi / 2, 0),
		Transparency = 1,
	}))
	local rate = math.max(lod, 0.45)
	local list: { ParticleEmitter } = {}
	-- 1. driven snow whipped straight up out of the line
	table.insert(
		list,
		Common.emitter(
			foot,
			BK.snow(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Speed = NumberRange.new(h * 2, h * 2.8),
				Drag = 1,
				Acceleration = Vector3.zero,
				Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
				Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
				Lifetime = NumberRange.new(0.35, 0.45),
				Rate = w * 9 * rate,
				LockedToPart = true,
			})
		)
	)
	-- 2. snow torn sideways across the face (the gale running along the wall)
	table.insert(
		list,
		Common.emitter(
			leftEdge,
			BK.snow(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(6, 14),
				Speed = NumberRange.new(w * 2.2, w * 3),
				Drag = 0.5,
				Acceleration = Vector3.new(0, 2, 0),
				Lifetime = NumberRange.new(0.4, 0.5),
				Rate = h * 9 * rate,
				LockedToPart = true,
			})
		)
	)
	-- 3. flakes hanging over the whole face (so no part of the wall looks empty)
	table.insert(
		list,
		Common.emitter(
			body,
			BK.flakes(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = w * h * 0.5 * rate,
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.5, 0.8),
				LockedToPart = true,
			})
		)
	)
	-- 4. a thin pale mist low down (see-through)
	if lod >= 0.5 then
		table.insert(
			list,
			Common.emitter(
				foot,
				BK.mist(el, {
					Shape = Enum.ParticleEmitterShape.Box,
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 1.5 }, { 1, 3 } }),
					Speed = NumberRange.new(2, 4),
					Rate = w * 0.6,
					Lifetime = NumberRange.new(0.6, 0.9),
				})
			)
		)
	end
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) > 0 then Common.light(body, el.Light, w * 0.8, 1.2) else nil
	-- wind ribbons running along the top and the foot
	local ribbons = { Wind.vortex({ n = 3, color = el.Primary, life = life }) }

	Common.sound("WallUp", cf.Position)
	Common.sound("GustCast", cf.Position)
	Common.shake(0.25, 0.25, basePos, 40)

	local nextComb, nextTouch = 0, 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		local now = m.vis()
		-- ribbons racing along the wall: a flat, long orbit centred on it
		ribbons[1].update(now.Position, w * 0.5, 7, h * 0.8, 0)
		if light then
			light.Brightness = 1 + math.sin(age * 6) * 0.2
		end
		nextComb -= dt
		if m.moving() and nextComb <= 0 and lod >= 0.5 then
			nextComb = 0.2
			local at = m.cf() * CFrame.new((math.random() - 0.5) * w * 0.8, -h / 2, t / 2 + 1.5)
			Wind.streaks(at.Position, m.look, 1, 4, { life = 0.8, spread = 0.5 })
		end
		nextTouch -= dt
		if nextTouch <= 0 and not m.crashing then
			nextTouch = 0.2
			BK.overlayNear(m.cf().Position, w / 2 + 2, data.caster)
		end
		if age > duration + 3 and not m.crashing then
			conn:Disconnect()
			ribbons[1].stop()
		end
	end)

	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		m.crash(d, function()
			conn:Disconnect()
			ribbons[1].stop()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			BlizzardWall.drift(d, el, parts, light, mine)
		end)
	end
	return state
end

-- ===== the crash and the drift =====

function BlizzardWall.drift(d, el, parts: { BasePart }, light: PointLight?, mine: boolean)
	local spell = Common.Config.Spells.List[d.spell] or {}
	local spillCfg = (spell.Crash and spell.Crash.Spill) or { Time = 3.5 }
	local time: number = spillCfg.Time or 3.5
	local zone, zw, zl = WallMove.zone(d)
	local cb = Kit.budget.new(zone.Position, mine)
	local up = zone.UpVector
	local mid = zone.Position
	for _, p in ipairs(parts) do
		if p.Parent then
			Kit.fade(p, 0.15, { thin = "Y" })
		end
	end
	if light then
		Kit.fade(light, 0.3)
	end
	-- frame 1: the snow slams down in three gusts along the strip, a short cold dim
	for i = -1, 1 do
		local p = (zone * CFrame.new(i * zw * 0.32, 1, 0)).Position
		BK.gust(p, (zone.LookVector * -1 + up * 0.3).Unit, el, 1.4, cb)
		BK.gust(p, (zone.RightVector * (if i >= 0 then 1 else -1) + up * 0.2).Unit, el, 1, cb)
	end
	Kit.starFlash(mid + up, el.Core, 6, 2, { pop = false })
	Kit.stage({ from = mid, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	BK.overlayNear(mid, math.max(zw, zl) * 0.6, d.caster)
	Kit.floorLight(mid, el.Light, math.min(zw * 1.1, 18), 1.5, 1, { budget = cb })
	Kit.groundMark("frost", mid, up, math.max(zw, zl) * 1.1, { el = el, life = time + 1 })
	Common.sound("WallBreak", mid)
	Common.sound("GustCast", mid)
	Common.shake(0.4, 0.3, mid, 45)

	-- the drift: low rounded banks of real snow on the strip, rising in quickly and sinking away at the end
	local banks: { BasePart } = {}
	local count = if cb.lod >= 1 then 6 elseif cb.lod >= 0.5 then 4 else 3
	for i = 1, count do
		local x = ((i - 0.5) / count - 0.5) * zw * 0.95 + (math.random() - 0.5) * 1.2
		local z = (math.random() - 0.5) * zl * 0.5
		local p0 = (zone * CFrame.new(x, 0, z)).Position
		local g = Ground.find(p0 + up * 2, up, 5)
		local at = if g then g.position else p0
		local n = if g then g.normal else up
		local sx = zw / count * (1.4 + math.random() * 0.5)
		local sz = zl * (0.55 + math.random() * 0.35)
		local sy = 2 + math.random() * 1.2 -- half sunk in the floor: knee-high, never a wall that hides bodies
		local bank = Common.part({
			Size = Vector3.new(sx, 0.2, sz),
			CFrame = CFrame.fromMatrix(at, zone.RightVector, n) * CFrame.Angles(0, (math.random() - 0.5) * 0.5, 0),
			Color = el.Secondary:Lerp(el.Primary, math.random() * 0.25),
			Material = Enum.Material.Snow,
			Transparency = 0,
		})
		local round = Instance.new("SpecialMesh") -- a flattened dome (a Ball part can't be squashed)
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = bank
		Common.tween(bank, 0.2, { Size = Vector3.new(sx, sy, sz) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Common.cleanup(bank, time + 1)
		table.insert(banks, bank)
	end
	-- snow skimming off the drift in the wind, and the floor combed round it
	local holder = Common.anchor(zone * CFrame.new(0, 1.2, 0), time + 1)
	holder.Size = Vector3.new(zw, 0.5, zl)
	local skim = Common.emitter(
		holder,
		BK.snow(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Right,
			SpreadAngle = Vector2.new(10, 25),
			Speed = NumberRange.new(10, 18),
			Drag = 1,
			Acceleration = Vector3.new(0, -1, 0),
			Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
			Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = zw * 3 * math.max(cb.lod, 0.4),
		})
	)
	local flakes = Common.emitter(
		holder,
		BK.flakes(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = zw * 1.5 * math.max(cb.lod, 0.4),
			Speed = NumberRange.new(1, 3),
		})
	)
	cb:take("emitters", 2)
	task.delay(time - 0.6, function()
		skim.Enabled = false
		flakes.Enabled = false
		for _, b in ipairs(banks) do
			if b.Parent then
				local s = b.Size
				Common.tween(b, 0.6, { Size = Vector3.new(s.X * 0.9, 0.15, s.Z * 0.9), Transparency = 0.6 })
			end
		end
	end)
	task.delay(time, function()
		for _, b in ipairs(banks) do
			if b.Parent then
				b:Destroy()
			end
		end
	end)
	-- people wading through it flash ice blue (once a second; the server slows them)
	local untilT = os.clock() + time
	Kit.every(function()
		if os.clock() > untilT then
			return false
		end
		for _, body in ipairs(Wind.victims(mid, math.max(zw, zl) * 0.55, d.caster)) do
			BK.overlay(body)
		end
		return true
	end)
end

function BlizzardWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== a struck body =====

function BlizzardWall.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardWall
