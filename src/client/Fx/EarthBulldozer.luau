-- Earth Bulldozer look (Epic, Element + Technique: Dash + Earth + Wall, Source "Ground", pose "EarthBulldozer";
-- Epic pilot 2026-12-10). "Wall that moves forward, pushing everyone, in Earth. Adds Launch." Server: Forms/Wall
-- with a long Advance (it ploughs forward carrying everyone in front along, hurting each once) and a Crash that,
-- with the Launch effect, throws everyone in front up into the air. WallMove moves the drawing with the server's
-- wall (same formula). Earth's look language (Fx/Earth.luau): heavy real rock in the ground's colour with molten
-- gold in its seams (white-hot -> gold -> amber -> ember), pale warm dust.
--
-- Charge (Charge.luau OWN -> charge): the stomp stance; molten cracks creep out under the feet and stones lift
--   (Earth.groundCharge), and a molten crack line races across the floor where the rampart will rise, getting
--   brighter, with gold specks spitting out of it.
-- Rise (Fx/Wall.luau Own -> up): a hard gold star along the line; the ground splits and a RAMPART of heaped,
--   broken rock blocks (Blender "EpicRampart", molten seams "EpicRampartCore") bursts up with a jolt, raked forward
--   like a plough prow; rocks thrown up off its top, sparks, a dust kick rolling out both ways.
-- Drive: it ploughs forward: the seams breathe (glowing brighter while it shoves), a molten cutting edge grinds
--   along its toe throwing gold sparks, a bow wave of dust and clods rolling ahead, rubble shoved aside at both
--   ends, two cooling crack furrows and a dark scar cut behind it, boulders tumbling off its top; everyone it
--   scoops up flashes gold.
-- Upheaval (server "WallCrash", W-040 crash + Launch): it stops dead and the seams flare white; it shudders and
--   rears (the Fall time), then the ground in front ERUPTS: a ridge of stone spikes (SpikeCluster) thrusts up
--   across the crash zone (the thing that throws everyone into the air), the rampart bursts into molten chunks
--   flung high, a short world dim, crack lines racing ahead, a gouge, dust columns and a dust roll, bodies in front
--   flash gold; then the spikes and the rubble sink back into the ground.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local EarthBulldozer = {}

local DEPTH = 3.4 -- studs: the rampart is drawn deeper than the server's wall (it reads as a heap, not a slab)

-- Playtest review 2026-12-10: the rampart read as a glowing white/cream block. Cause: "EpicRampartCore" is the
-- convex hull of the raked, terraced blocks, so at the shared 0.94 inset its flat front face sits IN FRONT of the
-- recessed courses and covered the whole face in Neon. So this spell builds its own rampart: dark earth-brown stone
-- lit by the sun, and the hull squashed thin and pushed back inside it (checked in Studio from front, back and
-- above), so the glow only shows as thin warm seams between the blocks. The seams run warm (light amber -> amber ->
-- dull ember, never white); only the crash flashes them white for a moment.
local SEAM_INSET = Vector3.new(0.92, 0.86, 0.3) -- core size / rock size
local SEAM_SHIFT = CFrame.new(0, -0.2, 0.3) -- down and back inside the heap (the prow is the -Z side)
local STONE = Color3.fromRGB(92, 78, 62) -- dark earth-brown stone
local SEAM_AMBER = Color3.fromRGB(232, 112, 36)
local SEAM_EMBER = Color3.fromRGB(96, 40, 16) -- a cooled seam: no longer Neon
local WHITE = Color3.new(1, 1, 1)

