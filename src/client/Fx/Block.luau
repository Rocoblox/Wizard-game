-- Block look (W-031, W-032; Phase C rebuild to the reel look): a timed deflect, Source "BothHands". Pressing F
-- throws a wave of wind forward; it flies for Block.Duration seconds and then breaks up.
--   release  a 2-frame star at the palms, a compressed-air shock cone and a thin ring snapping off the hands,
--            streak sparks thrown forward, dust kicked back off the floor at the feet.
--   wave     a curved sheet of air (white edge line, pale body: trails) with layered razor crescents of air
--            riding its front and grey wind crescents peeling off it, spiral ribbons and a spinning vortex in
--            the middle; leaves and dust swept along under it.
--   end      the wave breaks into thinning crescents and a soft puff of dust.
--   deflect  a hard 3-frame star, blades of air thrown back at the attacker, a ring of thinning crescents, streak
--            sparks, a short floor light, the blocker flashing white-teal for a moment, and "DEFLECTED!".

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Gust = require(script.Parent.Gust)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)

local Block = {}

local RADIUS = 4 -- studs; how curved the crescent is
local HALF_ANGLE = math.rad(60) -- crescent spans 120 degrees
local POINTS = 9
local PLAIN = Enum.Material.SmoothPlastic
local HEIGHT = 1.8 -- half height of the wave

local function startOf(data, root: BasePart, spellCfg): (Vector3, Vector3)
	local dir = data.dir
	if not dir then
		local look = root.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z).Unit
	end
	local origin = data.origin or (root.Position + Vector3.new(0, 0.5, 0) + dir * spellCfg.WaveStart)
	return origin, dir
end

-- The opening push at the hands: star, shock cone, thin ring and streaks thrown forward.
local function push(cf: CFrame, el, budget)
	local p, dir = cf.Position, cf.LookVector
	Wind.peak(p, 3.2, 2, budget)
	Wind.cone(p + dir * 0.5, dir, { size = 4.5, time = 0.16, alpha = 0.35, speed = 20, white = true })
	Wind.ring(Mesh.up(p + dir * 1.2, dir, 0), 0.8, 3.6, 0.22, Color3.new(1, 1, 1), 0.15)
	local _, att = Common.anchor(cf, 1)
	Kit.sparks(att, 18, {
		color = el.Secondary,
		dir = dir,
		spread = 40,
		speed = { 35, 60 },
		life = { 0.1, 0.22 },
		size = 0.14,
		budget = budget,
	})
end

