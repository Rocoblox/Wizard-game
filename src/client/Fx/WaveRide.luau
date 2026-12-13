-- Wave Ride look (Water + Dash, W-038): the caster surfs forward on a rushing wave that surges up out of the
-- ground. A curling breaking wave (kit mesh SurfWave, open at the back) rises under their feet and carries them;
-- white water and spray peel off its lip, droplets rain down behind, and a wet foamy trail is left on the
-- ground. At the stop the wave crashes forward and splashes out, leaving the ground soaked (the scorch decal
-- tinted dark blue-grey). Water doesn't glow: clear glass body with white foam inside (Mesh.water).
--
-- Phase C (reel bar, 2026-12-10) added:
--   charge   (0.2 s, Fx/Charge.luau OWN; pose: crouched low, arms back) water wells up round the feet: a wet
--            sheen spreads, drops and thin streaks spurt up, a thin foam ring spreads on the ground.
--   surge    a 2-frame white glint at the feet, a glossy splash crown (WaterCrown) instead of the plain one, no
--            ground crack (water does not break stone), a short cool floor light.
--   ride     the waves are three-layer water bodies (deep-blue rim, clear glass, white foam core); spray is the
--            WaterSplash flipbook (full size on frame one; SprayBurst with flipbooks off); every body the wave
--            rolls through (within HitRadius) flashes water blue once.
--   stop     the crash is a glossy breaking crest (WaterCrest) and a water crown, a foam ring and streak drops.
--   wet      the ground it rode over keeps a faint glossy wet sheen (Water.sheen), never a dark patch.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local WaveRide = {}

local TURN = CFrame.Angles(0, math.pi, 0) -- SurfWave's curl points along its -LookVector; turn it to face forward

-- fix 2026-12-10: a glossy wet sheen, not a dark decal (the dark patch read as a hole in the floor)
local function wetMark(pos: Vector3, normal: Vector3, size: number, life: number)
	Water.sheen(pos, normal, size, life, Water.EL)
end

-- the spray sheet: the WaterSplash flipbook (falls back to SprayBurst with flipbooks off); a little tilt only
local function sprayTex(el, props)
	local c = Water.colors(el)
	local p = Kit.flip("WaterSplash", {
		Color = ColorSequence.new(c.foam, c.foam:Lerp(el.Secondary, 0.5)),
		LightEmission = 0.2,
		LightInfluence = 0.55,
		Rotation = NumberRange.new(-15, 15),
		RotSpeed = NumberRange.new(0),
	})
	for k, v in pairs(props) do
		if p[k] == nil or (k ~= "Texture" and k ~= "Rotation" and k ~= "RotSpeed" and k ~= "Color") then
			p[k] = v
		end
	end
	return p
end

