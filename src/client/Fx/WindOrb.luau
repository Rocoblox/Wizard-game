-- Wind Orb look (Wind + Bolt, Look "Tornado", Source "RightHand"; Phase C rebuild to the reel look). A small
-- tornado drifting across the ground that catches and carries bodies (server: Forms/Bolt.luau "Carry").
-- Registered in Bolt.luau's Own table (replaces Tornado.luau's drawing for this spell; Tornado.luau is kept).
--
-- In plain words, phase by phase:
--   charge   (WindUp 0.45 s, Charge.start -> WindOrb.charge; both hands stir the air low by the hip) a tiny
--            twister spins up in the right palm and grows, wind ribbons whirl round it, dust and grit are pulled
--            in off the floor; a white glint at the end.
--   release  a 2-frame star at the hand, a thin ring slapping out flat on the floor under it and a burst of dust
--            where the tornado touches down.
--   flight   the twister: spiral ribbons of air (TwisterFunnel, pale, with a faint white core funnel inside)
--            from the floor up past the orb's height, wide at the top; grey crescents whirling round it at
--            different heights, leaves and grit flung off it, a churning skirt of dust at its foot (the dark
--            neighbour) and the floor combed into pale streaks along its path. Bodies it catches flash storm teal
--            and crescents wrap round them while they are carried.
--   end      it blows itself out: a star, layered blades of air flung out flat, rings of crescents bursting at
--            three heights, a thin ring on the floor, dust, leaves and grit thrown out, carried bodies flashing.
-- Interface: Bolt.luau's look (muzzle / make / step / stop / impact / late) and Charge.luau's charge().

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local Wind = require(script.Parent.Wind)

local WindOrb = {}

local WHITE = Color3.new(1, 1, 1)
local PLAIN = Enum.Material.SmoothPlastic
local TOP = 7 -- studs the funnel reaches above the orb's flight height

type Twister = {
	outer: MeshPart?,
	mid: MeshPart?,
	inner: MeshPart?,
	foot: BasePart,
	lod: number,
	caught: { [Model]: boolean },
	caster: Instance?,
	carry: number,
}
local twisters: { [BasePart]: Twister } = setmetatable({}, { __mode = "k" }) :: any

local function groundY(pos: Vector3): number
	local g = Kit.findGround(pos, Vector3.yAxis, 24)
	return if g then g.position.Y else pos.Y - 4
end

-- ===== charge: a tiny twister spinning up in the palm =====

function WindOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local mini = Mesh.clone("TwisterFunnel", { Material = PLAIN, Color = Wind.AIR, Transparency = 0.4 })
	local tpl = mini and mini.Size
	local vortex = Wind.vortex({ n = if lod >= 1 then 4 else 2, life = windUp + 2 })
	local holder = Common.anchor(CFrame.new(p0), windUp + 2)
	holder.Size = Vector3.one * 3
	local pull = Common.emitter(holder, {
		Texture = Common.Tex.Specs,
		Rate = 40 * lod,
		Color = ColorSequence.new(Wind.DUST:Lerp(Wind.EL.Dark, 0.4)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.14 }, { 1, 0.06 } }),
		Speed = NumberRange.new(-10, -7),
		Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.25),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	Kit.starFlash(p0, el.Primary, 1.3, 2, { pop = false, streak = false })
	Common.sound("GustCast", holder)
	local t0 = os.clock()
	local glinted, done = false, false
	local conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Common.castPoint(char, data.spell) or p0
		holder.CFrame = CFrame.new(p)
		vortex.update(p + Vector3.new(0, 0.3, 0), 1.3 - 0.4 * k, 12 + 10 * k, 1, 0)
		if mini and tpl then
			local s = 0.2 + 0.3 * (1 - (1 - k) ^ 2)
			mini.Size = tpl * s
			mini.CFrame = CFrame.new(p + Vector3.new(0, tpl.Y * s * 0.45, 0)) * CFrame.Angles(0, -t * 18, 0)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(p, WHITE, 1.8, 2, { pop = false })
		end
	end)
	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		conn:Disconnect()
		pull.Enabled = false
		vortex.stop()
		if mini then
			mini:Destroy()
		end
		if cancelled then
			Wind.crescentRing(
				holder.Position,
				Vector3.yAxis,
				3,
				0.8,
				{ size = 2, time = 0.25, alpha = 0.5, dark = false }
			)
			Common.sound("CastFizzle", holder.Position)
		end
		Common.cleanup(holder, 0.5)
	end
	return handle