-- The rampart: rock + its seam core and a heat handle. heat 1 = light amber, ~0.5 amber, < 0.2 a dull ember.
-- handle.reheat(level) bumps the heat; handle.flare() flashes the seams white for 0.1 s (the crash only).
local function rampart(cf: CFrame, size: Vector3, look, el)
	local mat = Enum.Material.Slate
	local m = look and look.material
	if m == Enum.Material.Basalt or m == Enum.Material.Rock or m == Enum.Material.Sandstone then
		mat = m
	end
	local col = STONE
	local c: Color3? = look and look.color
	if c then
		local _, sat, val = c:ToHSV()
		if sat < 0.35 and val > 0.2 then
			col = STONE:Lerp(c, 0.25) -- a natural ground only tints it
		end
	end
	local rock = Mesh.clone("EpicRampart", { Material = mat, Color = col, CFrame = cf })
	if rock then
		rock.Size = size
	else
		rock = Common.part({ Size = size, CFrame = cf, Material = mat, Color = col }) :: any
	end
	rock.CastShadow = true
	local core = Mesh.clone("EpicRampartCore", { Material = Enum.Material.Neon, Color = el.Light, CFrame = cf })
	if not core then
		return rock, nil
	end
	local heat, white = 1, 0
	local handle = {}
	function handle.reheat(level: number)
		heat = math.max(heat, level)
	end
	function handle.flare()
		white = 0.1
		heat = 1
	end
	Kit.every(function(dt)
		if not core.Parent then
			return false
		end
		if not rock.Parent then
			core:Destroy()
			return false
		end
		heat = math.max(heat - dt * 0.35, 0)
		white = math.max(white - dt, 0)
		local colour, neon
		if white > 0 then
			colour, neon = WHITE, true
		elseif heat > 0.5 then
			colour, neon = SEAM_AMBER:Lerp(el.Light, (heat - 0.5) / 0.5), true
		elseif heat > 0.2 then
			colour, neon = SEAM_EMBER:Lerp(SEAM_AMBER, (heat - 0.2) / 0.3), true
		else
			colour, neon = SEAM_EMBER, false
		end
		core.Color = colour
		local want = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if core.Material ~= want then
			core.Material = want
		end
		core.Size = rock.Size * SEAM_INSET
		core.CFrame = rock.CFrame * SEAM_SHIFT
		core.Transparency = rock.Transparency
		return true
	end)
	return rock, handle
end

-- ===== charge =====

function EarthBulldozer.charge(data, windUp: number)
	local base = Earth.groundCharge(data, windUp, { stones = 8, reach = 4, ring = 2.8 })
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return base
	end
	local el, spell = Common.element(data.spell)
	local lv = root.CFrame.LookVector
	local fwd = Vector3.new(lv.X, 0, lv.Z)
	fwd = if fwd.Magnitude > 1e-3 then fwd.Unit else Vector3.zAxis
	local right = fwd:Cross(Vector3.yAxis)
	local at = root.Position + fwd * spell.Distance
	local g = Earth.ground(at, 8)
	local floor = if g then g.position else at - Vector3.new(0, 3, 0)
	-- the line where it will rise: cracks racing out both ways from the middle at half the charge
	local cancelled = false
	task.delay(windUp * 0.35, function()
		if cancelled then
			return
		end
		local w = spell.Width
		Earth.crackRun(floor, right, w / 2 + 1, el, { time = windUp * 0.5, width = 0.22, cool = windUp + 1, life = 2 })
		Earth.crackRun(floor, -right, w / 2 + 1, el, { time = windUp * 0.5, width = 0.22, cool = windUp + 1, life = 2 })
		-- gold specks spitting out of the line
		local _, att = Common.anchor(CFrame.new(floor + Vector3.new(0, 0.3, 0)), windUp + 0.5)
		local holder = att.Parent :: BasePart
		holder.Size = Vector3.new(w, 0.2, 0.4)
		holder.CFrame = CFrame.lookAt(floor + Vector3.new(0, 0.3, 0), floor + Vector3.new(0, 0.3, 0) + fwd)
		local specks = Common.emitter(holder, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0 } }),
			Speed = NumberRange.new(3, 8),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			Acceleration = Vector3.new(0, -20, 0),
			Lifetime = NumberRange.new(0.3, 0.6),
			Rate = 40,
		})
		task.delay(windUp * 0.65 + 0.05, function()
			specks.Enabled = false
		end)
	end)
	return {
		stop = function(c: boolean)
			cancelled = cancelled or c
			if base then
				base.stop(c)
			end
		end,
	}
end

-- ===== the rampart =====

