-- Lava Wall look (Epic pilot, Earth + Fire + Wall = a Wall made of Lava, Wizard Combo Spells §6; Strong Burn). Server:
-- Forms/Wall.luau (WallUp, WallCrash) + Forms/MoltenSpill.luau (the spill where it crashes). Look rules: Phase C/E
-- (Docs/VfxReference/KIT.md). Colours: Config Elements.Lava (molten red-orange under black basalt crust). Reuses
-- Lava's pieces (its body Strong Burn status, Fx/Lava.luau; FireReactions emitter presets) but is its own spell
-- (W-038): not a curtain of flame (Fire Wall), not a round pool (Lava), a slab of molten rock that walks forward.
--
-- In plain words, phase by phase:
--   charge   (pose "LavaWall": a deep crouch, both palms pressed toward the ground, then heaved up) the line where
--            the wall will rise splits open: a magma crack running from the middle out to both ends, white-hot
--            then red, the ground bulging with molten bubbles that swell and pop, heat smoke seeping, a red glow
--            growing on the floor.
--   rise     a hard star at the base; the wall is full height on frame one: a slab of glowing molten rock (Neon
--            core) under a cracked black basalt crust (Blender "LavaWallCrust": its seams glow), a rolling molten lip
--            along the top with thick drips running down the front (Blender "LavaWallLip"); molten fire bursting
--            out of the base, rocks thrown up, dust. The crust cools from red-hot to black in the first second.
--   advance  it grinds forward: molten drops falling off the front and hissing, heat smoke and embers rising off
--            the top, little licks of fire along the lip, glowing magma tracks left on the ground behind it;
--            anyone it touches flashes molten orange (once a second at most).
--   crash    the instant it stops it rears and falls forward. Where it lands: a hard star, three crowns of molten
--            lava splashing up along the strip, the crust breaking into black plates thrown forward, molten
--            chunks and sparks, fire rolling over the strip, a short world dim (0.12 s); everyone in the strip
--            flashes. Then the spill: a strip of molten lava under drifting crust plates, glowing and pulsing,
--            bubbles popping, heat smoke and embers, for Crash.Spill.Time seconds; then it cools through dim red
--            to black and sinks away.
--   status   Strong Burn on a body is Lava's (molten patches, fire, drips: Fx/Lava.luau status via ElementFx).
--   hit      a splash of molten drops on the body; it flashes molten orange.
--
-- Interface: LavaWall.charge(data, windUp) (Fx/Charge.luau OWN), up(data) / crash(data, state) (Fx/Wall.luau Own),
-- LavaWall.hit(point, el, data) (BodyHit via Fx/init.luau).

local RunService = game:GetService("RunService")

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local FR = require(script.Parent.FireReactions)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local LavaWall = {}

local CRUST = Vector3.new(2.02, 1.43, 0.32) -- Blender sizes of the two meshes (Tools/VfxMeshes/vfxkit_epic_areas.py)
local LIP = Vector3.new(2.1, 0.74, 0.25)
local RED_HOT = Color3.fromRGB(150, 34, 10) -- the crust while it is still red-hot

local function randomUnit(): Vector3
	local v = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
	return if v.Magnitude > 1e-3 then v.Unit else Vector3.yAxis
end

-- molten drops: bright specks falling with gravity
local function drops(el, props)
	local p = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.3 }, { 1, 0.14 } }),
		Speed = NumberRange.new(0, 1.5),
		Acceleration = Vector3.new(0, -55, 0),
		Lifetime = NumberRange.new(0.4, 0.6),
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

-- every body (never the caster) near a point flashes molten orange (once a second at most per body)
local function overlayAround(center: Vector3, radius: number, caster: Instance?, el)
	for _, body in ipairs(Targets.all()) do
		local r = body ~= caster and Targets.root(body)
		if r and (r.Position - center).Magnitude <= radius then
			FR.overlay(body, el.Primary, 0.45)
		end
	end
end

-- a molten bubble swelling and popping with a little splash (the bubbling ground and the spill)
local function bubble(p: Vector3, s: number, el, lod: number)
	Mesh.play("Blob", {
		cf = CFrame.new(p),
		scale = s * 0.3,
		grow = 1 / 0.3,
		growEase = "in",
		time = 0.28,
		hold = 0.9,
		color = el.Secondary,
		colorTo = el.Primary,
		alpha = { 0, 0.2 },
		cut = true,
	})
	task.delay(0.28, function()
		Kit.starFlash(p, el.Secondary, 1.3 * s, 2, { pop = false, streak = false })
		Kit.sparks(p, 6, { el = el, dir = Vector3.yAxis, spread = 50, speed = { 8, 16 }, gravity = 60, lod = lod })
	end)