end

-- ===== release =====

function WindOrb.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster, nil))
	Wind.peak(origin, 2.6, 2, budget)
	local gy = groundY(origin)
	local touch = Vector3.new(origin.X, gy, origin.Z) + Wind.flat(dir) * 1.5
	Wind.ring(Mesh.up(touch + Vector3.new(0, 0.08, 0), Vector3.yAxis, 0), 0.8, 4.5, 0.3, WHITE, 0.15)
	local _, att = Common.anchor(CFrame.lookAt(touch + Vector3.new(0, 0.4, 0), touch + Vector3.new(0, 3, 0)), 2)
	Wind.dust(att, 6, Wind.dustColor(touch), {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(5, 10),
		Size = Common.nseq({ { 0, 1.5 }, { 1, 5 } }),
	}, { budget = budget })
	Kit.sparks(origin, 10, {
		color = el.Secondary,
		dir = dir,
		spread = 40,
		speed = { 25, 45 },
		life = { 0.1, 0.2 },
		size = 0.12,
		budget = budget,
	})
	Common.sound("GustCast", origin)
end

-- ===== flight: the twister =====

function WindOrb.make(origin: Vector3, _dir: Vector3, el, data)
	local caster = data and data.caster
	local lod = Kit.budget.lod(origin, Kit.isMine(caster, nil))
	local spell = Common.Config.Spells.List[(data and data.spell) or "WindOrb"]
	local core = Common.part({ Size = Vector3.one, CFrame = CFrame.new(origin), Transparency = 1 })
	local foot = Common.part({ Size = Vector3.new(7, 0.4, 7), CFrame = CFrame.new(origin), Transparency = 1 })
	foot.Name = "Foot"
	foot.Parent = core
	local dc = Wind.dustColor(origin)
	-- the churning skirt of dust at its foot (the dark neighbour) and grit flung off it
	Common.emitter(
		foot,
		Kit.flip("DustBurst", {
			Color = ColorSequence.new(dc, dc:Lerp(el.Dark, 0.35)),
			LightEmission = 0,
			LightInfluence = 0,
			Rate = 26 * math.max(lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(70, 70),
			Speed = NumberRange.new(3, 7),
			Acceleration = Vector3.new(0, 3, 0),
			RotSpeed = NumberRange.new(150, 300),
			Size = Common.nseq({ { 0, 2.5 }, { 1, 7 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.3 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	Common.emitter(foot, {
		Texture = Common.Tex.Specs,
		Rate = 30 * lod,
		Color = ColorSequence.new(dc:Lerp(el.Dark, 0.5)),
		LightEmission = 0,
		LightInfluence = 0.6,
		Size = Common.nseq({ { 0, 0.18 }, { 1, 0.1 } }),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(80, 80),
		Speed = NumberRange.new(8, 16),
		Acceleration = Vector3.new(0, -25, 0),
		Lifetime = NumberRange.new(0.5, 0.8),
	})
	-- three funnels: a grey-dust outer skin (the dark neighbour), a pale body, a white core
	local outer =
		Mesh.clone("TwisterFunnel", { Material = PLAIN, Color = el.Dark:Lerp(Wind.DUST, 0.45), Transparency = 0.45 })
	local mid = Mesh.clone("TwisterFunnel", { Material = PLAIN, Color = Wind.AIR, Transparency = 0.15 })
	local inner = Mesh.clone("TwisterFunnel", { Material = Enum.Material.Neon, Color = WHITE, Transparency = 0.55 })
	if not outer then -- older place without the wind meshes: the old swirl look
		for i = 0, 2 do
			Mesh.play("Swirl", {
				follow = function(): CFrame?
					if core:GetAttribute("Gone") or not core.Parent then
						return nil
					end
					local g = core:GetAttribute("GroundY") or core.Position.Y - 4
					local h = core.Position.Y + TOP - g
					return CFrame.new(core.Position.X, g + h * (0.2 + i * 0.3), core.Position.Z)
				end,
				scale = Vector3.new(1.4 + i * 0.9, 2.2, 1.4 + i * 0.9),
				spin = Vector3.new(0, -14 + i * 2, 0),
				time = 30,
				hold = 1,
				color = Wind.AIR,
				material = PLAIN,
				alpha = { 0.55, 0.55 },
			})
		end
	end
	Common.light(core, el.Light, 9, 0.4) -- faint and shadowless: wind barely glows
	twisters[core] = {
		outer = outer,
		mid = mid,
		inner = inner,
		foot = foot,
		lod = lod,
		caught = {},
		caster = caster,
		carry = if spell and spell.Carry then spell.Carry.Radius else 4.5,
	}
	return core
end

function WindOrb.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local core = entry.core
	local tw = twisters[core]
	local g = groundY(pos)
	core:SetAttribute("GroundY", g)
	core.CFrame = CFrame.new(pos)
	local top = pos.Y + TOP
	local h = math.max(top - g, 2)
	local t = os.clock()
	if not tw then
		return
	end
	tw.foot.CFrame = CFrame.new(pos.X, g + 0.3, pos.Z)
	local wobble = math.sin(t * 5) * 0.25
	local mid = Vector3.new(pos.X, g + h / 2, pos.Z)
	local lean = CFrame.Angles(wobble * 0.12, 0, wobble * 0.12)
	if tw.outer then
		tw.outer.Size = Vector3.new(9.5, h * 1.04, 9.5)
		tw.outer.CFrame = CFrame.new(mid) * lean * CFrame.Angles(0, -t * 7, 0)
	end
	if tw.mid then
		tw.mid.Size = Vector3.new(7.5, h, 7.5)
		tw.mid.CFrame = CFrame.new(mid) * lean * CFrame.Angles(0, -t * 11 + 2.1, 0)
	end
	if tw.inner then
		tw.inner.Size = Vector3.new(4.5, h * 0.95, 4.5)
		tw.inner.CFrame = CFrame.new(mid) * lean * CFrame.Angles(0, -t * 16 + 1.3, 0)
	end
	-- grey crescents whirling round it at different heights
	entry.whirl = (entry.whirl or 0) - dt
	if entry.whirl <= 0 then
		entry.whirl = if tw.lod >= 1 then 0.06 else 0.14
		local y = g + h * (0.15 + math.random() * 0.8)
		local r = 2 + (y - g) / h * 2.8
		local a = math.random() * math.pi * 2
		local cf = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r * 0.5)
		Wind.crescent(cf * CFrame.Angles((math.random() - 0.5) * 0.4, 0, 0), {
			size = r * 2.4,
			time = 0.24,
			hold = 0.25,
			sweep = -2.6,
			alpha = 0.25,
			core = math.random() < 0.35,
			dark = math.random() < 0.5,
		})
	end
	-- leaves flung off it, and the floor combed along its path
	entry.fling = (entry.fling or 0) - dt
	if entry.fling <= 0 then
		entry.fling = 0.12
		local a = math.random() * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local at = Vector3.new(pos.X, g + 0.5 + math.random() * h * 0.5, pos.Z) + out * 1.5
		Wind.leaves(at, tangent * -18 + out * 6 + dir * 6, 1, { spread = 0.2, up = 8, time = 0.9, scatter = 0.4 })
		Wind.streaks(Vector3.new(pos.X, g, pos.Z), tangent, 1, 3, { spread = 1.5, life = 1 })
	end
	-- bodies it catches flash storm teal (once), crescents wrap round them while carried
	entry.scan = (entry.scan or 0) - dt
	if entry.scan <= 0 then
		entry.scan = 0.15
		for _, v in ipairs(Wind.victims(Vector3.new(pos.X, g + h / 2, pos.Z), tw.carry + 1, tw.caster, true)) do
			local vr = Targets.root(v)
			if vr then
				if not tw.caught[v] then
					tw.caught[v] = true
					Wind.hitBody(v, vr.Position - pos, nil)
				elseif math.random() < 0.6 then
					local cf = CFrame.new(vr.Position)
						* CFrame.Angles(0, math.random() * 6.28, 0)
						* CFrame.new(0, 0, -1)
					Wind.crescent(cf, { size = 3.5, time = 0.2, sweep = -2.4, alpha = 0.4, dark = false })
				end
			end
		end
	end
end

function WindOrb.stop(entry, _data)
	local core = entry.core
	core:SetAttribute("Gone", true)
	local tw = twisters[core]
	if tw then
		twisters[core] = nil
		-- the funnel snaps wide and thins away
		for i, p in ipairs({ tw.outer, tw.mid, tw.inner } :: { MeshPart? }) do
			if p then
				local s = p.Size
				Common.tween(p, 0.25, { Size = Vector3.new(s.X * 1.8, s.Y * 1.1, s.X * 1.8), Transparency = 1 })
				Common.cleanup(p, 0.3)
				if i == 3 then
					p.Transparency = 0.2 -- the white core shows for a moment as it bursts
				end
			end
		end
		entry.caught = tw.caught
		entry.carryR = tw.carry
		entry.caster = entry.caster or tw.caster
	end
	for _, c in ipairs(core:GetDescendants()) do
		if c:IsA("ParticleEmitter") or c:IsA("PointLight") then
			c.Enabled = false
		end
	end
	Common.cleanup(core, 1.2)
end

-- ===== the end: it blows itself out =====

function WindOrb.late(_entry, _data) end

function WindOrb.impact(data, el, entry)
	local point: Vector3 = data.point
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, nil))
	local lod = budget.lod
	local gy = groundY(point)
	local base = Vector3.new(point.X, gy, point.Z)
	local h = math.max(point.Y + TOP - gy, 3)
	local _, att = Common.anchor(CFrame.lookAt(base + Vector3.new(0, 0.5, 0), base + Vector3.new(0, 3, 0)), 2.5)
	-- frame 1: star in the middle of the funnel, white ring on the floor, floor light
	Kit.starFlash(base + Vector3.new(0, h * 0.45, 0), el.Primary, 7, 3)
	Wind.ring(Mesh.up(base + Vector3.new(0, 0.08, 0), Vector3.yAxis, 0), 1, 9, 0.3, WHITE, 0.05)
	Kit.floorLight(base, el.Light, 12, 1.2, 0.4, { budget = budget })
	-- +35 ms: layered blades flung out flat, rings of crescents at three heights
	task.delay(0.035, function()
		local up = Mesh.up(base + Vector3.new(0, 1, 0), Vector3.yAxis, math.random() * 6.28)
		for i = 1, (if lod >= 1 then 6 else 3) do
			Wind.blades(
				up * CFrame.Angles(0, i / 6 * math.pi * 2, 0),
				{ size = 5, time = 0.3, speed = 40, drag = 3, alpha = 0.2 }
			)
		end
		for j = 0, (if lod >= 1 then 2 else 0) do
			Wind.crescentRing(base + Vector3.new(0, h * (0.25 + j * 0.3), 0), Vector3.yAxis, 4, 2 + j, {
				size = 4 + j * 1.5,
				time = 0.4,
				sweep = -1.8,
				alpha = 0.35,
				drift = Vector3.new(0, 4, 0),
				budget = budget,
			})
		end
		Kit.sparks(att, 24, {
			color = Wind.AIR,
			dir = Vector3.yAxis,
			spread = 80,
			speed = { 30, 60 },
			life = { 0.12, 0.28 },
			size = 0.15,
			budget = budget,
		})
	end)
	-- dust, grit and leaves thrown out
	local dc = Wind.dustColor(base)
	Wind.dust(att, 8, dc, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(85, 85),
		Speed = NumberRange.new(10, 18),
		Size = Common.nseq({ { 0, 2 }, { 1, 7 } }),
		Lifetime = NumberRange.new(1, 1.4),
	}, { budget = budget })
	if budget:take("emitters", 1) > 0 then
		Wind.grit(att, math.floor(16 * lod) + 3, dc, { SpreadAngle = Vector2.new(80, 80) })
	end
	Wind.leaves(
		base + Vector3.new(0, h * 0.4, 0),
		Vector3.new(0, 10, 0),
		if lod >= 1 then 7 else 3,
		{ spread = 1.4, up = 4, time = 1.3 }
	)
	-- the carried bodies are thrown out: they flash again
	local caught = entry and entry.caught
	local r = (entry and entry.carryR) or 4.5
	for _, v in
		ipairs(Wind.victims(base + Vector3.new(0, h / 2, 0), r + 2, data.caster or (entry and entry.caster), true))
	do
		if not caught or caught[v] then
			Kit.hitOverlay(v, el.Primary, 0.4)
		end
	end
	Common.sound("GustCast", point)
	Common.shake(0.2, 0.2, point, 30)
end

return WindOrb