function EarthBulldozer.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local char: Model? = data.caster
	local w, h = size.X, size.Y
	local m = WallMove.new(data)
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local look = Ground.find(bottom.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
		or { position = bottom.Position, normal = Vector3.yAxis, color = Earth.ROCK, material = Enum.Material.Slate }
	local n: Vector3 = look.normal
	local right = bottom.RightVector
	local fwd = cf.LookVector
	local budget = Kit.budget.new(bottom.Position, Kit.isMine(char))
	local lod = budget.lod
	local state = { mover = m, crashed = false }

	-- 1. frame one: the ground splits along the line, a hard gold star, the floor light
	Earth.crackRun(bottom.Position, right, w / 2 + 2, el, { time = 0.08, width = 0.26, cool = 1.6, life = 2.5 })
	Earth.crackRun(bottom.Position, -right, w / 2 + 2, el, { time = 0.08, width = 0.26, cool = 1.6, life = 2.5 })
	Kit.starFlash(bottom.Position + n * 1.5, el.Primary, math.min(w, 14), 3)
	Kit.floorLight(bottom.Position, el.Light, 16, 2.4, 0.6, { budget = budget })

	-- 2. the rampart (heaped rock blocks, molten seams), bursting up with a jolt
	local rock, heat = rampart(bottom * CFrame.new(0, -h, 0), Vector3.new(w * 1.04, h * 1.05, DEPTH), look, el)
	local zOff = -(DEPTH - size.Z) * 0.2 -- its prow sits a little ahead of the server wall's face
	local function place(y: number)
		rock.CFrame = m.vis() * CFrame.new(0, -h + y, zOff)
	end
	local rising = true
	local t0 = os.clock()
	place(0)
	Kit.every(function()
		if not rising then
			return false
		end
		local k = os.clock() - t0
		local y
		if k < 0.08 then
			y = (k / 0.08) * h * 1.15
		elseif k < 0.2 then
			y = h * (1.15 - 0.15 * ((k - 0.08) / 0.12))
		else
			y = h
		end
		if rock.Parent then
			place(y)
		end
		if y == h then
			rising = false
			if rock.Parent then
				m.add(rock, false, true)
			end
			return false
		end
		return true
	end)
	Common.cleanup(rock, duration + 6)

	-- +35 ms sparks off the top, +60 ms rocks thrown up, dust kicked out both ways
	task.delay(0.035, function()
		for _, x in ipairs({ -w * 0.35, 0, w * 0.35 }) do
			Kit.sparks((bottom * CFrame.new(x, h * 0.6, 0)).Position, 12, {
				el = el,
				dir = n,
				spread = 45,
				speed = { 40, 80 },
				life = { 0.2, 0.4 },
				gravity = 80,
				budget = budget,
			})
		end
	end)
	task.delay(0.06, function()
		for _, x in ipairs({ -w * 0.3, 0, w * 0.3 }) do
			Earth.debris((bottom * CFrame.new(x, h * 0.4, 0)).Position, n, 3, {
				look = look,
				size = { 0.6, 1.4 },
				speed = { 6, 14 },
				up = { 30, 50 },
				hot = if x == 0 then 1 else 0,
				el = el,
				dust = true,
				budget = budget,
			})
		end
	end)
	Earth.dustRoll(bottom.Position, n, w * 0.6, { jets = 12, budget = budget })
	Earth.struck(bottom.Position, w / 2, char, el, 0.05)
	Common.shake(0.6, 0.25, cf.Position, 45)
	Common.sound("PillarRise", cf.Position)
	Common.sound("WallUp", cf.Position)

	-- 3. the drive: a molten cutting edge grinding along its toe, a bow wave of dust and clods ahead, rubble shoved
	-- aside, cooling furrows and a dark scar behind, boulders tumbling off its top; scooped bodies flash gold
	local toe, toeAtt = Common.anchor(bottom, duration + 1)
	toe.Size = Vector3.new(w, 0.2, 0.4)
	toeAtt:Destroy()
	local grind = Common.emitter(toe, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.16 }, { 1, 0.03 } }),
		Speed = NumberRange.new(16, 32),
		SpreadAngle = Vector2.new(40, 40),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -70, 0),
		Lifetime = NumberRange.new(0.15, 0.35),
		Rate = 0,
	})
	local edge = Common.part({ Size = Vector3.new(w, 0.12, 0.25), CFrame = bottom, Color = el.Light })
	Common.cleanup(edge, duration + 1)
	local furrowL = bottom.Position - right * (w * 0.4)
	local furrowR = bottom.Position + right * (w * 0.4)
	local scooped: { [Instance]: boolean } = {}
	local driving = false
	local nextMark, nextBoulder = 0, 0.3
	Kit.every(function(dt, age)
		if state.crashed or not rock.Parent then
			grind.Enabled = false
			if edge.Parent then
				Kit.fade(edge, 0.2, { thin = "Y" })
			end
			return false
		end
		local c = m.cf()
		local foot = c * CFrame.new(0, -h / 2, -DEPTH / 2 + zOff + 0.2)
		toe.CFrame = foot * CFrame.Angles(math.rad(-55), 0, 0)
		edge.CFrame = foot * CFrame.new(0, 0.08, 0)
		edge.Color = SEAM_AMBER:Lerp(el.Light, 0.5 + 0.5 * math.sin(age * 22)) -- warm, never cream-white
		local moving = m.moving()
		if moving ~= driving then
			driving = moving
			grind.Rate = if moving then 140 * lod else 0
		end
		if not moving then
			return age < duration + 3
		end
		-- the seams breathe brighter while it shoves (reheated now and then, never a steady glow)
		if heat and age > 0.3 and math.random() < dt * 1.2 then
			heat.reheat(0.75)
		end
		nextMark -= dt
		if nextMark <= 0 then
			nextMark = if lod >= 1 then 0.12 else 0.2
			local g = Ground.find(foot.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
			if g then
				for _, x in ipairs({ -w / 2 - 0.8, w / 2 + 0.8 }) do
					Ground.rubble((c * CFrame.new(x, -h / 2, 0)).Position, g.normal, 1.4, g, 2)
				end
				Ground.scorch((c * CFrame.new(0, -h / 2, DEPTH / 2)).Position, g.normal, w * 0.4, 3, 0.5)
				-- the bow wave: dust rolling ahead, clods thrown forward
				local _, a = Common.anchor(foot * CFrame.new(0, 0.6, -0.8), 1.6)
				local hd = a.Parent :: BasePart
				hd.Size = Vector3.new(w, 0.6, 0.6)
				Common.burst(
					hd,
					Kit.budget.count(5, lod),
					Earth.dustProps({
						Color = ColorSequence.new(Earth.DUST:Lerp(g.color, 0.3)),
						Size = Common.nseq({ { 0, 2 }, { 1, 5.5 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.35 }, { 1, 1 } }),
						Speed = NumberRange.new(8, 16),
						EmissionDirection = Enum.NormalId.Front,
						SpreadAngle = Vector2.new(35, 25),
						Drag = 2.5,
						Lifetime = NumberRange.new(0.8, 1.1),
					})
				)
				if math.random() < 0.5 then
					Earth.debris((foot * CFrame.new((math.random() - 0.5) * w, 0, -0.6)).Position, g.normal, 1, {
						look = g,
						dir = fwd,
						size = { 0.4, 0.9 },
						speed = { 10, 18 },
						up = { 10, 20 },
						rest = 0.8,
						budget = budget,
					})
				end
			end
		end
		-- two cooling crack furrows cut behind the ends
		local l = (c * CFrame.new(-w * 0.4, -h / 2, DEPTH / 2)).Position
		local r = (c * CFrame.new(w * 0.4, -h / 2, DEPTH / 2)).Position
		if (l - furrowL).Magnitude > 3 then
			Earth.crackRun(furrowL, l - furrowL, (l - furrowL).Magnitude, el, {
				time = 0.05,
				width = 0.2,
				cool = 1.2,
				life = 2.2,
				twigs = 0.15,
			})
			Earth.crackRun(furrowR, r - furrowR, (r - furrowR).Magnitude, el, {
				time = 0.05,
				width = 0.2,
				cool = 1.2,
				life = 2.2,
				twigs = 0.15,
			})
			furrowL, furrowR = l, r
		end
		-- boulders tumbling off its top
		nextBoulder -= dt
		if nextBoulder <= 0 and lod >= 0.5 then
			nextBoulder = 0.35 + math.random() * 0.25
			local top = (c * CFrame.new((math.random() - 0.5) * w * 0.8, h * 0.45, 0)).Position
			local side = if math.random() < 0.5 then -right else right
			Earth.debris(top, n, 1, {
				look = look,
				chunks = true,
				dir = side + fwd * 0.6,
				size = { 0.9, 1.5 },
				speed = { 6, 12 },
				up = { 6, 12 },
				rest = 0.9,
				dust = true,
				budget = budget,
			})
		end
		-- anyone scooped up by the prow (look only: the server decides the hit)
		for _, victim in ipairs(Targets.all()) do
			local vr = victim ~= char and not scooped[victim] and Targets.root(victim)
			if vr then
				local p = c:PointToObjectSpace(vr.Position)
				if
					p.Z <= size.Z / 2
					and p.Z >= -(size.Z / 2 + 3)
					and math.abs(p.X) <= w / 2 + 1
					and math.abs(p.Y) <= h / 2 + 3
				then
					scooped[victim] = true
					Kit.hitOverlay(victim :: Model, el.Secondary, 0.45)
					Kit.starFlash(vr.Position, el.Primary, 4, 2, { pop = false })
					Earth.debris(vr.Position - Vector3.new(0, 2.5, 0), n, 2, {
						look = look,
						dir = fwd,
						size = { 0.4, 0.8 },
						up = { 14, 24 },
						budget = budget,
					})
				end
			end
		end
		return true
	end)

	-- 4. the upheaval
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if rising then
			rising = false
			if rock.Parent then
				place(h)
				m.add(rock, false, true)
			end
		end
		-- it stops dead: the seams flare white-hot and it shudders, rearing a little (the server's Fall time)
		if heat then
			heat.flare() -- the one white moment: the crash
		end
		local fall = math.max(d.fall or 0.4, 0.15)
		local wall = d.cframe or m.cf()
		m.stop()
		local base = rock.CFrame
		Kit.starFlash((wall * CFrame.new(0, -h / 2 + 0.6, -size.Z / 2)).Position, el.Core, math.min(w, 12), 2)
		Kit.every(function(_dt, t)
			if not rock.Parent then
				return false
			end
			local k = math.clamp(t / fall, 0, 1)
			local shake = (1 - k * 0.3) * 0.22
			rock.CFrame = base
				* CFrame.new((math.random() - 0.5) * shake, 0.6 * k + (math.random() - 0.5) * shake, 0)
				* CFrame.Angles(0.12 * k, 0, 0)
			return k < 1
		end)
		Common.sound("PillarWarn", wall.Position)
		task.delay(fall, function()
			EarthBulldozer.erupt(d, el, rock, look, wall)
		end)
	end
	return state
end

-- The ground in front erupts (the Launch): a ridge of stone spikes thrusting up across the crash zone, the rampart
-- bursting into molten chunks flung high, cracks racing ahead, dust; then everything sinks away.
function EarthBulldozer.erupt(d, el, rock: BasePart, look, wall: CFrame)
	local size: Vector3 = d.size
	local zone, zw, zl = WallMove.zone({ size = size, reach = d.reach, cframe = wall })
	local pos = zone.Position
	local g = Ground.find(pos + Vector3.new(0, 2, 0), Vector3.yAxis, 6) or look
	local up: Vector3 = g.normal
	local fwd = zone.LookVector
	local right = zone.RightVector
	local budget = Kit.budget.new(pos, Kit.isMine(d.caster))
	local lod = budget.lod

	-- frame one: a hard star along the zone, a short world dim, the floor light
	for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
		Kit.starFlash((zone * CFrame.new(x, 1.2, 0)).Position, el.Primary, 9, 3, { pop = x < 0 })
	end
	Kit.stage({ from = pos, hold = 0.12, worldOnly = true, tint = el.Light })
	Kit.floorLight(pos, el.Light, 16, 2.6, 0.7, { budget = budget })
	Common.disc(g.position + up * 0.08, up, el.Core, 3, zw * 0.9, 0.08, 0.15)

	-- the spike ridge: stone spikes thrusting up in two staggered rows across the zone, a hot crack under each
	local mat, col = Earth.rockLook(g)
	local spikes: { BasePart } = {}
	local rows = if lod >= 1 then { -0.25, 0.25 } else { 0 }
	local per = if lod >= 1 then 6 else 4
	for ri, rz in ipairs(rows) do
		for i = 1, per do
			local x = ((i - 0.5) / per - 0.5) * zw + (math.random() - 0.5) * 1.2 + (ri - 1.5) * 0.8
			local p = (zone * CFrame.new(x, 0, rz * zl)).Position
			local gg = Ground.find(p + up * 2, up, 5)
			local foot = if gg then gg.position else p
			local tall = 3 + math.random() * 2.5
			local spike = Mesh.clone(
				"SpikeCluster",
				{ Material = mat, Color = col:Lerp(Color3.new(), math.random() * 0.15) }
			) or Mesh.clone("RockSpike", { Material = mat, Color = col })
			if spike then
				local s = tall / spike.Size.Y
				spike.Size *= s
				spike.CastShadow = true
				local lean = CFrame.Angles(-0.35 - math.random() * 0.2, 0, (math.random() - 0.5) * 0.5) -- leaning forward
				local final = CFrame.lookAt(foot, foot + fwd) * lean * CFrame.new(0, spike.Size.Y * 0.38, 0)
				local start = final - up * spike.Size.Y
				spike.CFrame = start
				table.insert(spikes, spike)
				local delay = 0.015 * i + 0.03 * (ri - 1)
				task.delay(delay, function()
					Kit.every(function(_dt, t)
						if not spike.Parent then
							return false
						end
						local k = math.clamp(t / 0.07, 0, 1)
						local over = if k < 1 then k * 1.12 else 1.12 - 0.12 * math.clamp((t - 0.07) / 0.1, 0, 1)
						spike.CFrame = start:Lerp(final, over)
						return t < 0.17
					end)
					Earth.crackRun(foot, fwd + right * (math.random() - 0.5), 2 + math.random() * 2, el, {
						time = 0.08,
						width = 0.16,
						cool = 1.2,
						twigs = 0.2,
					})
				end)
			end
		end
	end
	-- the rampart bursts into molten chunks flung high
	local rp = rock.Position
	if rock.Parent then
		Kit.fade(rock, 0.12, { thin = "Y" })
	end
	task.delay(0.03, function()
		for _, x in ipairs({ -zw * 0.35, 0, zw * 0.35 }) do
			Earth.debris(rp + right * x, up, 4, {
				look = g,
				chunks = true,
				dir = fwd,
				size = { 0.9, 2 },
				speed = { 10, 22 },
				up = { 45, 70 },
				hot = 2,
				el = el,
				dust = true,
				budget = budget,
			})
		end
		Kit.sparks(pos + up * 1.5, 34, {
			el = el,
			dir = up,
			spread = 60,
			speed = { 50, 100 },
			life = { 0.25, 0.45 },
			gravity = 90,
			budget = budget,
		})
	end)
	-- the ground: a gouge, crack lines racing ahead, dust columns up through the spikes, dust rolling out
	Kit.groundMark(
		"gouge",
		pos,
		up,
		math.max(zl, 9),
		{ el = el, dark = Earth.ASH, dir = fwd, coolTime = 2.2, budget = budget }
	)
	Earth.cracksOut(pos, math.max(zw, zl) * 0.75, if lod >= 1 then 7 else 4, el, 0.25, { cool = 1.6 })
	for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
		Earth.dustColumn((zone * CFrame.new(x, 0, 0)).Position, up, 2.4, { count = 6, budget = budget })
	end
	Earth.dustRoll(pos, up, zw * 0.75, { jets = 14, budget = budget, life = 1.6 })
	Mesh.play("ShockFront", {
		cf = Mesh.up(g.position + up * 0.1, up),
		scale = Vector3.new(zw * 0.08, 3, zw * 0.08),
		grow = Vector3.new(5.5, 0.6, 5.5),
		time = 0.35,
		hold = 0,
		color = Earth.DUST:Lerp(g.color, 0.4),
		material = Enum.Material.SmoothPlastic,
		alpha = { 0.45, 1 },
	})
	Earth.struck(pos, math.max(zw, zl) / 2 + 1, d.caster, el, 0.05)
	Common.shake(1, 0.45, pos, 60)
	Common.sound("SlamImpact", pos)
	Common.sound("WallBreak", pos)
	-- the spikes stand a moment, then sink back (one after another)
	for i, s in ipairs(spikes) do
		Earth.sink(s, 1.3 + i * 0.04, 0.6)
	end
end

function EarthBulldozer.crash(data, state)
	if state and state.crash then
		state.crash(data)
	elseif data then
		-- no state (joined late): only the upheaval
		local el = Common.element(data.spell)
		local look = Ground.find(data.cframe.Position, Vector3.yAxis, 8)
			or {
				position = data.cframe.Position,
				normal = Vector3.yAxis,
				color = Earth.ROCK,
				material = Enum.Material.Slate,
			}
		local dummy = Instance.new("Part")
		dummy.CFrame = data.cframe
		task.delay(data.fall or 0.4, function()
			EarthBulldozer.erupt(data, el, dummy, look, data.cframe)
			dummy:Destroy()
		end)
	end
	if data then
		Common.sound("PillarRise", data.cframe.Position)
	end
end

return EarthBulldozer