function Block.up(data)
	local char = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local el, spellCfg = Common.element(data.spell)
	local origin, dir = startOf(data, root, spellCfg)
	local duration = data.duration or spellCfg.Duration
	local speed = spellCfg.WaveSpeed

	local budget = Kit.budget.new(origin, Kit.isMine(char, nil))
	local hands = Common.castPoint(char, data.spell) or (origin - dir * 1.5)
	push(CFrame.lookAt(hands, hands + dir), el, budget)
	local ground = Kit.findGround(root.Position, Vector3.yAxis, 6)
	local dustColor = Wind.dustColor(root.Position)
	if ground then -- the feet brace: dust kicked back off the floor
		local gp = ground.position + Vector3.new(0, 0.5, 0)
		local _, gatt = Common.anchor(CFrame.lookAt(gp, gp - dir + Vector3.new(0, 0.15, 0)), 2)
		Wind.dust(gatt, 5, dustColor, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(60, 10),
			Speed = NumberRange.new(8, 14),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4.5 } }),
		}, { budget = budget })
	end
	Common.sound("BlockUp", origin)

	-- the wave: a holder flying forward with a crescent of trails (they draw a curved sheet of
	-- wind behind it), a spinning vortex in the middle and air streaming off the edges
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.lookAt(origin, origin + dir) })
	local trails = {}
	for i = 0, POINTS - 1 do
		local a = -HALF_ANGLE + 2 * HALF_ANGLE * i / (POINTS - 1)
		local x, z = math.sin(a) * RADIUS, RADIUS - math.cos(a) * RADIUS
		local edge = 1 - math.abs(a) / HALF_ANGLE -- 1 in the middle, 0 at the tips
		local h = HEIGHT * (0.45 + 0.55 * edge)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(x, h, z)
		a0.Parent = holder
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(x, -h, z)
		a1.Parent = holder
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.22
		trail.LightEmission = 0.6
		trail.LightInfluence = 0.4
		trail.Color = Common.seq(el.Core, el.Secondary)
		trail.Transparency = Common.nseq({ { 0, 0.3 + 0.3 * (1 - edge) }, { 1, 1 } })
		trail.Parent = holder
		table.insert(trails, trail)
		-- a bright thin edge line along the front of the crescent
		local e0 = Instance.new("Attachment")
		e0.Position = Vector3.new(x, h, z)
		e0.Parent = holder
		local e1 = Instance.new("Attachment")
		e1.Position = Vector3.new(x, h - 0.12, z)
		e1.Parent = holder
		local edgeTrail = Instance.new("Trail")
		edgeTrail.Attachment0 = e0
		edgeTrail.Attachment1 = e1
		edgeTrail.Lifetime = 0.1
		edgeTrail.LightEmission = 1
		edgeTrail.Color = Common.seq(el.Core)
		edgeTrail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
		edgeTrail.Parent = holder
		table.insert(trails, edgeTrail)
	end
	local att = Instance.new("Attachment")
	att.Parent = holder
	local swirl = Common.emitter(att, {
		Texture = Common.Tex.Vortex,
		Rate = 30,
		Color = Common.seq(el.Secondary, el.Primary),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(0, 0),
		Speed = NumberRange.new(0.5),
		Size = Common.nseq({ { 0, 3 }, { 1, 6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(600, 800),
		LockedToPart = true,
	})
	local stream = Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.8 }, { 1, 2.8 } }),
		Rate = 70,
		Color = Common.seq(el.Core, el.Secondary),
		Size = Common.nseq({ { 0, 0.2 }, { 1, 0.05 } }),
		Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } }),
		Speed = NumberRange.new(30, 45),
		Drag = 4,
		Lifetime = NumberRange.new(0.15, 0.25),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(70, 30),
	})

	-- 3D: the wave itself, a tall curved sheet of air (WindWisp stretched up): a grey dust skin behind, a pale
	-- body and a white front edge, swelling to full size in a few frames and thinning away at the end
	local sheets = {}
	if Mesh.has("WindWisp") then
		for _, spec in ipairs({
			{ el.Dark:Lerp(Wind.DUST, 0.4), PLAIN, 0.55, 1.08, 0.6 },
			{ Wind.AIR, PLAIN, 0.25, 1, 0 },
			{ Color3.new(1, 1, 1), Enum.Material.Neon, 0.45, 0.94, -0.35 },
		}) do
			local part = Mesh.clone("WindWisp", { Material = spec[2], Color = spec[1], Transparency = spec[3] })
			if part then
				table.insert(sheets, { part = part, a0 = spec[3], scale = spec[4], back = spec[5] })
			end
		end
	end
	local dustSheet = Common.emitter(
		att,
		Kit.flip("DustBurst", { -- dust swept along under the wave
			Color = ColorSequence.new(dustColor),
			LightEmission = 0,
			LightInfluence = 0.3,
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(4, 8),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(60, 20),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 24 * budget.lod,
		})
	)

	-- layered razor crescents of air riding the wave's front, grey crescents peeling off it (below)
	local blades = math.max(1, math.floor(duration / 0.09))
	for i = 0, blades - 1 do
		task.delay(i * 0.09, function()
			if not holder.Parent then
				return
			end
			local cf = holder.CFrame * CFrame.new(0, (i % 3 - 1) * 1.1, -RADIUS * 0.2)
			Wind.blades(cf * CFrame.Angles(0, 0, (i % 3 - 1) * 0.12), {
				size = RADIUS * 2.2,
				time = 0.16,
				speed = speed,
				drag = 0,
				alpha = if i % 3 == 1 then 0.1 else 0.3,
			})
		end)
	end

	local t, nextRibbon = 0, 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		t += dt
		local pos = origin + dir * speed * math.min(t, duration)
		holder.CFrame = CFrame.lookAt(pos, pos + dir)
		-- the sheet: its arc's front at the holder, full height, swelling in and thinning at the end
		local grow = math.min(t / 0.06, 1)
		local thin = math.clamp((duration - t) / 0.15, 0.05, 1)
		for _, sh in ipairs(sheets) do
			local w = RADIUS * 2 * sh.scale * (0.7 + 0.3 * grow)
			local depth = RADIUS * sh.scale * thin
			sh.part.Size = Vector3.new(w, HEIGHT * 2.2 * sh.scale * (0.6 + 0.4 * grow), depth)
			sh.part.CFrame = holder.CFrame
				* CFrame.new(0, 0, depth / 2 + sh.back)
				* CFrame.Angles(0, 0, math.sin(t * 9) * 0.04)
			sh.part.Transparency = sh.a0 + (1 - sh.a0) * (1 - thin)
		end
		nextRibbon -= dt
		if nextRibbon <= 0 and t < duration then
			nextRibbon = 0.09
			Gust.streak(pos - dir * 0.5, dir, el, 5, 0, math.random() * 6, 2.8)
			-- a grey crescent peeling off the edge of the wave, and the floor combed under it
			local side = (math.random() - 0.5) * 2
			local cf = CFrame.lookAt(pos, pos + dir) * CFrame.new(side * RADIUS * 0.6, (math.random() - 0.5) * 2, 0)
			Wind.crescent(cf * CFrame.Angles(0, -side * 0.5, side * 0.6), {
				size = 4.5,
				time = 0.35,
				sweep = side * 1.2,
				drift = dir * speed * 0.6 + Vector3.new(0, 2, 0),
				alpha = 0.45,
				budget = budget,
				minor = true,
			})
			Wind.streaks(pos, dir, 2, 3, { spread = RADIUS * 0.8, life = 0.9, budget = budget })
		end
		if t >= duration then
			conn:Disconnect()
			for _, tr in ipairs(trails) do
				tr.Enabled = false
			end
			swirl.Enabled = false
			stream.Enabled = false
			dustSheet.Enabled = false
			for _, sh in ipairs(sheets) do
				sh.part:Destroy()
			end
			-- the wave breaks up: its crescents fan out and thin away, a soft puff of dust
			local endCf = holder.CFrame
			for i = -1, 1 do
				Wind.crescent(endCf * CFrame.new(i * RADIUS * 0.5, i * 0.6, 0) * CFrame.Angles(0, -i * 0.5, i * 0.4), {
					size = 5,
					time = 0.4,
					sweep = (if i == 0 then 1 else i) * 1.1,
					drift = dir * 6 + Vector3.new(0, 3, 0),
					alpha = 0.4,
					budget = budget,
				})
			end
			Wind.dust(endCf.Position, 4, dustColor, {
				Speed = NumberRange.new(3, 6),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Lifetime = NumberRange.new(0.7, 1),
			}, { budget = budget })
			Wind.leaves(endCf.Position, dir * 10, 3, { up = 4, time = 1, budget = budget })
			Common.cleanup(holder, 0.4)
		end
	end)
