-- Steam look (Rare, Fire + Frost: "a hot cloud that hides players inside and burns a little", Wizard Combo
-- Spells §4). Server: Forms/Cloud.luau with Steam's options (Vision = false, Tick = Burn). Phase C/E look rules.
--
-- In plain words, phase by phase:
--   charge   both palms in front of the chest: fire catches in the right palm, frost mist pours off the left, and
--            where they meet a knot of scalding steam swells (an orange heat glow inside white vapour), hissing
--            jets spitting sideways, condensation specks, a warm floor light growing.
--   release  a star flash between the hands; the knot of steam is hurled on a low arc to the spot, shedding a
--            white vapour trail with hot sparks in it.
--   burst    a hard star and a white-hot flash, a thin ring of steam snapping out over the ground, a rolling wall
--            of white vapour bursting to the cloud's full size on frame one, scalding droplets spraying out, a
--            wet dark patch on the ground.
--   linger   for the cloud's Duration: a dense churning dome of white steam with an orange heat glow deep inside
--            it, vents hissing jets of steam out of the wet ground, droplets condensing; anyone inside sees only
--            a white fog on their own screen (that is how it "hides players inside"). Then it thins and lifts.
--   hit      scalding steam bursts off the struck body, which flashes the heat orange (at most once a second).
--
-- Interface: Steam.charge(data, windUp) (Fx/Charge.luau OWN), Steam.cast(data) (Fx/init.luau CloudCast),
-- Steam.hit(point, el, data) (BodyHit).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)

local Steam = {}

local ELEMENTS = Common.Config.Spells.Elements
local FIRE = ELEMENTS.Fire
local FROST = ELEMENTS.Frost
local WET = Color3.fromRGB(22, 26, 30) -- the soaked ground

-- white vapour (lit a little by the world, glowing a little by itself)
local function vapour(el, props)
	local p = FR.smoke(el.Secondary, {
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.12,
		LightInfluence = 0.35,
		Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 0.7, 0.5 }, { 1, 1 } }),
	})
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

-- ===== charge: fire in one palm, frost in the other, steam where they meet =====

