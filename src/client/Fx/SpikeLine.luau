-- Spike Line look (Earth + Beam, W-038, Source RightHand; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   molten gold gathers in the right hand, chips fly up onto it (Earth.handCharge, through Fx/Charge.luau);
--            at the feet the ground trembles: pebbles hop, dust curls, and a glowing crack starts to open forward
--            along the aim.
--   fire     a gold star at the hand and a molten crack line races out along the ground under the beam (white-hot
--            at its front, cooling gold -> amber -> ember behind). Jagged stone spikes (kit StoneSpikeA/B/C, in the
--            ground's own colour) erupt one after another behind its front, leaning forward along the line and a
--            little to either side; each gets a tiny 2-frame star at its foot, a DustBurst puff and grit, and every
--            other one throws real rocks that bounce and settle. Where the line ends a spike cluster (Blender
--            "SpikeCluster") tears up: a hard star, a short floor light, a gouge with glowing cracks, dust rolling
--            out, bouncing debris; bodies along the line flash gold.
--   hold     while the beam lasts the spikes jolt up again on each pulse and shake dust off.
--   end      the spikes sink back in a ripple from the caster outward, crumbling into rubble and dust.
-- Interface: Fx/Beam.luau (cast(data) through BeamRig) and Fx/Charge.luau (charge).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeamRig = require(script.Parent.BeamRig)
local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local SpikeLine = {}

local STEP = 2.3 -- studs between spikes
local RACE = 0.32 -- seconds the crack takes to reach the end of the line
local BASE = { StoneSpikeA = 1.4348, StoneSpikeB = 1.1197, StoneSpikeC = 1.2692 } -- studs below the centre
local KIT_H = { StoneSpikeA = 2.8697, StoneSpikeB = 2.2393, StoneSpikeC = 2.5383 }

type Spike = {
	part: BasePart,
	up: CFrame, -- standing (its base at the ground point)
	down: CFrame, -- sunk under the ground
	ground: any,
	h: number,
	done: boolean?, -- (the big end spike: already erupted)
	cluster: boolean?,
}

-- One spike out of the ground at `look` leaning toward `fwd`. scale 1 = the kit size (~2.5 studs tall).
-- cluster: the Blender spike cluster instead (the end of the line).
local function spike(look, fwd: Vector3, scale: number, cluster: boolean?): Spike?
	local name = if cluster and Mesh.has("SpikeCluster")
		then "SpikeCluster"
		else ({ "StoneSpikeA", "StoneSpikeB", "StoneSpikeC" })[math.random(1, 3)]
	local mat, col = Earth.rockLook(look)
	local p = Mesh.clone(name, { Material = mat, Color = col })
	if not p then
		return nil
	end
	p.Size *= scale
	p.CastShadow = true
	local n: Vector3 = look.normal
	local side = fwd:Cross(n)
	side = if side.Magnitude > 0.05 then side.Unit else Vector3.xAxis
	-- lean forward along the line (and a little sideways), turned to a random facet
	local lean = math.rad(if cluster then 10 else 18 + math.random() * 16)
	local sideLean = math.rad((math.random() * 2 - 1) * 14)
	local tilt = CFrame.fromAxisAngle(side, -lean) * CFrame.fromAxisAngle(fwd, sideLean)
	local upDir = tilt:VectorToWorldSpace(n)
	local h = if name == "SpikeCluster" then p.Size.Y else KIT_H[name] * scale
	local below = if name == "SpikeCluster" then p.Size.Y / 2 else BASE[name] * scale
	local baseAt = look.position - n * (0.25 * scale) -- its foot a little under the surface
	local standing = Mesh.along(baseAt + upDir * below, upDir, math.random() * 6.28)
	if name == "SpikeCluster" then -- the cluster's mesh stands along its own +Y
		standing = Mesh.up(baseAt + upDir * below, upDir, math.random() * 6.28)
	end
	local sunk = standing - upDir * h * 1.02
	p.CFrame = sunk
	return { part = p, up = standing, down = sunk, ground = look, h = h, cluster = name == "SpikeCluster" }
end

local function erupt(s: Spike, el, budget, i: number, big: boolean?)
	Common.tween(s.part, if big then 0.09 else 0.07, { CFrame = s.up }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local g = s.ground
	local foot = g.position + g.normal * 0.3
	if big or i % 2 == 1 then
		Kit.starFlash(foot, el.Primary, if big then 9 else 2.4, if big then 3 else 2, { pop = big, streak = big })
	end
	if budget.lod >= 0.5 or big then
		Kit.flipBurst(
			foot,
			"DustBurst",
			if big then 5 else 1,
			Earth.dustProps({
				Size = Common.nseq({ { 0, if big then 2 else 1.2 }, { 1, if big then 5.5 else 3.2 } }),
				Speed = NumberRange.new(3, if big then 10 else 6),
				SpreadAngle = Vector2.new(60, 60),
				Transparency = Common.nseq({ { 0, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.7, 1.1),
			}),
			{ budget = budget }
		)
	end
	if big or i % 2 == 0 then
		Earth.debris(foot, g.normal, if big then 6 else 1, {
			look = g,
			size = if big then { 0.5, 1.2 } else { 0.35, 0.7 },
			speed = { 4, if big then 14 else 8 },
			up = { if big then 22 else 12, if big then 38 else 20 },
			hot = if big then 2 else 0,
			el = el,
			rest = if big then 1.1 else 0.7,
			budget = budget,
		})
	end
end

-- bodies within `radius` of the line s..e flash gold as the crack front reaches them
local function struckAlong(s: Vector3, e: Vector3, radius: number, caster: Instance?, el)
	local d = e - s
	local len = d.Magnitude
	if len < 0.1 then
		return
	end
	local u = d / len
	for _, victim in ipairs(Targets.all()) do
		local vr = Targets.root(victim)
		if victim ~= caster and vr then
			local x = math.clamp((vr.Position - s):Dot(u), 0, len)
			if (vr.Position - (s + u * x)).Magnitude <= radius + 2.5 then
				task.delay(RACE * x / len, function()
					Kit.hitOverlay(victim, el.Secondary, 0.45)
				end)
			end
		end
	end
end

function SpikeLine.charge(data, windUp: number)
	return Earth.handCharge(data, windUp)
end

function SpikeLine.cast(data)
	local el, spell = Common.element(data.spell)
	local dir: Vector3 = data.dir
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local flatDir = Earth.flat(dir, root.CFrame.LookVector)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))

	-- the charge at the feet: pebbles hopping, dust curling, a glowing crack opening forward
	local feet = Ground.find(root.Position, Vector3.yAxis, 6)
	local tremble: ParticleEmitter? = nil
	local chargeHolder: BasePart? = nil
	if feet then
		local holder, att = Common.anchor(Mesh.up(feet.position + feet.normal * 0.1, feet.normal), 4)
		holder.Size = Vector3.new(6, 0.2, 6)
		chargeHolder = holder
		if budget:take("emitters", 1) > 0 then
			tremble = Common.emitter(att, {
				Texture = Common.Tex.Rocks,
				FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
				FlipbookMode = Enum.ParticleFlipbookMode.Random,
				Rate = 28 * budget.lod,
				Color = Common.seq(feet.color),
				LightEmission = 0,
				LightInfluence = 1,
				Size = Common.nseq({ { 0, 0.28 }, { 1, 0.2 } }),
				Speed = NumberRange.new(4, 8),
				Acceleration = Vector3.new(0, -50, 0),
				Lifetime = NumberRange.new(0.25, 0.35),
				EmissionDirection = Enum.NormalId.Top,
				SpreadAngle = Vector2.new(20, 20),
				Shape = Enum.ParticleEmitterShape.Disc,
				Rotation = NumberRange.new(0, 360),
				RotSpeed = NumberRange.new(-300, 300),
			})
		end
		Common.burst(
			att,
			Kit.budget.count(3, budget.lod),
			Earth.dustProps({
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Speed = NumberRange.new(1, 3),
				Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.9, 1.2),
			})
		)
		Earth.crackRun(feet.position, flatDir, 2.5, el, {
			time = spell.WindUp * 0.8,
			width = 0.16,
			cool = spell.WindUp + 0.6,
			life = spell.WindUp + 2,
		})
	end
	Common.sound("PillarWarn", root)
	Common.shake(0.12, 0.45, root.Position, 25)

	local spikes: { Spike } = {}
	local line: { { look: any, x: number } } = {}
	local raised = 0
	local bigSpike: Spike? = nil
	local lineLen = 0
	local nextPulse = 0.25

	BeamRig.run(data, {
		start = function(s, e, _n, _hit)
			if tremble then
				tremble.Enabled = false
			end
			Kit.starFlash(s, el.Primary, 4, 2)
			-- walk the line under the beam and find the ground at every step
			local d = (e - s).Unit
			local reach = (e - s).Magnitude
			local fwd = Earth.flat(d, flatDir)
			local x = 2.5
			while x <= reach do
				local look = Ground.find(s + d * x, Vector3.yAxis, 12)
				if look then
					table.insert(line, { look = look, x = x })
				end
				x += STEP * (0.85 + math.random() * 0.3)
			end
			lineLen = reach
			if #line > 0 then
				-- the molten crack racing out under the spikes
				local first = line[1].look.position
				local endLook = Ground.find(e, Vector3.yAxis, 12) or line[#line].look
				local runLen = (Vector3.new(endLook.position.X, first.Y, endLook.position.Z) - first).Magnitude + 2
				Earth.crackRun(first - fwd * 2, fwd, runLen, el, {
					time = RACE,
					width = 0.28,
					cool = 1.6,
					life = (spell.BeamTime or 1.5) + 1.2,
					twigs = 0.5,
				})
				-- the end of the line: the spike cluster
				bigSpike = spike(endLook, fwd, 1.7, true)
			end
			for i, l in ipairs(line) do
				local k = i / math.max(#line, 1)
				local sideOff = fwd:Cross(l.look.normal)
				sideOff = if sideOff.Magnitude > 0.05 then sideOff.Unit else Vector3.zero
				local jitter = { -- a little to either side of the line
					position = l.look.position
						+ sideOff * ((if i % 2 == 0 then 1 else -1) * (0.3 + math.random() * 0.6)),
					normal = l.look.normal,
					color = l.look.color,
					material = l.look.material,
				}
				local sp = spike(jitter, fwd, 1.15 + k * 0.8 + math.random() * 0.3)
				if sp then
					table.insert(spikes, sp)
				end
			end
			struckAlong(s, e, spell.Radius or 1.4, char, el)
			Common.sound("PillarRise", s)
			Common.sound("SlamImpact", root)
			Common.shake(0.4, 0.3, root.Position, 40)
		end,

		step = function(dt, t, _s, _e, _n, _hit)
			-- the crack front races out; spikes erupt behind it
			local front = math.clamp(t / RACE, 0, 1) * lineLen
			while raised < #spikes and line[raised + 1] and line[raised + 1].x <= front do
				raised += 1
				local sp = spikes[raised]
				erupt(sp, el, budget, raised, false)
				if raised % 2 == 1 then
					Common.sound("PillarRise", sp.ground.position)
				end
			end
			if front >= lineLen and bigSpike and not bigSpike.done then
				bigSpike.done = true
				erupt(bigSpike, el, budget, 0, true)
				local g = bigSpike.ground
				Kit.floorLight(g.position, el.Light, 12, 2, 0.5, { budget = budget })
				Kit.groundMark("gouge", g.position, g.normal, 6, {
					el = el,
					dark = Earth.ASH,
					dir = flatDir,
					coolTime = 2,
					budget = budget,
				})
				Earth.dustRoll(g.position, g.normal, 6, { jets = 8, budget = budget })
				Kit.sparks(g.position + g.normal, 18, {
					el = el,
					dir = g.normal,
					spread = 50,
					speed = { 40, 80 },
					life = { 0.15, 0.35 },
					gravity = 70,
					budget = budget,
				})
				Common.sound("SlamImpact", g.position)
				Common.shake(0.55, 0.2, g.position, 45)
			end
			-- each pulse of the beam jolts the spikes up a bit more, shaking dust off them
			nextPulse -= dt
			if nextPulse <= 0 and front >= lineLen then
				nextPulse = 0.25
				for i = 1, raised do
					local sp = spikes[i]
					if math.random() < 0.3 then
						sp.part.CFrame = sp.up + (sp.up.UpVector * 0.25)
						Common.tween(sp.part, 0.1, { CFrame = sp.up }, Enum.EasingStyle.Quad)
						if budget.lod >= 1 then
							Kit.flipBurst(
								sp.ground.position + sp.ground.normal * 0.3,
								"DustBurst",
								1,
								Earth.dustProps({
									Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
									Speed = NumberRange.new(2, 4),
									Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
									Lifetime = NumberRange.new(0.6, 0.9),
								}),
								{ lod = budget.lod }
							)
						end
					end
				end
			end
		end,

		stop = function(_s, _e, _n, fired)
			if tremble then
				tremble.Enabled = false
			end
			if chargeHolder then
				Common.cleanup(chargeHolder, 0.5)
			end
			if not fired then
				return
			end
			-- the spikes sink back and crumble: a ripple from the caster outward
			local all = table.clone(spikes)
			if bigSpike then
				table.insert(all, bigSpike)
			end
			for i, sp in ipairs(all) do
				task.delay(0.15 + i * 0.025, function()
					local g = sp.ground
					local big = sp == bigSpike
					if big or i % 3 == 0 then
						Earth.debris(g.position + g.normal * 0.3, g.normal, if big then 4 else 1, {
							look = g,
							size = { 0.35, 0.8 },
							speed = { 3, 7 },
							up = { 6, 12 },
							rest = 0.5,
						})
					end
					Kit.flipBurst(
						g.position + g.normal * 0.3,
						"DustBurst",
						if big then 3 else 1,
						Earth.dustProps({
							Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
							Speed = NumberRange.new(2, 5),
							Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
							Lifetime = NumberRange.new(0.7, 1),
						}),
						{ lod = budget.lod }
					)
					Common.tween(sp.part, 0.45, { CFrame = sp.down }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					Common.cleanup(sp.part, 0.5)
				end)
			end
		end,
	})
end

-- (Epic batch 7) the Earth Epics build their rows of stone spikes from these (Fx/EarthEpic.luau)
SpikeLine.spike = spike
SpikeLine.erupt = erupt

return SpikeLine