end

-- ===== charge: the ground splits where the wall will rise =====

function LavaWall.charge(data, windUp: number)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local aim: Vector3? = data.aim
	local look = if aim then Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z) else Vector3.zero
	if look.Magnitude < 0.5 then
		look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	look = look.Unit
	local center = root.Position + look * spell.Distance
	local g = Ground.find(center + Vector3.new(0, 3, 0), Vector3.yAxis, 12)
	local pos = if g then g.position else center - Vector3.new(0, 3, 0)
	local normal = if g then g.normal else Vector3.yAxis
	local cf = CFrame.lookAt(pos, pos + look)
	local w = spell.Width
	local lod = Kit.budget.lod(pos, Kit.isMine(char))
	local done = false

	-- the magma crack: a thin white-hot seam growing from the middle out to both ends, cooling to red
	local seam = Common.part({
		Size = Vector3.new(0.3, 0.14, 0.5),
		CFrame = cf * CFrame.new(0, 0.07, 0),
		Color = el.Core,
	})
	Common.tween(seam, windUp, { Size = Vector3.new(w, 0.14, 0.7) }, Enum.EasingStyle.Linear)
	Common.tween(seam, windUp, { Color = el.Secondary }, Enum.EasingStyle.Linear)
	Common.cleanup(seam, windUp + 0.4)
	for _, x in ipairs({ -w * 0.32, 0, w * 0.32 }) do
		local p = (cf * CFrame.new(x, 0, 0)).Position
		Kit.groundMark("magma", p + normal, normal, 4.5, { el = el, coolTime = windUp + 1.2 })
	end
	-- the ground bulges: molten bubbles swelling and popping along the line, heat smoke seeping out
	local holder = Common.part({
		Size = Vector3.new(w, 0.3, 1),
		CFrame = cf * CFrame.new(0, 0.3, 0),
		Transparency = 1,
	})
	Common.cleanup(holder, windUp + 2)
	local seep = Common.emitter(
		holder,
		FR.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = if lod > 0.3 then 12 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(12, 12),
			Speed = NumberRange.new(1.5, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 1.2 }, { 1, 3.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.7, 1),
		})
	)
	local spit = Common.emitter(
		holder,
		drops(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 30 * lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(6, 12),
		})
	)
	task.spawn(function()
		local t0 = os.clock()
		while not done and os.clock() - t0 < windUp do
			local p = (cf * CFrame.new((math.random() - 0.5) * w * 0.9, 0.2, (math.random() - 0.5) * 0.8)).Position
			bubble(p, 0.5 + math.random() * 0.5, el, lod)
			task.wait(0.08 + math.random() * 0.06)
		end
	end)
	local light = Kit.floorLight(pos, el.Light, 12, 2, 0.4, { grow = windUp })
	Kit.starFlash(pos + normal * 0.4, el.Secondary, 1.8, 2, { pop = false, streak = false })
	Common.sound("PillarWarn", pos)
	Common.shake(0.12, windUp, pos, 30)

	local handle = {}
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		seep.Enabled = false
		spit.Enabled = false
		if cancelled then -- the crack crusts over
			Kit.popLight(light, true)
			Common.tween(seam, 0.3, { Color = el.Dark, Transparency = 1 })
			Common.sound("CastFizzle", pos)
		else
			Kit.popLight(light)
			seam.Transparency = 1 -- the wall's own base takes over on the same frame
		end
	end
	return handle
end

-- ===== the wall =====

