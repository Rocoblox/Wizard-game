-- Splash look (Water alone, Form "Push", Look "Splash", Source "BothHands"; Phase C reel bar).
-- Drawn through Fx/Water.luau (init.luau's pushLook sends Splash there); own charge via Fx/Charge.luau (OWN).
--
-- In plain words, phase by phase:
--   charge   (0.3 s, pose: crouched low, both arms swung down and back, scooping) water is scooped up off the
--            ground: drops and thin streaks leap up off the floor into the hands, where a glossy ball of water
--            (deep-blue rim, clear body, white foam heart) churns and swells between the palms, a thin water ring
--            spinning round it; a dark wet patch spreads under the feet.
--   release  (arms heave up and forward) frame one: a white glint at the hands and a fan of water jets thrown
--            forward full size; +35 ms three glossy breaking-wave crests (WaterCrest) race out through the cone,
--            fanning apart, curling forward and sinking at the end, spray bursting off their lips (WaterSplash
--            flipbook) as they run; mist hangs behind, drops and streaks rain down out of the wave; a short cool
--            floor light under the hands.
--   tail     the ground the wave ran over goes dark and wet, foam rings dissolve where the crests collapse and
--            glassy puddles are left at the end of the cone, soaking away over ~3 s.
--   hit      a splash crown bursts up round the struck body, a splash flipbook and falling drops, and the body
--            flashes water blue (the hit message only has a point: the nearest body to it gets the overlay).
-- Cancelled charge: the ball collapses and splashes down at the feet.

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)

local Splash = {}

local function hands(char: Model, spellId: string): Vector3?
	return Common.castPoint(char, spellId)
end

-- ===== charge: water scooped up into both hands =====

function Splash.charge(data, windUp: number)
	return Water.orb(data, windUp, { r0 = 0.25, r1 = 1.1, wet = 5 })
end

-- ===== release: the wave =====

function Splash.cast(data)
	local _, spell = Common.element(data.spell)
	Common.afterCharge(data.caster, spell.WindUp, function()
		local p = hands(data.caster, data.spell)
		if not p then
			return
		end
		Splash.wave(p, data.dir, Common.element(data.spell), spell, data.caster)
	end)
end

