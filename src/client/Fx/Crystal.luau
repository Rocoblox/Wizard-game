-- Crystal look (Rare Reaction Earth + Light, Form Pillar, Source Ground, Phase E wave 2; look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1). "Sharp shining crystals shoot up; high damage" (Heal).
-- Colours: Config Elements.Crystal (honey-gold quartz, white-hot facets, the dark rock it grows out of).
-- Called through Fx/Earth.luau (PillarOwn: PillarCast -> warn, PillarRise -> rise) and Fx/Charge.luau (OWN).
--
-- In plain words, phase by phase:
--   charge   (pose "Crystal": crouched, both palms low and turned up, lifting) gold cracks creep out from the feet,
--            stones lift (Earth.groundCharge), and a small quartz cluster (Blender "QuartzCluster") grows out of
--            the floor at the caster's foot, white-hot then gold, with glints and lit motes rising.
--   warning  (0.55 s) at the aimed spot: gold cracks race out, a thin gold ring marks the area, the tips of
--            crystals (Blender "QuartzSpire") push a little way out of the ground glowing, glints twinkle, dust
--            hops, the ground rumbles.
--   rise     a big hit, so a short world dim (Kit.stage, world only). Frame one: a sun-flare star and the main
--            quartz cluster bursts up in 3 frames, towering over the bodies; 8 leaning quartz spires stab up round
--            it 30-60 ms apart (each covered by its own small star), every crystal white-hot then cooling to honey
--            gold (Kit.crystalGlow on a Neon heart inside a glassy honey skin). A spoked halo and a thin ring race
--            out, gold streak sparks, real rocks thrown up, dust rolling out, a crater rim, a short gold floor
--            light; struck bodies flash gold. The caster's heal glow comes from the server's Heal (Fx/Heal.luau).
--   tail     lit motes and glints hang round the crystals; after 2 s every crystal glows white-hot again and they
--            shatter one by one (Kit.removeInOrder "ice": a 2-frame white pop and a puff each), leaving glittering
--            shards and a gold-to-dark crack mark.
-- Visual only: the server hits and launches people (Forms/Pillar.luau).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Radiance = require(script.Parent.Radiance)

local Crystal = {}

local HOLD = 2.0 -- seconds the crystals stand before shattering
local HEIGHT = 11 -- studs: the main cluster
local SPIRES = 8

local warnings: { [string]: { emitters: { ParticleEmitter }, tips: { BasePart } } } = {}

local function key(data): string
	return tostring(data.caster) .. ":" .. math.floor(data.point.X) .. ":" .. math.floor(data.point.Z)
end

-- a quartz crystal: a glassy honey skin with a Neon heart just inside it (the heart does the glowing).
-- Returns skin, heart (heart nil without the mesh; skin a plain wedge part then).
local function quartz(name: string, el, size: Vector3): (BasePart, BasePart?)
	local skin = Mesh.clone(name, {
		Material = Enum.Material.Glass,
		Color = el.Primary:Lerp(el.Dark, 0.15),
		Transparency = 0.2,
		Reflectance = 0.25,
	})
	if not skin then
		local p = Common.part({ Color = el.Primary, Size = size * Vector3.new(0.5, 1, 0.5) })
		return p, nil
	end
	skin.Size = size
	local heart = Mesh.clone(name, { Material = Enum.Material.Neon, Color = el.Core })
	if heart then
		heart.Size = size * 0.86
	end
	return skin, heart
end

-- keep the heart inside the skin (and scaled with it) while the crystal moves
local function follow(skin: BasePart, heart: BasePart?)
	if heart then
		heart.CFrame = skin.CFrame
		heart.Size = skin.Size * 0.86
	end
end

-- ===== charge =====