function LavaWall.up(data)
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
	local function keep(p: BasePart?, onGround: boolean?): BasePart?
		if p then
			m.add(p, onGround)
			Common.cleanup(p, life)
			table.insert(parts, p)
		end
		return p
	end

	-- frame one: a hard star at the base
	Kit.starFlash(basePos + Vector3.new(0, 1.5, 0), el.Secondary, 10, 3)

	-- the molten core (Neon), just inside the crust: it shows through the seams and at the edges
	local core = keep(Common.part({
		Size = Vector3.new(w * 0.97, h * 0.96, t * 0.55),
		CFrame = cf * CFrame.new(0, -h * 0.02, 0),
		Color = el.Secondary,
		Transparency = 0.6, -- see-through glow behind the crust, never a solid neon slab
	})) :: BasePart
	-- the basalt crust over it (red-hot on frame one, cooling to black)
	local sx, sy = w / CRUST.X, h / CRUST.Y
	local crust = keep(Mesh.clone("LavaWallCrust", {
		Size = Vector3.new(CRUST.X * sx, CRUST.Y * sy, t * 1.05),
		CFrame = cf,
		Material = Enum.Material.Basalt,
		Color = RED_HOT,
	}))
	if crust then
		Common.tween(crust, 1.1, { Color = el.Dark })
	else -- without the mesh: two dark plates either side of the core so it still reads as crusted rock
		for _, z in ipairs({ -1, 1 }) do
			local plate = keep(Common.part({
				Size = Vector3.new(w * 0.94, h * 0.9, 0.2),
				CFrame = cf * CFrame.new(0, -h * 0.03, z * t * 0.42),
				Material = Enum.Material.Basalt,
				Color = el.Dark,
				Transparency = 0.15,
			}))
			if plate then
				plate.Material = Enum.Material.Basalt
			end
		end
	end
	-- the molten lip rolling along the top with drips down the front (a thin bright accent, not a neon slab)
	local lipSize = Vector3.new(LIP.X * sx, LIP.Y * sy * 0.55, t * 1.25)
	local lip = keep(Mesh.clone("LavaWallLip", {
		Size = lipSize,
		CFrame = cf * CFrame.new(0, h / 2 - lipSize.Y / 2 + 0.25, -t * 0.12),
		Material = Enum.Material.Neon,
		Color = el.Secondary,
		Transparency = 0.25,
	}))
	-- the glowing base line where it meets the ground
	local base = keep(
		Common.part({
			Size = Vector3.new(w + 0.4, 0.3, t + 0.8),
			CFrame = cf * CFrame.new(0, -h / 2 + 0.15, 0),
			Color = el.Core,
			Transparency = 0.1,
		}),
		true
	) :: BasePart
	Common.tween(base, 0.5, { Color = el.Primary })
	-- invisible holders for the particles (they lean and fall with the wall)
	local top = keep(Common.part({
		Size = Vector3.new(w * 0.95, 0.4, t),
		CFrame = cf * CFrame.new(0, h / 2, 0),
		Transparency = 1,
	})) :: BasePart
	local front = keep(Common.part({
		Size = Vector3.new(w * 0.9, h * 0.8, 0.2),
		CFrame = cf * CFrame.new(0, 0, -t / 2 - 0.3),
		Transparency = 1,
	})) :: BasePart

	-- the core glows white-hot a moment, then settles to a slow molten pulse
	local glow = Kit.crystalGlow({ core, lip } :: any, { el = el, hot = 5, flash = 0.06, toColor = 0.3 })
	task.delay(0.4, function()
		glow:stop()
	end)

	-- the rise: molten fire bursting out of the base, rocks thrown up, dust
	local burstHolder = Common.anchor(cf * CFrame.new(0, -h / 2 + 0.6, 0), 3)
	burstHolder.Size = Vector3.new(w, 0.5, t + 1)
	Kit.flipBurst(burstHolder, "FireBurstHD", 10, {
		Shape = Enum.ParticleEmitterShape.Box,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100)),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(25, 25),
		Speed = NumberRange.new(8, 16),
		Drag = 4,
		Size = Common.nseq({ { 0, 3 }, { 0.4, 5.5 }, { 1, 7 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.6),
		LightEmission = 0.5,
	}, { budget = budget })
	task.delay(0.035, function()
		Kit.sparks(burstHolder, 30, {
			el = el,
			dir = Vector3.yAxis,
			spread = 55,
			speed = { 30, 60 },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.26,
			budget = budget,
		})
	end)
	task.delay(0.06, function()
		local g = Ground.find(basePos + Vector3.new(0, 2, 0), Vector3.yAxis, 6)
		Earth.debris(basePos, Vector3.yAxis, 6, {
			look = g,
			size = { 0.5, 1.1 },
			speed = { 6, 14 },
			up = { 26, 40 },
			hot = 2,
			el = el,
			budget = budget,
		})
		Earth.dustRoll(basePos, Vector3.yAxis, w * 0.8, { budget = budget, jets = 6 })
	end)

	-- while it stands: drops falling off the front, heat smoke and embers off the top, licks of fire on the lip
	local rate = math.max(lod, 0.5)
	local list: { ParticleEmitter } = {}
	table.insert(
		list,
		Common.emitter(
			front,
			drops(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = w * 2.2 * lod,
				EmissionDirection = Enum.NormalId.Bottom,
				SpreadAngle = Vector2.new(5, 5),
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			list,
			Common.emitter(
				top,
				FR.smoke(el.Dark, {
					Shape = Enum.ParticleEmitterShape.Box,
					Rate = w * 0.5,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(10, 10),
					Speed = NumberRange.new(3, 6),
					Acceleration = Vector3.new(0, 3, 0),
					Size = Common.nseq({ { 0, h * 0.25 }, { 1, h * 0.6 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.5 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1.1, 1.5),
					ZOffset = -2,
				})
			)
		)
	end
	table.insert(
		list,
		Common.emitter(
			top,
			FR.flame({
				Shape = Enum.ParticleEmitterShape.Box,
				Color = Common.seq(el.Secondary, el.Primary),
				Rate = w * 1.2 * rate,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(10, 10),
				Speed = NumberRange.new(1, 3),
				Acceleration = Vector3.new(0, 4, 0),
				Size = Common.nseq({ { 0, 0.8 }, { 0.5, 1.6 }, { 1, 0.3 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
				LightEmission = 0.4,
			})
		)
	)
	table.insert(
		list,
		Common.emitter(
			top,
			FR.embers(el, {
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = w * 1.4 * lod,
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(30, 30),
				Speed = NumberRange.new(3, 8),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.9, 1.5),
			})
		)
	)
	budget:take("emitters", #list)
	local light = if budget:take("lights", 1) > 0 then Common.light(core, el.Light, w * 1.1, 1.6) else nil
	Common.sound("PillarRise", cf.Position)
	Common.sound("FlameCast", cf.Position)
	Common.shake(0.35, 0.3, basePos, 40)

	-- every frame: the molten pulse; magma tracks behind it while it moves; bodies touching it flash
	local nextMark, nextTouch = 0, 0
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		local age = os.clock() - t0
		if age > 0.4 and core.Parent then
			local s = 0.5 + 0.5 * math.sin(age * 4) * math.sin(age * 2.3 + 1)
			core.Color = el.Primary:Lerp(el.Secondary, 0.35 + 0.45 * s)
			if lip then
				lip.Color = el.Secondary:Lerp(el.Primary, 0.3 + 0.3 * s)
			end
		end
		if light then
			light.Brightness = 1.4 + math.sin(age * 9) * 0.2
		end
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.18
			local at = m.cf() * CFrame.new(0, -h / 2, t / 2 + 0.8) -- just behind it
			for _, x in ipairs({ -w * 0.3, w * 0.05, w * 0.32 }) do
				local p = (at * CFrame.new(x + (math.random() - 0.5) * 2, 0, 0)).Position
				local gl = Ground.find(p + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
				if gl then
					Ground.scorch(gl.position, gl.normal, 2.6 + math.random(), 4, 0.2)
				end
			end
			if math.random() < 0.5 then
				Kit.groundMark("magma", (at * CFrame.new((math.random() - 0.5) * w * 0.6, 1, 0)).Position, nil, 3, {
					el = el,
					budget = budget,
					coolTime = 1.6,
				})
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
		list[1].Enabled = false
		m.crash(d, function()
			conn:Disconnect()
			for _, e in ipairs(list) do
				e.Enabled = false
			end
			LavaWall.spill(d, el, parts, light, mine)
		end)
	end
	return state
end

-- ===== the crash and the spill =====

function LavaWall.spill(d, el, parts: { BasePart }, light: PointLight?, mine: boolean)
	local spell = Common.Config.Spells.List[d.spell] or {}
	local spillCfg = (spell.Crash and spell.Crash.Spill) or { Time = 3 }
	local spillTime: number = spillCfg.Time or 3
	local zone, zw, zl = WallMove.zone(d)
	local cb = Kit.budget.new(zone.Position, mine)
	local fwd = zone.LookVector
	local up = zone.UpVector
	local mid = zone.Position

	-- the wall's own parts go: crust broken into plates, the core and the lip sink into the spill
	for _, p in ipairs(parts) do
		if p.Parent then
			Kit.fade(p, 0.15, { thin = "Y" })
		end
	end
	if light then
		Kit.fade(light, 0.3)
	end

	-- frame 1: a hard star, a short world dim, the floor light
	Kit.starFlash(mid + up * 1.5, el.Secondary, 13, 3)
	Kit.stage({ from = mid, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.3 })
	local spillLight = Kit.floorLight(mid, el.Light, math.min(zw * 1.2, 18), 2.2, spillTime + 0.8, { budget = cb })
	overlayAround(mid, math.max(zw, zl) * 0.6, d.caster, el)
	-- three crowns of molten lava splashing up along the strip
	for i = -1, 1 do
		local p = (zone * CFrame.new(i * zw * 0.32, 0, (math.random() - 0.5) * zl * 0.3)).Position
		Mesh.energy("SplashCrown", {
			cf = Mesh.up(p, up, math.random() * 6),
			scale = Vector3.new(zl * 0.22, zl * 0.2, zl * 0.22),
			grow = Vector3.new(1.5, 1.2, 1.5),
			time = 0.4,
			hold = 0.25,
			alpha = { 0, 1 },
			dark = el.Dark,
		}, el)
	end
	local holder = Common.anchor(zone * CFrame.new(0, 0.6, 0), spillTime + 3)
	holder.Size = Vector3.new(zw, 0.6, zl)
	Kit.flipBurst(holder, "FireBurstHD", 10, {
		Shape = Enum.ParticleEmitterShape.Box,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 160, 100)),
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(45, 45),
		Speed = NumberRange.new(5, 12),
		Drag = 4,
		Acceleration = fwd * 6 + Vector3.new(0, 5, 0),
		Size = Common.nseq({ { 0, 3 }, { 0.4, 6 }, { 1, 8 } }),
		Transparency = Common.nseq({ { 0, 0 }, { 0.6, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.5, 0.75),
		LightEmission = 0.5,
	}, { budget = cb })
	Common.sound("WallBreak", mid)
	Common.sound("SplashCast", mid)
	Common.sound("OrbImpact", mid)
	Common.shake(0.5, 0.3, mid, 45)

	-- +35 ms: molten chunks and black crust plates thrown forward, streak sparks
	task.delay(0.035, function()
		Kit.sparks(mid + up, 40, {
			el = el,
			dir = (fwd + up).Unit,
			spread = 70,
			speed = { 35, 75 },
			life = { 0.25, 0.5 },
			gravity = 80,
			size = 0.26,
			budget = cb,
		})
		local n = if cb.lod >= 1 then 8 elseif cb.lod >= 0.5 then 5 else 2
		for _ = 1, n do
			local p = (zone * CFrame.new((math.random() - 0.5) * zw, 0.6, (math.random() - 0.5) * zl)).Position
			local out = (up + fwd * 0.6 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)).Unit
			local plate = math.random() < 0.5 and Mesh.has("CrustPlate")
			Mesh.play(if plate then "CrustPlate" else "EmberChunk", {
				cf = CFrame.new(p) * Mesh.randomTurn(),
				scale = if plate then 0.8 + math.random() * 0.6 else 0.4 + math.random() * 0.5,
				vel = out * (18 + math.random() * 18),
				gravity = 90,
				drag = 0.5,
				spin = randomUnit() * 14,
				time = 0.9 + math.random() * 0.4,
				hold = 0.75,
				color = if plate then el.Dark else el.Secondary,
				colorTo = el.Primary:Lerp(el.Dark, 0.7),
				material = if plate then Enum.Material.Basalt else nil,
				alpha = { 0, 1 },
			})
		end
	end)
	-- +60 ms: a thin ring racing out over the ground
	task.delay(0.06, function()
		Mesh.play("RingThin", {
			cf = Mesh.up(mid + up * 0.15, up),
			scale = Vector3.new(2, 4, 2),
			grow = Vector3.new(zw * 0.5, 0.15, zw * 0.5),
			time = 0.3,
			hold = 0.1,
			color = el.Secondary,
			alpha = { 0, 1 },
		})
	end)

	-- the spill: molten lava (Neon slab) under drifting crust plates, glowing and pulsing
	local look = Ground.find(mid + up, up, 4)
	local floor = if look then look.position else mid
	local n = if look then look.normal else up
	local flat = CFrame.fromMatrix(floor + n * 0.08, zone.RightVector, n)
	local pool = Common.part({
		Size = Vector3.new(zw * 0.95, 0.14, zl * 0.9),
		CFrame = flat,
		Color = el.Secondary,
		Transparency = 0.6,
	})
	Common.cleanup(pool, spillTime + 2.5)
	local plates: { BasePart } = {}
	if Mesh.has("LavaPool") then
		local tiles = math.max(2, math.floor(zw / zl + 0.5) + 1)
		for i = 1, tiles do
			local x = ((i - 0.5) / tiles - 0.5) * zw * 0.95
			local p = Mesh.clone("LavaPool", {
				Size = Vector3.new(zw / tiles * 1.25, 0.6, zl * 1.0),
				CFrame = flat * CFrame.new(x, 0.25, 0) * CFrame.Angles(0, math.random() * 0.4 - 0.2, 0),
				Material = Enum.Material.Basalt,
				Color = el.Dark,
			})
			if p then
				Common.cleanup(p, spillTime + 2.5)
				table.insert(plates, p)
			end
		end
	end
	local glow = Kit.crystalGlow(pool, { el = el, hot = 5, flash = 0.06, toColor = 0.3 })
	local pad = Common.part({ Size = Vector3.new(zw * 0.9, 0.2, zl * 0.85), CFrame = flat + n * 0.5, Transparency = 1 })
	Common.cleanup(pad, spillTime + 3)
	local rise = Common.emitter(
		pad,
		FR.smoke(el.Dark, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 7 * math.max(cb.lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(10, 10),
			Speed = NumberRange.new(2, 4),
			Acceleration = Vector3.new(0, 2, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1.4, 2),
		})
	)
	local embers = Common.emitter(
		pad,
		FR.embers(el, {
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = 16 * cb.lod,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Speed = NumberRange.new(2, 6),
			Acceleration = Vector3.new(0, 2, 0),
			Lifetime = NumberRange.new(0.8, 1.5),
		})
	)
	local licks = Common.emitter(
		pad,
		FR.flame({
			Shape = Enum.ParticleEmitterShape.Box,
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 10 * math.max(cb.lod, 0.5),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(5, 5),
			Speed = NumberRange.new(1, 2),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 0.5, 1.5 }, { 1, 0.2 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
			LightEmission = 0.4,
		})
	)
	local tEnd = os.clock() + spillTime
	local t0 = os.clock()
	task.delay(0.4, function()
		glow:stop()
		Kit.every(function()
			if os.clock() > tEnd or not pool.Parent then
				return false
			end
			local age = os.clock() - t0
			local s = 0.5 + 0.5 * math.sin(age * 3)
			pool.Color = el.Primary:Lerp(el.Secondary, s * 0.6)
			for i, p in ipairs(plates) do -- the crust plates drift slowly on the molten rock
				if p.Parent then
					p.CFrame = p.CFrame
						* CFrame.new(math.sin(age * 0.7 + i) * 0.004, 0, math.cos(age * 0.5 + i) * 0.004)
				end
			end
			return true
		end)
	end)
	task.spawn(function()
		while os.clock() < tEnd - 0.4 do
			local p = (flat * CFrame.new((math.random() - 0.5) * zw * 0.85, 0.35, (math.random() - 0.5) * zl * 0.8)).Position
			bubble(p, 0.5 + math.random() * 0.6, el, cb.lod)
			task.wait(0.2 + math.random() * 0.2)
		end
	end)
	-- magma cracks at the edges of the spill, cooling with it
	for _, x in ipairs({ -0.5, 0.5 }) do
		Kit.groundMark("magma", (zone * CFrame.new(x * zw, 1, 0)).Position, nil, zl * 0.7, {
			el = el,
			budget = cb,
			coolTime = spillTime + 1,
		})
	end
	-- the end: the lava cools through dim red to near-black and sinks away
	task.delay(spillTime, function()
		rise.Enabled = false
		embers.Enabled = false
		licks.Enabled = false
		Common.tween(pool, 1.2, { Color = el.Dark })
		task.delay(1.3, function()
			Kit.fade(pool, 0.6, { thin = "Y" })
			for _, p in ipairs(plates) do
				Common.tween(p, 0.8, { CFrame = p.CFrame * CFrame.new(0, -0.6, 0), Transparency = 1 })
			end
		end)
		if spillLight then
			Kit.fade(spillLight, 1)
		end
	end)
end

function LavaWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

-- ===== a struck body =====

function LavaWall.hit(point: Vector3, el, data)
	local lod = Kit.budget.lod(point, Kit.isMine(nil, data and data.victim))
	local _, att = Common.anchor(CFrame.new(point), 1.5)
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
	Common.burst(
		att,
		Kit.budget.count(12, lod),
		drops(el, {
			SpreadAngle = Vector2.new(180, 180),
			Speed = NumberRange.new(8, 16),
		})
	)
	Common.burst(
		att,
		Kit.budget.count(3, lod),
		FR.smoke(el.Dark, {
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, 4, 0),
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	if data and data.victim then
		FR.overlay(data.victim, el.Primary, 0.45)
	end
end

return LavaWall
