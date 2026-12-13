-- Cyclone Slam look (Wind + Slam, Source "Ground"; Phase C rebuild to the reel look, frost reel's wind-ribbon
-- charge and the Unity reel's grey wind crescents).
--
-- In plain words, phase by phase:
--   charge   (WindUp 0.5 s while the caster hops; Charge.start -> CycloneSlam.charge) wind ribbons spiral up round
--            the body and tighten, dust is dragged in off the floor and leaves lift and orbit, and two thin pale
--            rings spin on the floor out at the slam's real radius (the area warning). A white glint at the end.
--   release  frame one: a 3-frame star on the ground, a white ring racing flat to the radius, a twisting column
--            of air (TwisterFunnel, white for 2 frames, then pale) bursting up and widening; layered blades of air
--            flung out flat in every direction, standing grey crescents rising round the area, streak sparks.
--   carried  a ring of dust rolling outward, grit, leaves spun up and thrown, the floor combed outward in pale
--            streaks; every body in the area flashes storm teal as the wind reaches it.
--   tail     1-1.5 s: the column thins and unwinds, crescents thin away, the dust settles, streaks fade.
-- Called by Slam.luau (charge(data) on SlamCharge: nothing, the charge is Charge.luau's) and impact(data).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local Wind = require(script.Parent.Wind)

local CycloneSlam = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic

-- ===== charge =====

-- windUp is given by Charge.luau; Slam.luau calls charge(data) without it (the charge is drawn once, here).
function CycloneSlam.charge(data, windUp: number?)
	if not windUp then
		return nil
	end
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _el, spell = Common.element(data.spell)
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char, nil))
	local g0 = Kit.findGround(root.Position, Vector3.yAxis, 8)
	local floor = if g0 then g0.position else root.Position - Vector3.new(0, 3, 0)
	local dc = Wind.dustColor(root.Position)
	local t0 = os.clock()
	local done = false

	local vortex = Wind.vortex({ n = if lod >= 1 then 6 else 3, life = windUp + 2 })
	-- dust dragged in off the floor round the feet (a flat ring of emitters pointed inward)
	local _, feet =
		Common.anchor(CFrame.lookAt(floor + Vector3.new(0, 0.3, 0), floor + Vector3.new(0, 3, 0)), windUp + 2)
	local feetPart = feet.Parent :: BasePart
	feetPart.Size = Vector3.new(9, 0.2, 9)
	local dust = Common.emitter(
		feetPart,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dc),
			LightEmission = 0,
			LightInfluence = 0,
			Rate = 10 * lod,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(3, 6),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	local grit = Common.emitter(feetPart, {
		Texture = Common.Tex.Specs,
		Rate = 40 * lod,
		Color = ColorSequence.new(dc:Lerp(Wind.EL.Dark, 0.5)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.08 } }),
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(6, 12),
		Lifetime = NumberRange.new(0.3, 0.5),
	})
	-- the area warning: two thin pale rings spinning on the floor at the real radius
	local rings = {}
	for i, spec in ipairs({ { spell.Radius, Wind.AIR, 0.35, 1.4 }, { spell.Radius * 0.62, WHITE, 0.55, -2.2 } }) do
		local p = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = spec[2], Transparency = spec[3] })
		if p then
			local tpl = p.Size
			p.Size = Vector3.new(tpl.X * spec[1], tpl.Y * 1.5, tpl.Z * spec[1])
			rings[i] = { part = p, spin = spec[4] }
		end
	end
	Wind.leaves(
		floor + Vector3.new(0, 1, 0),
		Vector3.new(0, 8, 0),
		5,
		{ spread = 0.9, up = 4, time = windUp + 0.3, scatter = 3 }
	)
	Common.sound("GustCast", root)

	local glinted = false
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		if not root.Parent then
			return
		end
		local c = root.Position
		vortex.update(c - Vector3.new(0, 1 - 2 * k, 0), 3.6 - 1.6 * k, 7 + 10 * k, 4 - k, 0)
		for i, r in pairs(rings) do
			r.part.CFrame = CFrame.new(c.X, floor.Y + 0.08 + i * 0.02, c.Z) * CFrame.Angles(0, t * r.spin, 0)
		end
		feetPart.CFrame = CFrame.lookAt(Vector3.new(c.X, floor.Y + 0.3, c.Z), Vector3.new(c.X, floor.Y + 3, c.Z))
		if not glinted and k >= 0.8 then
			glinted = true
			Kit.starFlash(c, WHITE, 2.5, 2, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		dust.Enabled = false
		grit.Enabled = false
		vortex.stop()
		for _, r in pairs(rings) do
			r.part:Destroy()
		end
		Common.cleanup(feetPart, 1.5)
		if cancelled then
			Wind.dust(root.Position - Vector3.new(0, 2.5, 0), 3, dc, { Speed = NumberRange.new(2, 5) })
			Common.sound("CastFizzle", root.Position)
		end
	end
	return handle
end

-- ===== impact =====

-- The twisting column of air: a TwisterFunnel (white Neon for 2 frames, then pale) rising, widening and thinning.
local function column(p: Vector3, n: Vector3, r: number)
	if not Mesh.has("TwisterFunnel") then
		Mesh.play("Swirl", {
			cf = Mesh.up(p + n * 3, n),
			scale = Vector3.new(2.5, 3, 2.5),
			grow = Vector3.new(2, 1.5, 2),
			spin = Vector3.new(0, 20, 0),
			vel = n * 8,
			time = 0.6,
			color = Wind.AIR,
			material = PLAIN,
			alpha = { 0.5, 1 },
		})
		return
	end
	local specs = { { WHITE, Enum.Material.Neon, 0.2, 1, 14 }, { Wind.AIR, PLAIN, 0.45, 1.25, -10 } }
	local parts = {}
	for i, s in ipairs(specs) do
		local part = Mesh.clone("TwisterFunnel", { Material = s[2], Color = s[1], Transparency = s[3] })
		if part then
			parts[i] = { part = part, tpl = part.Size, a0 = s[3], w = s[4], spin = s[5] }
		end
	end
	local t0 = os.clock()
	local life = 0.9
	Wind.animate(function(now: number)
		local t = now - t0
		if t >= life then
			for _, c in pairs(parts) do
				c.part:Destroy()
			end
			return false
		end
		local k = t / life
		local grow = 0.55 + 0.45 * (1 - (1 - k) ^ 3)
		for i, c in pairs(parts) do
			local width = r * 0.3 * c.w * grow
			local height = 11 * (0.7 + 0.5 * k)
			local thin = math.max(1 - math.max(k - 0.3, 0) / 0.7, 0.05)
			c.part.Size = Vector3.new(width * thin + width * 0.2, height, width * thin + width * 0.2)
			c.part.CFrame = Mesh.up(p + n * (height / 2 + k * 2), n, t * c.spin)
			if i == 1 then -- the white core shows for 2-3 frames, then only a faint white line
				c.part.Transparency = if t < 0.05 then c.a0 else 0.8 + 0.2 * k
			else
				c.part.Transparency = c.a0 + (1 - c.a0) * math.max(0, (k - 0.25) / 0.75) ^ 1.5
			end
		end
		return true
	end)
end

function CycloneSlam.impact(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local center: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local budget = Kit.budget.new(center, Kit.isMine(caster, nil))
	local lod = budget.lod
	local p = center + normal * 0.15
	local _, att = Common.anchor(CFrame.lookAt(p + normal * 0.4, p + normal * 2), 3)

	-- frame 1: star on the ground, white ring racing flat to the radius, the column of air, floor light
	Kit.starFlash(p + normal * 1.5, el.Primary, 9, 3)
	Wind.ring(Mesh.up(p, normal, 0), 1.5, r, 0.26, WHITE, 0, Enum.Material.Neon, 1.6)
	column(p, normal, r)
	Kit.floorLight(center, el.Light, 14, 1.3, 0.45, { budget = budget })

	-- +35 ms: layered blades of air flung out flat in every direction, streak sparks
	task.delay(0.035, function()
		local blades = if lod >= 1 then 8 elseif lod >= 0.5 then 5 else 3
		local base = Mesh.up(p + normal * 0.9, normal, math.random() * 6.28)
		for i = 1, blades do
			local a = i / blades * math.pi * 2
			Wind.blades(base * CFrame.Angles(0, a, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.3), {
				size = 6,
				time = 0.32,
				speed = r * 2.6,
				drag = 3,
				alpha = 0.15 + (i % 2) * 0.15,
			})
		end
		Kit.sparks(att, 36, {
			color = Wind.AIR,
			dir = normal,
			spread = 85,
			speed = { 40, 80 },
			life = { 0.12, 0.3 },
			size = 0.16,
			drag = 5,
			budget = budget,
		})
	end)
	-- +70 ms: a pale ring, standing grey crescents rising round the area (the reels' wind wisps)
	task.delay(0.07, function()
		Wind.ring(Mesh.up(p, normal, 0), 2, r * 1.1, 0.5, Wind.AIR, 0.3, PLAIN)
		local n = if lod >= 1 then 7 elseif lod >= 0.5 then 4 else 2
		for i = 1, n do
			task.delay((i - 1) * 0.03, function()
				local a = i / n * math.pi * 2 + math.random() * 0.4
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
				local base = p + out * (r * (0.25 + math.random() * 0.25)) + normal * (1.5 + math.random() * 2)
				local bulge = (out + normal * 1.3).Unit
				Wind.crescent(CFrame.lookAt(base, base + bulge, tangent), {
					size = 6 + math.random() * 3,
					time = 0.55,
					hold = 0.2,
					sweep = (if i % 2 == 0 then 1 else -1) * 1.1,
					drift = out * 8 + normal * 10,
					drag = 1.5,
					alpha = 0.3,
					core = i % 3 == 0,
					budget = budget,
					minor = i > 4,
				})
			end)
		end
	end)

	-- what it carries: a ring of dust rolling out, grit, leaves, the floor combed outward
	if data.grounded ~= false then
		local dc = Wind.dustColor(center)
		local jets = if lod >= 1 then 6 else 3
		for i = 1, jets do
			local a = i / jets * math.pi * 2 + math.random() * 0.3
			local out = Vector3.new(math.cos(a), 0.06, math.sin(a))
			local from = p + normal * 0.7
			local _, jet = Common.anchor(CFrame.lookAt(from, from + out), 2)
			Wind.dust(jet, 3, dc, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(30, 5),
				Speed = NumberRange.new(r * 1.8, r * 2.6),
				Drag = 3.5,
				Size = Common.nseq({ { 0, 2.5 }, { 1, 8 } }),
				Lifetime = NumberRange.new(1, 1.5),
			}, { budget = budget })
			Wind.streaks(p + out * 3, out, 2, r * 0.45, { spread = 1.5, life = 1.4, budget = budget })
		end
		-- and a low flat disc of dust over the middle, billowing up
		local _, disc = Common.anchor(CFrame.lookAt(p + normal * 0.6, p + normal * 2), 2)
		local discPart = disc.Parent :: BasePart
		discPart.Size = Vector3.new(r * 0.5, r * 0.5, 0.2)
		Wind.dust(discPart, 5, dc, {
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(85, 85),
			Speed = NumberRange.new(r * 0.8, r * 1.4),
			Drag = 3,
			Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
			Lifetime = NumberRange.new(1, 1.4),
		}, { budget = budget })
		if budget:take("emitters", 1) > 0 then
			Wind.grit(
				att,
				math.floor(24 * lod) + 4,
				dc,
				{ SpreadAngle = Vector2.new(70, 70), Speed = NumberRange.new(16, 30) }
			)
		end
	end
	Wind.leaves(
		p + normal * 1,
		normal * 18,
		if lod >= 1 then 8 else 3,
		{ spread = 1.1, up = 6, time = 1.4, drag = 1.2 }
	)

	-- every body in the area flashes storm teal as the wind reaches it
	for _, victim in ipairs(Wind.victims(center, r, caster)) do
		local vr = Targets.root(victim)
		if vr then
			local d = (vr.Position - center).Magnitude
			task.delay(0.03 + d / r * 0.2, function()
				Wind.hitBody(victim, vr.Position - center, budget)
			end)
		end
	end

	Common.sound("GustCast", center)
	Common.sound("BodyLand", center)
	Common.shake(0.35, 0.3, center, 45)
end

return CycloneSlam