function Crystal.charge(data, windUp: number)
	local handle = Earth.groundCharge(data, windUp, { stones = 4, reach = 3 })
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return handle
	end
	local el = Common.element(data.spell)
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	if not g then
		return handle
	end
	local foot = g.position + root.CFrame.LookVector * 1.6
	local skin, heart = quartz("QuartzCluster", el, Vector3.new(1.6, 2.2, 1.1) * 0.9)
	local stand = Mesh.up(foot, g.normal, math.random() * 6.28)
	local sunk = stand * CFrame.new(0, -1.2, 0)
	skin.CFrame = sunk
	follow(skin, heart)
	local glow = Kit.crystalGlow((heart or skin) :: any, { el = el })
	local motes = Radiance.motes(foot + g.normal * 0.6, 10, el, { lod = Kit.budget.lod(foot, Kit.isMine(char)) })
	Kit.starFlash(foot + g.normal * 0.5, el.Primary, 2.5, 2, { pop = false })
	local done = false
	Kit.every(function(_dt, t)
		if done or not skin.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		skin.CFrame = sunk:Lerp(stand * CFrame.new(0, 0.5, 0), 1 - (1 - k) ^ 2)
		follow(skin, heart)
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			if handle then
				handle.stop(cancelled)
			end
			if motes then
				motes.Enabled = false
			end
			if cancelled then
				glow:cool(0.2)
				Kit.fade({ skin, heart } :: any, 0.3, { thin = "XZ" })
			else
				glow:heat(0.05)
				Kit.removeInOrder({ skin } :: any, 0.02, "ice", { el = el })
				if heart then
					heart:Destroy()
				end
			end
		end,
	}
end

-- ===== warning =====

function Crystal.warn(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local warning: number = data.warning or 0.55
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))

	Earth.cracksOut(point, r * 1.4, if budget.lod >= 1 then 7 else 4, el, warning * 0.75, {
		cool = warning + 1.2,
		life = warning + 3,
		width = 0.2,
		start = 0.3,
	})
	Mesh.play("RingThin", {
		cf = Mesh.up(point + normal * 0.08, normal),
		scale = Vector3.new(r * 1.12, 3, r * 1.12),
		grow = Vector3.new(0.9, 1, 0.9),
		time = warning + 0.1,
		hold = 0.85,
		color = el.Light,
		alpha = { 0.1, 1 },
		spin = Vector3.new(0, 0.9, 0),
	})
	-- crystal tips pushing a little way out of the ground
	local tips: { BasePart } = {}
	for i = 1, if budget.lod >= 1 then 4 else 2 do
		local a = (i / 4) * math.pi * 2 + math.random() * 0.6
		local at = point + Vector3.new(math.cos(a), 0, math.sin(a)) * r * (0.25 + math.random() * 0.35)
		local g = Ground.find(at, normal, 4)
		if g then
			local skin, heart = quartz("QuartzSpire", el, Vector3.new(0.85, 3.06, 0.78) * 0.5)
			local stand = Mesh.up(g.position, g.normal, math.random() * 6.28) * CFrame.new(0, -0.2, 0)
			skin.CFrame = stand * CFrame.new(0, -1.6, 0)
			follow(skin, heart)
			Kit.crystalGlow((heart or skin) :: any, { el = el })
			Common.tween(skin, warning * 0.6, { CFrame = stand }, Enum.EasingStyle.Quad)
			Kit.every(function()
				if not skin.Parent then
					return false
				end
				follow(skin, heart)
				return true
			end)
			table.insert(tips, skin)
			if heart then
				table.insert(tips, heart)
			end
		end
	end
	-- a warm glow pooling on the floor, glints, pebbles hopping
	local emitters: { ParticleEmitter } = {}
	local holder, att = Common.anchor(CFrame.lookAt(point + normal * 0.15, point + normal * 2), warning + 2)
	holder.Size = Vector3.new(r * 1.6, 0.2, r * 1.6)
	if budget:take("emitters", 2) >= 2 then
		table.insert(
			emitters,
			Common.emitter(att, {
				Texture = Common.Tex.Glow,
				Color = Common.seq(el.Light),
				Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
				EmissionDirection = Enum.NormalId.Front,
				Speed = NumberRange.new(0.01),
				Size = Common.nseq({ { 0, r * 1.1 }, { 1, r * 1.5 } }),
				Transparency = Common.nseq({ { 0, 0.72 }, { 1, 0.9 } }),
				Lifetime = NumberRange.new(0.12, 0.16),
				Rate = 30,
				LockedToPart = true,
			})
		)
		table.insert(
			emitters,
			Common.emitter(holder, {
				Texture = Common.Tex.Rocks,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
				FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Color = Common.seq(Earth.ROCK),
				LightEmission = 0,
				LightInfluence = 1,
				Rate = 30 * budget.lod,
				Size = Common.nseq({ { 0, 0.35 }, { 1, 0.25 } }),
				Speed = NumberRange.new(6, 11),
				Acceleration = Vector3.new(0, -60, 0),
				Lifetime = NumberRange.new(0.3, 0.5),
				SpreadAngle = Vector2.new(25, 25),
				EmissionDirection = Enum.NormalId.Top,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
			})
		)
	end
	Radiance.glints(att, 6, el, { budget = budget })
	local k = key(data)
	warnings[k] = { emitters = emitters, tips = tips }
	task.delay(warning + 0.3, function()
		local w = warnings[k]
		if w then
			warnings[k] = nil
			for _, e in ipairs(w.emitters) do
				e.Enabled = false
			end
			Kit.fade(w.tips, 0.2, { thin = "XZ" })
		end
	end)
	Common.sound("PillarWarn", point)
	Common.shake(0.22, warning, point, 30)