end

-- "DEFLECTED!" pop above the point.
local function label(point: Vector3, el)
	local p = Common.anchor(CFrame.new(point + Vector3.new(0, 2.5, 0)), 1)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(3, 0.8)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = p
	gui.Parent = p
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Text = "DEFLECTED!"
	text.TextScaled = true
	text.Font = Enum.Font.GothamBlack
	text.TextColor3 = el.Core
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2.5
	stroke.Color = el.Dark
	stroke.Parent = text
	Common.tween(gui, 0.15, { Size = UDim2.fromScale(7, 1.8) }, Enum.EasingStyle.Back)
	Common.tween(p, 0.9, { CFrame = p.CFrame + Vector3.new(0, 1.5, 0) })
	task.delay(0.5, function()
		Common.tween(text, 0.4, { TextTransparency = 1 })
		Common.tween(stroke, 0.4, { Transparency = 1 })
	end)
end

-- A spell was deflected (by the flying wave or at the body).
function Block.hit(data)
	local el = Common.element("Block")
	local point: Vector3 = data.point
	local back = Vector3.new(data.from.X - point.X, 0, data.from.Z - point.Z)
	back = if back.Magnitude > 1e-3 then back.Unit else Vector3.zAxis
	local cf = CFrame.lookAt(point, point + back)

	local budget = Kit.budget.new(point, Kit.isMine(data.victim, nil))
	-- frame 1: a hard 3-frame star (kept small so it doesn't white out the screen), a thin ring facing the
	-- attacker, the blocker flashing white-teal
	Kit.starFlash(point, el.Primary, 6, 3)
	Wind.ring(Mesh.up(point, back, 0), 0.8, 4.5, 0.2, Color3.new(1, 1, 1), 0.1)
	if data.victim then
		Kit.hitOverlay(data.victim, el.Secondary, 0.3)
	end
	Kit.floorLight(point, el.Light, 10, 1.3, 0.35, { budget = budget })
	-- +35 ms: blades of air thrown back at the attacker, streak sparks spraying back and out
	task.delay(0.035, function()
		Wind.blades(cf * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.6), {
			size = 6,
			time = 0.24,
			speed = 50,
			drag = 3,
			alpha = 0.1,
		})
		Kit.sparks(point, 30, {
			color = el.Secondary,
			dir = back,
			spread = 70,
			speed = { 40, 80 },
			life = { 0.12, 0.3 },
			drag = 6,
			budget = budget,
		})
	end)
	-- +70 ms: a ring of thinning crescents round the point (the burst of air), a gust of ribbons back
	task.delay(0.07, function()
		Wind.crescentRing(
			point,
			back,
			4,
			2.5,
			{ size = 4, time = 0.32, sweep = 1.2, alternate = true, budget = budget }
		)
	end)
	for i = 1, 6 do
		Gust.streak(point, back, el, 9, (i - 1) * 0.02, i * 1.05, 2.5)
	end
	label(point, el)
	Common.sound("BlockHit", point)
	Common.sound("Deflect", point)
	if data.victim == Players.LocalPlayer.Character then
		Common.shake(0.5, 0.2)
	end
end

return Block