local function spray(parent: Instance, count: number, el, props)
	local base = {
		Texture = Common.Tex.SprayBurst,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.1,
		LightInfluence = 0.8,
		Size = Common.nseq({ { 0, 1.2 }, { 1, 3.2 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(10, 20),
		Drag = 3,
		Acceleration = Vector3.new(0, -25, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, sprayTex(el, base))
end

local function droplets(parent: Instance, count: number, el, props)
	local base = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.15,
		LightInfluence = 0.8,
		Size = Common.nseq({ { 0, 0.25 }, { 1, 0.12 } }),
		Speed = NumberRange.new(12, 24),
		Lifetime = NumberRange.new(0.5, 0.9),
		SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 1,
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return Common.burst(parent, count, base)
end

function WaveRide.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local dir: Vector3 = data.dir
	local look = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if look then look.position else root.Position - Vector3.new(0, 3, 0)
	local footDrop = root.Position.Y - feet.Y -- keep the wave's base on the ground while the body flies

	-- 1. the surge: water bursts up out of the ground under the feet
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	if look then
		wetMark(look.position, look.normal, 6, 3)
	end
	Water.glint(feet + Vector3.yAxis * 1.2, el, 4, 2)
	Water.crown(feet, Vector3.yAxis, 5, el, { time = 0.45, tall = 1.2 })
	Kit.floorLight(feet, el.Light, 9, 1, spell.DashTime + 0.25, { budget = budget })
	Mesh.play("ThinRing", {
		cf = Mesh.up(feet + Vector3.new(0, 0.12, 0), Vector3.yAxis),
		scale = Vector3.new(0.8, 2, 0.8),
		grow = Vector3.new(5.5, 1, 5.5),
		time = 0.4,
		hold = 0,
		color = el.Core,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.35, 1 },
	})
	local _, upAtt = Common.anchor(CFrame.lookAt(feet, feet + Vector3.yAxis), 2.5)
	spray(upAtt, 10, el, { SpreadAngle = Vector2.new(35, 35), EmissionDirection = Enum.NormalId.Front })
	droplets(upAtt, 18, el, { SpreadAngle = Vector2.new(45, 45), EmissionDirection = Enum.NormalId.Front })
	Common.sound("SplashCast", root)
	Common.sound("DashCast", root)

	-- 2. the ride: the curling wave carries the caster, rising out of the ground and following them
	local t0 = os.clock()
	local life = spell.DashTime + 0.12
	local function waveFrame(back: number, sink: number)
		return function(): CFrame?
			if not root.Parent then
				return nil
			end
			local k = math.clamp((os.clock() - t0) / 0.12, 0, 1) -- surges up out of the ground over 0.12 s
			local base = root.Position - Vector3.new(0, footDrop, 0) - dir * back
			local y = (1 - k) * -2.6 - sink
			return CFrame.lookAt(base, base + dir) * CFrame.new(0, 1.3 + y, 0) * TURN
		end
	end
	Water.body("SurfWave", {
		follow = waveFrame(0.4, 0),
		scale = Vector3.new(2.2, 2.4, 2.1),
		time = life,
		hold = 0.75,
		alpha = { 0.05, 1 },
	}, el)
	Water.body("SurfWave", { -- a second, lower swell behind it: the body of the wave
		follow = waveFrame(2.6, 0.5),
		scale = Vector3.new(2.6, 1.7, 2.4),
		time = life,
		hold = 0.7,
		alpha = { 0.2, 1 },
	}, el)

	-- white water peeling off the lip, droplets raining down behind, foam on the ground
	local lip = Instance.new("Attachment")
	lip.Position = Vector3.new(0, 1.2, -1.2)
	lip.Parent = root
	local back = Instance.new("Attachment")
	back.Position = Vector3.new(0, -1.5, 1.6)
	back.Parent = root
	local foamLip = Common.emitter(
		lip,
		sprayTex(el, {
			Rate = 45,
			Color = Common.seq(el.Core),
			LightEmission = 0.1,
			LightInfluence = 0.8,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.3, 0.5),
			Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(50, 30),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -30, 0),
			Rotation = NumberRange.new(0, 360),
			Shape = Enum.ParticleEmitterShape.Box,
		})
	)
	local rain = Common.emitter(lip, {
		Texture = Common.Tex.Specs,
		Rate = 80,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.15,
		LightInfluence = 0.8,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.1 } }),
		Lifetime = NumberRange.new(0.45, 0.8),
		Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Back,
		Acceleration = Vector3.new(0, -70, 0),
	})
	local wake = Common.emitter(
		back,
		sprayTex(el, {
			Rate = 40,
			Color = Common.seq(el.Core, el.Secondary:Lerp(el.Core, 0.5)),
			LightEmission = 0.05,
			LightInfluence = 0.9,
			Size = Common.nseq({ { 0, 1.4 }, { 1, 3.4 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(70, 20),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -8, 0),
		})
	)

	local nextWet, nextSpray = 0, 0
	local hitSeen: { [Model]: boolean } = {}
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		nextWet -= dt
		nextSpray -= dt
		if t < spell.DashTime and root.Parent then
			-- every body the wave rolls through flashes water blue once (the server decides the hit)
			for _, body in ipairs(Water.bodiesNear(root.Position, (spell.HitRadius or 4) + 1, char)) do
				if not hitSeen[body] then
					hitSeen[body] = true
					Water.overlay(body, el)
				end
			end
			if nextWet <= 0 then -- the wet, foamy trail on the ground
				nextWet = 0.045
				local g = Ground.find(root.Position - dir * 1.5, Vector3.yAxis, 7)
				if g then
					wetMark(g.position, g.normal, 3 + math.random() * 2, 2.5)
				end
			end
			if nextSpray <= 0 then -- sheets of spray thrown off both sides of the wave
				nextSpray = 0.07
				local side = root.CFrame.RightVector
				for s = -1, 1, 2 do
					local p = root.Position - Vector3.new(0, footDrop - 0.6, 0) + side * s * 2.4
					local _, att =
						Common.anchor(CFrame.lookAt(p, p + side * s + Vector3.new(0, 0.9, 0) - dir * 0.6), 1.2)
					spray(att, 2, el, {
						SpreadAngle = Vector2.new(20, 20),
						EmissionDirection = Enum.NormalId.Front,
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
						Lifetime = NumberRange.new(0.35, 0.55),
					})
					droplets(att, 3, el, { SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Front })
				end
			end
		end
		if t >= spell.DashTime then
			conn:Disconnect()
			foamLip.Enabled = false
			rain.Enabled = false
			wake.Enabled = false
			task.delay(1, function()
				lip:Destroy()
				back:Destroy()
			end)
			if not root.Parent then
				return
			end
			-- 3. the stop: the wave crashes forward and splashes out, the ground left soaked
			local g = Ground.find(root.Position + dir * 1.5, Vector3.yAxis, 7)
			local p = if g then g.position else root.Position - Vector3.new(0, footDrop, 0) + dir * 1.5
			if g then
				wetMark(g.position, g.normal, 8, 3.5)
			end
			Water.glint(p + Vector3.yAxis * 1.5, el, 5, 2)
			local crest = if Mesh.has("WaterCrest") then "WaterCrest" else "WaveCrest"
			Water.body(crest, {
				cf = CFrame.lookAt(p - dir * 0.5, p + dir)
					* (if crest == "WaterCrest" then Water.CREST_TURN else CFrame.identity),
				scale = if crest == "WaterCrest" then Vector3.new(1.8, 2.2, 1.6) else Vector3.new(4.5, 3, 2.4),
				grow = Vector3.new(1.6, 0.35, 1.5),
				vel = dir * 14,
				drag = 3,
				time = 0.5,
				hold = 0.2,
				alpha = { 0.1, 1 },
			}, el)
			Water.crown(p + dir * 1.5, Vector3.yAxis, 5.5, el, { time = 0.55, tall = 1.3 })
			Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "ThinRing", {
				cf = Mesh.up(p + Vector3.new(0, 0.12, 0), Vector3.yAxis),
				scale = Vector3.new(1, 2, 1),
				grow = Vector3.new(7, 1, 7),
				time = 0.45,
				hold = 0,
				color = el.Core,
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.4, 1 },
			})
			local _, att =
				Common.anchor(CFrame.lookAt(p + Vector3.new(0, 0.5, 0), p + dir + Vector3.new(0, 1.2, 0)), 2.5)
			spray(att, 14, el, {
				SpreadAngle = Vector2.new(55, 40),
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(14, 26),
			})
			droplets(att, 30, el, {
				SpreadAngle = Vector2.new(70, 60),
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(16, 30),
			})
			if g then
				Water.sheen(g.position + dir * 1.5, g.normal, 5, 3, el)
			end
			Water.dropMeshes(p + Vector3.yAxis, if budget.lod >= 1 then 3 else 1, el, (dir + Vector3.yAxis).Unit, 18)
			Common.sound("SplashCast", p)
			Common.shake(0.3, 0.22, p, 30)
		end
	end)