end

-- ===== rise: the crystals burst out =====

function Crystal.rise(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = spell.Radius
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local look = Ground.find(point, normal, 4)
		or { position = point, normal = normal, color = Earth.ROCK, material = Enum.Material.Slate }
	local n: Vector3 = look.normal

	local w = warnings[key(data)]
	if w then
		warnings[key(data)] = nil
		for _, e in ipairs(w.emitters) do
			e.Enabled = false
		end
		for _, p in ipairs(w.tips) do -- the tips are swallowed by the real crystals
			p:Destroy()
		end
	end

	-- 0. a big hit: a short world dim with a warm tint (only the world darkens, the crystals stay bright)
	Kit.stage({ from = point, hold = 0.18, worldOnly = true, tint = el.Light, desaturate = 0.15 })

	-- 1. frame one: the sun-flare and the main cluster bursting up in 3 frames
	Radiance.flare(point + n * 3, el, 16, { budget = budget })
	Common.disc(point + n * 0.08, n, el.Core, r * 0.8, r * 2.4, 0.08, 0.1)
	Kit.floorLight(point, el.Light, 15, 2.2, 0.7, { budget = budget })
	local crystals: { BasePart } = {}
	local hearts: { BasePart } = {}
	local clusterSize = Vector3.new(1.62, 2.21, 1.13) * (HEIGHT / 2.21)
	local main, mainHeart = quartz("QuartzCluster", el, clusterSize)
	local tilt = CFrame.Angles(math.rad(math.random(-6, 6)), math.random() * math.pi * 2, math.rad(math.random(-6, 6)))
	local standing = Mesh.up(point - n * 0.8, n) * tilt * CFrame.new(0, clusterSize.Y / 2, 0)
	local buried = standing * CFrame.new(0, -clusterSize.Y - 0.5, 0)
	main.CFrame = buried
	main.CastShadow = true
	follow(main, mainHeart)
	table.insert(crystals, main)
	if mainHeart then
		table.insert(hearts, mainHeart)
	end
	local t0 = os.clock()
	Kit.every(function()
		if not main.Parent then
			return false
		end
		local t = os.clock() - t0
		local y
		if t < 0.05 then -- shoots up past its height...
			y = -clusterSize.Y - 0.5 + (clusterSize.Y + 1.4) * (t / 0.05)
		elseif t < 0.14 then -- ...and settles
			y = 0.9 * (1 - (t - 0.05) / 0.09)
		else
			y = 0
		end
		main.CFrame = standing * CFrame.new(0, y, 0)
		follow(main, mainHeart)
		return t < 0.15
	end)

	-- 2. leaning spires stabbing up round it, 30-60 ms apart, each under its own small star
	local nSp = if budget.lod >= 1 then SPIRES elseif budget.lod >= 0.5 then 5 else 3
	for i = 1, nSp do
		local a = (i / nSp) * math.pi * 2 + math.random() * 0.4
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local g = Ground.find(point + out * r * (0.45 + math.random() * 0.4), n, 4) or look
		local len = 4 + math.random() * 4
		local size = Vector3.new(0.85, 3.06, 0.78) * (len / 3.06)
		local skin, heart = quartz("QuartzSpire", el, size)
		skin.CastShadow = true
		local up = (g.normal + out * (0.35 + math.random() * 0.45)).Unit
		local stand = Mesh.along(g.position - g.normal * 0.4 + up * size.Y * 0.5, up, math.random() * 6.28)
		local sunk = stand - up * size.Y * 1.05
		skin.CFrame = sunk
		follow(skin, heart)
		table.insert(crystals, skin)
		if heart then
			table.insert(hearts, heart)
		end
		task.delay(0.03 + i * 0.03 * (0.6 + math.random() * 0.8), function()
			if not skin.Parent then
				return
			end
			Kit.starFlash(g.position + up * 1.5, el.Primary, 4, 2, { pop = false, streak = false })
			local s0 = os.clock()
			Kit.every(function()
				if not skin.Parent then
					return false
				end
				local k = math.clamp((os.clock() - s0) / 0.06, 0, 1)
				skin.CFrame = sunk:Lerp(stand, 1 - (1 - k) ^ 3)
				follow(skin, heart)
				return k < 1
			end)
		end)
	end
	-- the Neon hearts glow white-hot then honey gold (the glassy skins keep their colour); no mesh: the parts glow
	local glow = Kit.crystalGlow((if #hearts > 0 then hearts else crystals) :: any, { el = el, hold = 1.4 })

	-- 3. +35 ms: a spoked halo and a thin ring racing out, gold streak sparks; +60 ms rocks; dust
	local _, att = Common.anchor(CFrame.lookAt(point + n * 1, point + n * 3), 3)
	task.delay(0.035, function()
		Radiance.halo(Mesh.up(point + n * 0.2, n), r * 0.4, r * 2.2, 0.35, el)
		Mesh.play("RingThin", {
			cf = Mesh.up(point + n * 0.12, n),
			scale = Vector3.new(r * 0.5, 4, r * 0.5),
			grow = Vector3.new(5, 0.15, 5),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
		Kit.sparks(att, 40, {
			el = el,
			dir = n,
			spread = 55,
			speed = { 60, 120 },
			life = { 0.2, 0.45 },
			gravity = 70,
			drag = 4,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		Earth.debris(point, n, 7, {
			look = look,
			size = { 0.5, 1.2 },
			speed = { 10, 20 },
			up = { 30, 50 },
			rest = 1.2,
			dust = true,
			budget = budget,
		})
	end)
	Earth.dustRoll(point, n, r * 2.4, { budget = budget, jets = 10 })
	Mesh.rock("Crater", {
		cf = Mesh.up(point + n * 0.05, n),
		scale = Vector3.new(r * 0.75, 1.4, r * 0.75),
		time = HOLD + 0.6,
		hold = 0.85,
	}, look)
	Ground.rubble(point, n, r * 1.4, look, if budget.lod >= 1 then 8 else 4)
	Kit.groundMark("magma", point, n, r * 2.2, { el = el, coolTime = HOLD + 0.5 })

	-- 4. struck bodies flash gold as the crystals reach them
	Earth.struck(point, r, data.caster, { Secondary = el.Primary }, 0.03)

	-- 5. tail: motes and glints hang round them; then white-hot again and they shatter one by one
	task.delay(0.2, function()
		Radiance.motes(point + n * 3, 18, el, { budget = budget })
		Radiance.glints(point + n * 4, 8, el, { budget = budget })
	end)
	task.delay(HOLD - 0.15, function()
		glow:heat(0.15)
	end)
	task.delay(HOLD, function()
		for _, h in ipairs(hearts) do
			h:Destroy()
		end
		-- outermost spires first, the main cluster last
		local order = {}
		for i = #crystals, 1, -1 do
			table.insert(order, crystals[i])
		end
		Kit.removeInOrder(order, 0.04, "ice", { el = el })
		Common.shards(att, 12, el.Secondary, { Speed = NumberRange.new(8, 18) })
		Common.sound("ShardImpact", point)
	end)

	Common.sound("PillarRise", point)
	Common.sound("ShardImpact", point)
	Common.shake(0.85, 0.3, point, 50)
end

-- the hit message for a body (Fx/init.luau BodyHit): a small gold glint on it
function Crystal.hit(point: Vector3, el, data)
	Kit.starFlash(point, el.Primary, 3, 2, { pop = false })
	if data and data.victim then
		Kit.hitOverlay(data.victim, el.Primary, 0.45)
	end
end

return Crystal
