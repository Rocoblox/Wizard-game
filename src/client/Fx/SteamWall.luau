-- Steam Wall look (Epic wave 1, Fire + Frost + Wall: "Wall that stops spells and players, made of Steam"; Burn,
-- Blind). Server: Forms/Wall.luau (WallUp, WallCrash; it slides forward, W-039, and crashes the instant it stops,
-- W-046) + Forms/MoltenSpill.luau (option Crash.Spill: the strip it crashes on stays a burning steam bank). Epic waves
-- brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Steam's palette and recipe (Fx/SteamKit.luau), its own shape: not
-- a cloud, a standing curtain of roaring steam blasted straight up out of a row of vents in the ground, a pressure
-- wall that walks forward and then collapses into a scalding fog.
-- Owner review lesson (Waterfall "invisible in parts"): steam over the whole face (locked to the wall so it moves and
-- falls with it), a second layer of roaring jets at the base and a heat glow inside; nothing is a pale glass sheet,
-- and nothing huge and bright rises at the caster (it rises Distance studs ahead).
-- Review 2026-12-10: it was a huge opaque white mass that hid every body for ~2 s. Steam must be see-through and
-- never hide players: the wall now reads through its hissing jets and the orange heat glowing inside it, with only
-- thin, small, short-lived vapour over the face (SK.vapour also thins everything to SK.OPACITY).
--
-- In plain words, phase by phase:
--   charge   (pose "SteamWall": a crouch, both palms pushed down at the ground, then flung up) the line where the
--            wall will rise cracks open: thin orange-glowing cracks, steam seeping and coughing out of five vents
--            faster and faster, droplets spat, a warm floor light growing.
--   rise     a star at the base, then the wall is there on frame one: a row of vents roaring white steam straight
--            up (jets at the base, a dense rolling curtain above them, billows rolling off the top), the heat
--            glowing orange deep inside its foot, a thin glowing vent line on the ground, droplets raining off its
--            face; a puff of steam blasted out to both sides.
--   advance  it walks forward, leaving a trail of steam hanging behind it and dark wet ground; anyone touching it
--            flashes the heat orange (once a second at most).
--   crash    the instant it stops it rears and falls forward: where it lands the steam slams down in three bursts,
--            rolls out over the strip, a short warm dim (0.12 s); then the spill: a low bank of scalding steam on the
--            strip for Crash.Spill.Time seconds (the white fog for whoever stands in it), then it lifts away.
--   hit      steam bursting off the body, which flashes the heat orange.
--
-- Interface: SteamWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- SteamWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local WallMove = require(script.Parent.WallMove)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SteamKit)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local SteamWall = {}

-- every body (never the caster) near a point flashes the heat orange (once a second at most per body)
local function overlayAround(center: Vector3, radius: number, caster: Instance?, el)
	for _, body in ipairs(Targets.all()) do
		local r = body ~= caster and Targets.root(body)
		if r and (r.Position - center).Magnitude <= radius then
			FR.overlay(body, el.Primary, 0.45)
		end
	end
end

-- ===== charge: the vents crack open where the wall will rise =====

function SteamWall.charge(data, windUp: number)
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
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	return SK.groundCharge(data, windUp, {
		points = function()
			local pts = {}
			for i = 1, 5 do
				table.insert(pts, (cf * CFrame.new(((i - 0.5) / 5 - 0.5) * w * 0.9, 0, 0)).Position)
			end
			return pts
		end,
		light = pos + Vector3.new(0, 0.5, 0),
		lightRange = w * 0.8,
		crack = 3,
	})
end

-- ===== the wall =====