function Splash.wave(origin: Vector3, dir: Vector3, el, spell, caster: Instance?)
	local range: number = spell.Range
	local cone: number = spell.ConeAngle
	local budget = Kit.budget.new(origin, Kit.isMine(caster, nil))
	local c = Water.colors(el)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	local look = CFrame.lookAt(origin, origin + flat)
	local g0 = Ground.find(origin, Vector3.yAxis, 8)
	local floorY = if g0 then g0.position.Y else origin.Y - 3

	-- frame one: the glint, a fan of jets thrown forward full size, the splash bursting out of the hands
	Water.glint(origin, el, 4, 2)
	Water.body(if Mesh.has("WaterFan") then "WaterFan" else "SplashCrown", {
		cf = Mesh.along(origin + flat * 0.6, flat, math.random() * 6),
		scale = Vector3.new(1.4, 1.7, 1.4),
		grow = Vector3.new(1.6, 1.9, 1.6),
		vel = flat * 14,
		drag = 4,
		time = 0.3,
		hold = 0.2,
		alpha = { 0, 1 },
	}, el)
	local _, fwd = Common.anchor(look, 1.5)
	Water.splash(fwd, 2, el, {
		EmissionDirection = Enum.NormalId.Front,
		Speed = NumberRange.new(10, 16),
		Drag = 5,
		Size = Common.nseq({ { 0, 3 }, { 1, 4.5 } }),
	}, budget)
	Kit.floorLight(origin, el.Light, 10, 1.2, 0.35, { budget = budget })
	Common.sound("SplashCast", origin)
	Common.shake(0.25, 0.2, origin, 30)

	-- +35 ms: three breaking crests racing out through the cone, fanning apart
	local yaws = { 0, -cone * 0.27, cone * 0.27 }
	for i, yaw in ipairs(yaws) do
		task.delay(0.035 + (i - 1) * 0.04, function()
			local d = (CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(Vector3.zero, flat)).LookVector
			local h = if i == 1 then 2.4 else 1.9
			local start = Vector3.new(origin.X, floorY + h * 0.45, origin.Z) + d * 2.2
			local crest = Water.body(if Mesh.has("WaterCrest") then "WaterCrest" else "WaveCrest", {
				cf = CFrame.lookAt(start, start + d) * Water.CREST_TURN,
				scale = Vector3.new(1.2, h / 1.55, 1.1),
				grow = Vector3.new(range * 0.13 / 1.2, 1.15, 1.3),
				vel = d * range * (if i == 1 then 2.2 else 2),
				drag = 2.4,
				gravity = 4,
				time = 0.62,
				hold = 0.45,
				alpha = { 0, 1 },
			}, el)
			if not crest then
				return
			end
			-- spray bursting off the lip as it runs, across its width
			local t, nextSpray = 0, 0
			local conn
			conn = RunService.Heartbeat:Connect(function(dt)
				t += dt
				if not crest.Parent or t > 0.48 then
					conn:Disconnect()
					-- where it collapses: a foam ring dissolving and a puddle soaking away
					local endPos = crest.Position
					local g = Ground.find(endPos + Vector3.yAxis * 2, Vector3.yAxis, 8)
					if g then
						Water.foamRing(g.position, g.normal, 1.5, crest.Size.X * 0.45, 0.9, el, 0.25)
						if i == 1 then
							Water.puddle(g.position, g.normal, 5, el, 3)
						end
					end
					return
				end
				nextSpray -= dt
				if nextSpray <= 0 then
					nextSpray = 0.07
					local across = d:Cross(Vector3.yAxis) * (math.random() - 0.5) * crest.Size.X * 0.8
					local top = crest.Position + across + Vector3.yAxis * crest.Size.Y * 0.3
					Water.splash(top, 1, el, {
						Size = Common.nseq({ { 0, 2.2 }, { 1, 3.4 } }),
						Lifetime = NumberRange.new(0.5, 0.6),
					}, budget)
				end
			end)
		end)
	end

	-- +80 ms: mist hanging behind, drops and streaks raining down out of the wave
	task.delay(0.08, function()
		Water.mist(fwd, 6, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(cone / 2, cone / 6),
			Speed = NumberRange.new(range * 1.1, range * 1.6),
			Drag = 3.5,
			Size = Common.nseq({ { 0, 2 }, { 1, 6 } }),
		}, budget)
		Water.drops(fwd, 50, el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(cone / 2, cone / 4),
			Speed = NumberRange.new(range * 1.1, range * 2),
			Drag = 1.6,
		}, budget)
		Water.dropMeshes(origin + flat, if budget.lod >= 1 then 4 else 1, el, flat + Vector3.yAxis * 0.4, 24)
	end)

	-- the ground the wave runs over goes dark and wet
	for i, k in ipairs({ 0.25, 0.5, 0.75 }) do
		task.delay(0.06 + i * 0.07, function()
			local g = Ground.find(origin + flat * range * k + Vector3.yAxis * 2, Vector3.yAxis, 8)
			if g then
				Water.wetGround(g.position, g.normal, 5 + k * 9, 3.2, el)
			end
		end)
	end
	-- low white water skimming the floor
	if g0 then
		local gp = g0.position + Vector3.yAxis * 0.4
		local _, gatt = Common.anchor(CFrame.lookAt(gp, gp + flat + Vector3.yAxis * 0.03), 3)
		Water.mist(gatt, 6, el, {
			Color = ColorSequence.new(c.foam),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(cone / 2, 4),
			Speed = NumberRange.new(range * 1.3, range * 1.9),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		}, budget)
	end
	Common.sound("GustCast", origin)
end

-- ===== a body that is hit =====

function Splash.hit(point: Vector3, el)
	local budget = Kit.budget.new(point, false)
	local g = Ground.find(point, Vector3.yAxis, 6)
	local foot = if g then g.position else point - Vector3.new(0, 2.5, 0)
	Water.glint(point, el, 2.5, 2)
	Water.crown(foot, Vector3.yAxis, 4.5, el, { time = 0.5, tall = 1.1 })
	Water.splash(point - Vector3.yAxis * 0.5, 1, el, { Size = NumberSequence.new(4.5) }, budget)
	Water.drops(point, 18, el, { SpreadAngle = Vector2.new(180, 180), Speed = NumberRange.new(8, 16) }, budget)
	if g then
		Water.wetGround(g.position, g.normal, 4, 2.5, el)
	end
	local near = Water.bodiesNear(point, 4)
	local best, bestD = nil, math.huge
	for _, b in ipairs(near) do
		local r = b:FindFirstChild("HumanoidRootPart") :: BasePart?
		local d = if r then (r.Position - point).Magnitude else math.huge
		if d < bestD then
			best, bestD = b, d
		end
	end
	Water.overlay(best, el)
end

return Splash