function Steam.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local mid0 = Common.castPoint(char, data.spell)
	if not mid0 then
		return nil
	end
	local lod = Kit.budget.lod(mid0, Kit.isMine(char, nil))
	local t0 = os.clock()
	local done = false

	-- the knot: a small orange heat core (Neon) inside the vapour
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.15,
		CFrame = CFrame.new(mid0),
		Color = el.Primary,
		Transparency = 0.2,
	})
	local att = Instance.new("Attachment")
	att.Parent = heart
	local rAtt = Instance.new("Attachment") -- right palm: fire
	rAtt.Parent = heart
	local lAtt = Instance.new("Attachment") -- left palm: frost
	lAtt.Parent = heart

	local knot = Common.emitter(
		att,
		vapour(el, {
			LockedToPart = true,
			Rate = 30,
			Size = Common.nseq({ { 0, 0.6 }, { 1, 1.4 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-120, 120),
			Lifetime = NumberRange.new(0.35, 0.5),
		})
	)
	local glow = Common.emitter(att, {
		Texture = Common.Tex.Glow,
		LockedToPart = true,
		Rate = 14,
		Color = Common.seq(el.Light, el.Primary),
		Size = NumberSequence.new(1.2),
		Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.12, 0.16),
		ZOffset = -0.3,
	})
	Common.emitter( -- fire in the right palm
		rAtt,
		FR.flame({
			Color = Common.seq(FIRE.Secondary, FIRE.Primary),
			Rate = 22,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 0.5 }, { 1, 0.1 } }),
			Lifetime = NumberRange.new(0.2, 0.3),
			LightEmission = 0.4,
		})
	)
	Common.emitter( -- frost mist off the left palm
		lAtt,
		Kit.flip("FrostMist", {
			Color = Common.seq(FROST.Secondary, FROST.Primary),
			Rate = 16,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -2, 0),
			Size = Common.nseq({ { 0, 0.4 }, { 1, 1.1 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	-- hissing jets: thin fast vapour streaks spat sideways out of the knot
	local jets = Common.emitter(att, {
		Texture = Common.Tex.SmokeSim or Common.Tex.Smoke,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.2 }, { 1, 1.4 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 0.2,
		LightInfluence = 0.3,
		Rate = 10 * lod,
		Speed = NumberRange.new(8, 14),
		Drag = 6,
		SpreadAngle = Vector2.new(180, 40),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.7 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.2, 0.3),
	})
	-- condensation: tiny cold specks drawn into the knot
	local specks = Common.emitter(att, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(FROST.Core, el.Secondary),
		LightEmission = 1,
		Rate = 24 * lod,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.02 } }),
		Speed = NumberRange.new(-6, -4),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2),
		LockedToPart = true,
	})
	specks.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(mid0, el.Light, 1.4, 2, { pop = false, streak = false })
	local light = Kit.floorLight(mid0, el.Light, 10, 1.6, 0.4, { grow = windUp })
	Common.sound("CloudCast", heart)

	Kit.every(function()
		if done or not char.Parent then
			return false
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local mid = Common.castPoint(char, data.spell)
		if not mid then
			return true
		end
		heart.CFrame = CFrame.new(mid)
		heart.Size = Vector3.one * (0.15 + 0.35 * e)
		knot.Size = Common.nseq({ { 0, 0.6 + 1.2 * e }, { 1, 1.4 + 1.8 * e } })
		glow.Size = NumberSequence.new(1.2 + 2 * e)
		knot.Rate = 30 + 40 * e
		jets.Rate = (6 + 30 * k) * lod
		local rp = FR.palm(char, data.spell, 0.25)
		local lp = FR.leftPalm(char, 0.25)
		rAtt.WorldPosition = rp or (mid + Vector3.new(0.6, 0, 0))
		lAtt.WorldPosition = lp or (mid - Vector3.new(0.6, 0, 0))
		return true
	end)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		local p = heart.Position
		for _, d in ipairs(heart:GetDescendants()) do
			if d:IsA("ParticleEmitter") then
				d.Enabled = false
				if d == knot or d == glow or d == specks then
					d:Clear()
				end
			end
		end
		heart.Transparency = 1
		Common.cleanup(heart, 1)
		if cancelled then
			Kit.popLight(light, true)
			Kit.flipBurst(
				p,
				"SmokeRoll",
				4,
				vapour(el, {
					Speed = NumberRange.new(1, 3),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 0.8 }, { 1, 2.6 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	return handle
end

-- ===== the white fog on the screen of whoever is inside (only this computer's player) =====

local fogFrame: Frame? = nil
local fogClouds: { { point: Vector3, radius: number, height: number, untilT: number } } = {}

local function fog(): Frame?
	if fogFrame and fogFrame.Parent then
		return fogFrame
	end
	local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not pg then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "SteamFog"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromRGB(226, 224, 220)
	f.BackgroundTransparency = 1
	f.Parent = gui
	local g = Instance.new("UIGradient") -- thicker at the edges, a little clearer in the middle
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.5, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	g.Parent = f
	gui.Parent = pg
	fogFrame = f
	return f
end

local fogConn: RBXScriptConnection? = nil
local function watchFog()
	if fogConn then
		return
	end
	local level = 1 -- current BackgroundTransparency
	fogConn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local char = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local inside = false
		for i = #fogClouds, 1, -1 do
			local c = fogClouds[i]
			if now > c.untilT then
				table.remove(fogClouds, i)
			elseif root then
				local o = root.Position - c.point
				if Vector3.new(o.X, 0, o.Z).Magnitude <= c.radius and o.Y > -3 and o.Y < c.height then
					inside = true
				end
			end
		end
		local target = if inside then 0.22 else 1
		level += (target - level) * math.min(dt * (if inside then 5 else 3), 1)
		local f = fog()
		if f then
			f.BackgroundTransparency = level
		end
		if #fogClouds == 0 and level > 0.98 then
			if f then
				f.BackgroundTransparency = 1
			end
			if fogConn then
				fogConn:Disconnect()
				fogConn = nil
			end
		end
	end)
end

-- (Epic Steam Orb) the same white fog for this computer's player while inside another steam cloud
function Steam.fogZone(point: Vector3, radius: number, height: number, duration: number)
	table.insert(fogClouds, { point = point, radius = radius, height = height, untilT = os.clock() + duration })
	watchFog()
end

-- ===== release, flight and burst =====

function Steam.cast(data)
	local el, spell = Common.element(data.spell)
	local caster: Model = data.caster
	local point: Vector3 = data.point
	local from = Common.castPoint(caster, data.spell) or (point + Vector3.new(0, 4, 0))
	local travel: number = spell.Travel or 0.35
	local radius: number = spell.Radius or 12
	local height: number = spell.Height or 12
	local duration: number = spell.Duration or 5
	local mine = Kit.isMine(caster, nil)
	local budget = Kit.budget.new(point, mine)

	-- release at the hands
	Kit.starFlash(from, el.Light, 4, 2)
	Kit.sparks(from, 14, {
		el = el,
		dir = (point - from).Unit,
		spread = 30,
		speed = { 30, 60 },
		life = { 0.1, 0.2 },
		budget = budget,
	})
	Common.sound("CloudCast", from)

	-- the knot of steam flying on a low arc
	local ball, batt = Common.anchor(CFrame.new(from), travel + 1.5)
	Common.emitter(
		batt,
		vapour(el, {
			Rate = 70,
			Size = Common.nseq({ { 0, 1.6 }, { 1, 3.2 } }),
			Speed = NumberRange.new(0.3, 1),
			RotSpeed = NumberRange.new(-90, 90),
			Lifetime = NumberRange.new(0.3, 0.45),
		})
	)
	Common.emitter(batt, {
		Texture = Common.Tex.Glow,
		Rate = 20,
		Color = Common.seq(el.Light, el.Primary),
		Size = NumberSequence.new(3),
		Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
		ZOffset = -0.5,
		LockedToPart = true,
	})
	Common.emitter(
		batt,
		FR.streaks(Common.seq(el.Core, el.Primary), {
			Rate = 40 * budget.lod,
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(180, 180),
			Drag = 3,
			Acceleration = Vector3.new(0, -20, 0),
			Lifetime = NumberRange.new(0.2, 0.4),
		})
	)
	local t0 = os.clock()
	local target = point + Vector3.new(0, 2.5, 0)
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(travel, 0.05), 0, 1)
		local pos = from:Lerp(target, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)
		ball.CFrame = CFrame.new(pos)
		if k >= 1 then
			for _, d in ipairs(ball:GetDescendants()) do
				if d:IsA("ParticleEmitter") then
					d.Enabled = false
				end
			end
			return false
		end
		return true
	end)

	task.delay(travel, function()
		Steam.burst(data, el, spell, point, radius, height, duration, budget)
	end)
end

function Steam.burst(_data, el, _spell, point: Vector3, radius: number, height: number, duration: number, budget)
	local ground, normal = FR.ground(point, 6)
	local center = ground + normal * 2.5
	local _, att = Common.anchor(CFrame.lookAt(center, center + normal), 3)

	-- frame 1: the scald goes off
	Kit.starFlash(center, el.Light, 10, 3)
	Kit.starFlash(center, el.Core, 6, 2, { streak = false })
	Kit.flipBurst(
		att,
		"SmokeRoll",
		14,
		vapour(el, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(90, 90),
			Speed = NumberRange.new(radius * 1.2, radius * 1.8),
			Drag = 3,
			Size = Common.nseq({ { 0, 7 }, { 0.5, 11 }, { 1, 14 } }),
			Transparency = Common.nseq({ { 0, 0.15 }, { 0.6, 0.35 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.9, 1.3),
			RotSpeed = NumberRange.new(-40, 40),
		}),
		{ budget = budget }
	)
	if budget:take("emitters", 1) > 0 then -- the hot heart of the burst (painted glow)
		Common.burst(att, 2, {
			Texture = Common.Tex.Glow,
			Color = Common.seq(el.Core, el.Primary),
			Brightness = 1.4,
			Size = Common.nseq({ { 0, 7 }, { 1, 10 } }),
			Transparency = Common.nseq({ { 0, 0.25 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.25),
			ZOffset = 0.5,
		})
	end
	local light = Kit.floorLight(ground, el.Light, math.min(radius * 1.4, 20), 1.8, duration + 0.6, { budget = budget })
	Common.sound("FlashBurst", center)
	Common.shake(0.2, 0.2, center, 30)

	-- +35 ms: scalding droplets spray out; +60 ms: a thin ring of steam races over the ground
	task.delay(0.035, function()
		Kit.sparks(center, 34, {
			el = el,
			dir = normal,
			spread = 85,
			speed = { 30, 60 },
			life = { 0.2, 0.45 },
			gravity = 60,
			size = 0.18,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(ground + normal * 0.2, normal),
			scale = Vector3.new(radius * 0.25, 4, radius * 0.25),
			grow = Vector3.new(4.2, 0.15, 4.2),
			time = 0.35,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0.1, 1 },
		})
		Mesh.play("FoamRing", {
			cf = Mesh.up(ground + normal * 0.15, normal, math.random() * 6),
			scale = Vector3.new(radius * 0.35, 1, radius * 0.35),
			grow = Vector3.new(2.6, 0.5, 2.6),
			time = 0.6,
			hold = 0.2,
			color = el.Secondary,
			material = Enum.Material.SmoothPlastic,
			alpha = { 0.35, 1 },
		})
	end)

	-- the wet ground (dark, a little shiny) stays while the cloud stands
	Mesh.play("Puddle", {
		cf = Mesh.up(ground + normal * 0.06, normal, math.random() * 6),
		scale = Vector3.new(radius * 0.8, 0.4, radius * 0.8),
		time = duration + 1.5,
		hold = 0.8,
		color = WET,
		material = Enum.Material.SmoothPlastic,
		reflect = 0.25,
		alpha = { 0.25, 1 },
	})

	-- the cloud: a dome of churning white vapour (emitters fill the box of an invisible part), a hot glow deep
	-- inside, and vents hissing out of the wet ground
	local box = Common.part({
		Size = Vector3.new(radius * 1.5, height * 0.75, radius * 1.5),
		CFrame = CFrame.new(ground + Vector3.new(0, height * 0.4, 0)),
		Transparency = 1,
	})
	Common.cleanup(box, duration + 4)
	local churn = Common.emitter(
		box,
		vapour(el, {
			Rate = 13 * math.max(budget.lod, 0.5),
			Size = Common.nseq({ { 0, 8 }, { 0.5, 12 }, { 1, 15 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.25 }, { 0.75, 0.35 }, { 1, 1 } }),
			Speed = NumberRange.new(0.5, 2),
			Acceleration = Vector3.new(0, 1.2, 0),
			RotSpeed = NumberRange.new(-25, 25),
			Lifetime = NumberRange.new(2.2, 3),
		})
	)
	local heat = Common.emitter(box, {
		Texture = Common.Tex.Glow,
		Rate = 5,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 5 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1, 1.4),
		ZOffset = -2,
	})
	local drops = Common.emitter(box, {
		Texture = Common.Tex.Specs,
		Rate = 18 * budget.lod,
		Color = Common.seq(el.Core, FROST.Secondary),
		LightEmission = 0.7,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.06 } }),
		Speed = NumberRange.new(0, 1),
		Acceleration = Vector3.new(0, -14, 0),
		Lifetime = NumberRange.new(0.6, 1),
	})

	-- vents: every ~0.35 s a jet of steam hisses up out of the wet ground somewhere in the cloud
	local tEnd = os.clock() + duration
	task.spawn(function()
		while os.clock() < tEnd - 0.3 do
			local a = math.random() * math.pi * 2
			local d = math.sqrt(math.random()) * radius * 0.85
			local p = ground + Vector3.new(math.cos(a) * d, 0.3, math.sin(a) * d)
			Kit.flipBurst(
				p,
				"SmokeRoll",
				3,
				vapour(el, {
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(8, 8),
					Speed = NumberRange.new(10, 16),
					Drag = 2,
					Size = Common.nseq({ { 0, 0.6 }, { 1, 3.5 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}),
				{ lod = budget.lod }
			)
			task.wait(0.3 + math.random() * 0.15)
		end
	end)

	-- this computer's player inside it sees white fog
	table.insert(fogClouds, { point = ground, radius = radius, height = height, untilT = tEnd })
	watchFog()

	-- the end: the cloud thins and lifts away
	task.delay(duration, function()
		churn.Enabled = false
		heat.Enabled = false
		drops.Enabled = false
		Kit.flipBurst(
			ground + Vector3.new(0, height * 0.5, 0),
			"SmokeRoll",
			6,
			vapour(el, {
				Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(180, 180),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 9 }, { 1, 15 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(1.4, 2),
			}),
			{ lod = budget.lod }
		)
		if light then
			Kit.fade(light, 0.5)
		end
	end)
end

-- ===== a body hit by the scald when the cloud bursts (the re-burns while inside are Burn status only) =====

function Steam.hit(point: Vector3, el, data)
	local budget = Kit.budget.new(point, false)
	Kit.starFlash(point, el.Light, 2.4, 2, { pop = false })
	Kit.flipBurst(
		point,
		"SmokeRoll",
		3,
		vapour(el, {
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.4 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		}),
		{ budget = budget }
	)
	Kit.sparks(point, 8, { el = el, speed = { 14, 28 }, gravity = 40, life = { 0.15, 0.3 }, budget = budget })
	FR.overlay(data and data.victim, el.Primary)
end

return Steam