function SteamWall.up(data)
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

	-- frame one: a star at the base
	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Light, 8, 2)

	-- the glowing vent line on the ground (a thin accent, not a neon slab)
	local vent = keep(
		Common.part({
			Size = Vector3.new(w, 0.12, 0.35),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.08, 0),
			Color = el.Light,
			Transparency = 0.2,
		}),
		true
	)
	Common.tween(vent, 0.6, { Color = el.Primary, Transparency = 0.35 })
	-- invisible holders for the particles (they lean, advance and fall with the wall)
	local foot = keep(Common.part({
		Size = Vector3.new(w * 0.95, 0.4, t * 0.6),
		CFrame = cf * CFrame.new(0, -h / 2 + 0.3, 0),
		Transparency = 1,
	}))
	local body = keep(Common.part({
		Size = Vector3.new(w * 0.92, h * 0.8, t * 0.5),
		CFrame = cf * CFrame.new(0, h * 0.05, 0),
		Transparency = 1,
	}))
	local top = keep(Common.part({
		Size = Vector3.new(w * 0.9, 0.5, t),
		CFrame = cf * CFrame.new(0, h / 2 - 0.3, 0),
		Transparency = 1,
	}))
	local front = keep(Common.part({
		Size = Vector3.new(w * 0.9, h * 0.7, 0.2),
		CFrame = cf * CFrame.new(0, 0, -t / 2 - 0.4),
		Transparency = 1,
	}))

	local rate = math.max(lod, 0.5)
	local list: { ParticleEmitter } = {}
	-- 1. roaring jets at the base: stretched streaks blasting straight up
	table.insert(
		list,
		Common.emitter(foot, {
			Shape = Enum.ParticleEmitterShape.Box,
			Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 2.5 }, { 1, 1.4 } }),
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.2,
			LightInfluence = 0.3,
			LockedToPart = true,
			Rate = w * 1.6 * rate,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(4, 4),
			Speed = NumberRange.new(h * 1.6, h * 2.2),
			Drag = 1.5,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.8 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 0.7, 0.7 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.45, 0.6),
		})
	)
	-- 2. thin vapour rolling over the whole face (so no part of the wall looks empty, but every body shows through)
	table.insert(
		list,
		Common.emitter(
			body,
			SK.vapour(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				LockedToPart = true,
				Rate = w * h * 0.07 * rate,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(15, 15),
				Speed = NumberRange.new(3, 6),
				Size = Common.nseq({ { 0, 1.4 }, { 0.5, 2.4 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.6 }, { 1, 1 } }),
				RotSpeed = NumberRange.new(-50, 50),
				Lifetime = NumberRange.new(0.5, 0.7),
			})
		)
	)
	-- 3. billows rolling off the top (not locked: they hang behind as it walks)
	table.insert(
		list,
		Common.emitter(
			top,
			SK.vapour(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = w * 0.3 * rate,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(25, 25),
				Speed = NumberRange.new(3, 6),
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
				RotSpeed = NumberRange.new(-30, 30),
				Lifetime = NumberRange.new(0.8, 1.1),
			})
		)
	)
	-- 4. the heat glowing orange deep in its foot
	local glow = Common.emitter(foot, {
		Shape = Enum.ParticleEmitterShape.Box,
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = w * 1.2,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(1, 3),
		Size = Common.nseq({ { 0, 2.5 }, { 1, 3.5 } }),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
		ZOffset = -1.5,
	})
	table.insert(list, glow)
	-- 4b. heat glowing orange up inside the wall: small soft embers of heat rising through the steam (the scalding read)
	table.insert(
		list,
		Common.emitter(body, {
			Shape = Enum.ParticleEmitterShape.Box,
			Texture = Common.Tex.Glow,
			LockedToPart = true,
			Rate = w * h * 0.04 * rate,
			Color = Common.seq(el.Light, el.Primary),
			LightEmission = 1,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(1, 3),
			Size = Common.nseq({ { 0, 1.2 }, { 0.5, 2.4 }, { 1, 1.6 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
			ZOffset = -1,
		})
	)
	-- 5. droplets raining off its face
	table.insert(
		list,
		Common.emitter(
			front,
			SK.droplets(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = w * 2 * lod,
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(20, 20),
				Speed = NumberRange.new(1, 4),
			})
		)
	)
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) > 0 then Common.light(body, el.Light, w * 0.9, 1.4) else nil

	-- the rise: a puff of steam blasted out to both sides, a cough of droplets
	local sideHolder = Common.anchor(cf * CFrame.new(0, -h / 2 + 1, 0), 2)
	sideHolder.Size = Vector3.new(w, 0.5, t + 1)
	Kit.flipBurst(
		sideHolder,
		"SmokeRoll",
		4,
		SK.vapour(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			SpreadAngle = Vector2.new(180, 10),
			Speed = NumberRange.new(12, 20),
			Drag = 4,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		}),
		{ budget = budget }
	)
	task.delay(0.035, function()
		Kit.sparks(basePos + Vector3.new(0, 1, 0), 20, {
			el = el,
			dir = Vector3.yAxis,
			spread = 50,
			speed = { 25, 45 },
			life = { 0.25, 0.45 },
			gravity = 60,
			size = 0.16,
			budget = budget,
		})
	end)
	Common.sound("WallUp", cf.Position)
	Common.sound("CloudCast", cf.Position)
	Common.shake(0.25, 0.25, basePos, 40)

	-- every frame: the heat breathing; wet ground behind it while it walks; bodies touching it flash
	local nextMark, nextTouch = 0, 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		if light then
			light.Brightness = 1.2 + math.sin(age * 7) * 0.25
		end
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.2
			local at = m.cf() * CFrame.new(0, -h / 2, t / 2 + 0.8) -- just behind it
			for _, x in ipairs({ -w * 0.3, w * 0.3 }) do
				local p = (at * CFrame.new(x + (math.random() - 0.5) * 2, 0, 0)).Position
				local gl = Ground.find(p + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
				if gl then
					Ground.scorch(gl.position, gl.normal, 3 + math.random(), 3, 0.6)
				end
			end
		end
		nextTouch -= dt
		if nextTouch <= 0 and not m.crashing then
			nextTouch = 0.2
			overlayAround(m.cf().Position, w / 2 + 2, data.caster, el)
		end
		if age > duration + 3 and not m.crashing then
			conn:Disconnect()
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
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			SteamWall.spill(d, el, parts, light, mine)
		end)
	end
	return state