end

-- ===== charge: water welling up round the feet =====

function WaveRide.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local c = Water.colors(el)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local g = Ground.find(root.Position, Vector3.yAxis, 6)
	local feet = if g then g.position else root.Position - Vector3.new(0, 3, 0)
	local normal = if g then g.normal else Vector3.yAxis
	Water.sheen(feet, normal, 4.5, windUp + 1.5, el)
	Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "ThinRing", {
		cf = Mesh.up(feet + normal * 0.06, normal),
		scale = Vector3.new(0.6, 1, 0.6),
		grow = Vector3.new(3.2, 1, 3.2),
		time = windUp + 0.25,
		hold = 0.6,
		color = c.foam,
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.35, 1 },
	})
	local pad = Common.part({
		Size = Vector3.new(3.5, 3.5, 0.2),
		CFrame = CFrame.lookAt(feet + normal * 0.2, feet + normal * 2),
		Transparency = 1,
	})
	Common.cleanup(pad, windUp + 1)
	local spurt = Common.emitter(pad, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.4 }, { 1, 1.6 } }),
		Color = Common.seq(c.foam, el.Secondary),
		LightEmission = 0.35,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, 0.11 }, { 1, 0.06 } }),
		Rate = 70 * lod,
		Speed = NumberRange.new(5, 10),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 25),
		Acceleration = Vector3.new(0, -45, 0),
		Lifetime = NumberRange.new(0.25, 0.4),
	})
	local done = false
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			spurt.Enabled = false
			if cancelled then
				Common.sound("CastFizzle", feet)
			end
		end,
	}
end

return WaveRide