end

-- ===== the crash and the spill =====

function SteamWall.spill(d, el, parts: { BasePart }, light: PointLight?, mine: boolean)
	local spell = Common.Config.Spells.List[d.spell] or {}
	local spillCfg = (spell.Crash and spell.Crash.Spill) or { Time = 3 }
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
	-- frame 1: the steam slams down in three bursts along the strip, a short warm dim
	for i = -1, 1 do
		local p = (zone * CFrame.new(i * zw * 0.32, 1, 0)).Position
		SK.pop(p, up, el, 4.5, cb)
	end
	Kit.stage({ from = mid, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
	overlayAround(mid, math.max(zw, zl) * 0.6, d.caster, el)
	Kit.floorLight(mid, el.Light, math.min(zw * 1.1, 18), 1.6, 1, { budget = cb })
	Common.sound("WallBreak", mid)
	Common.sound("CloudCast", mid)
	Common.shake(0.4, 0.3, mid, 45)
	-- +60 ms: the steam rolls out over the strip and forward
	task.delay(0.06, function()
		local holder = Common.anchor(zone * CFrame.new(0, 1, 0), 3)
		holder.Size = Vector3.new(zw, 1, zl)
		Kit.flipBurst(
			holder,
			"SmokeRoll",
			5,
			SK.vapour(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				SpreadAngle = Vector2.new(70, 20),
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(8, 14),
				Drag = 3,
				Acceleration = Vector3.new(0, 2, 0),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 3.5 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			}),
			{ budget = cb }
		)
	end)
	-- the spill: a low bank of scalding steam on the strip (the server's Crash.Spill burns whoever stands in it)
	local look = Ground.find(mid + up, up, 4)
	local floor = if look then look.position else mid
	local n = if look then look.normal else up
	local flat = CFrame.fromMatrix(floor + n * 0.08, zone.RightVector, n)
	SK.bank(el, floor, {
		cf = flat,
		width = zw,
		length = zl,
		height = 7,
		duration = spillCfg.Time or 3,
		budget = cb,
	})
end

function SteamWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== a struck body =====

function SteamWall.hit(point: Vector3, el, data)
	SK.hit(point, el, data)
end

return SteamWall
