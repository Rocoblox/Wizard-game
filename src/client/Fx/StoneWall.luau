-- Stone Wall look (Earth + Wall, Source Ground; Phase C reel look, Docs/VfxReference/PHASE_C_BRIEF.md).
--
--   charge   the right knee comes up: molten cracks creep out under the foot, stones lift and hang, dust curls
--            (Earth.groundCharge).
--   rise     the stomp: glowing crack lines race out along the wall's line, and a slab of fractured rock (Blender
--            "FracturedSlab", molten seams "SlabCore" cooling white -> gold -> ember) erupts with a jolt, rearing
--            like a wave (WallMove). Frame one: a gold star along its foot, a short floor light; then streak sparks,
--            real rocks flying, bouncing and settling, a dust kick along its foot rolling out, bodies it bursts
--            under flash gold.
--   advance  (W-039) it plows the ground: rubble pushed aside at both ends, a dark furrow, dust and clods
--            thrown ahead of it.
--   crash    (server "WallCrash") it rears and topples forward: on landing its seams flare white-hot again, a
--            hard star, chunks break off and bounce, a gouge with glowing cracks along the fall, crack lines
--            racing ahead, dust rolling out, a dust wall, the bodies under it flash gold; then the broken slab
--            sinks into the ground.
-- Interface: Fx/Wall.luau (up(data) -> state, crash(data, state)) and Fx/Charge.luau (charge).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local WallMove = require(script.Parent.WallMove)

local StoneWall = {}

function StoneWall.charge(data, windUp: number)
	return Earth.groundCharge(data, windUp, { stones = 6, reach = 3.5 })
end

function StoneWall.up(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local duration: number = data.duration
	local w, h, t = size.X, size.Y, size.Z
	local m = WallMove.new(data)
	local bottom = cf * CFrame.new(0, -h / 2, 0)
	local look = Ground.find(bottom.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
		or { position = bottom.Position, normal = Vector3.yAxis, color = Earth.ROCK, material = Enum.Material.Slate }
	local n: Vector3 = look.normal
	local budget = Kit.budget.new(bottom.Position, Kit.isMine(data.caster))

	-- 1. the ground splits along the line (glowing cracks racing both ways) and a little ahead
	local right = bottom.RightVector
	Earth.crackRun(bottom.Position, right, w / 2 + 2, el, { time = 0.1, width = 0.24, cool = 1.6, life = duration })
	Earth.crackRun(bottom.Position, -right, w / 2 + 2, el, { time = 0.1, width = 0.24, cool = 1.6, life = duration })
	for _ = 1, if budget.lod >= 1 then 3 else 1 do
		local start = bottom.Position + right * (math.random() - 0.5) * w * 0.8
		local dir = (bottom.LookVector * (if math.random() < 0.5 then 1 else -1) + right * (math.random() - 0.5)).Unit
		Earth.crackRun(
			start,
			dir,
			3 + math.random() * 3,
			el,
			{ time = 0.12, width = 0.16, cool = 1.2, life = duration }
		)
	end

	-- 2. the slab with its molten seams, erupting with a jolt
	local slab, _core, heat = Earth.rockWithCore(
		"FracturedSlab",
		"SlabCore",
		bottom * CFrame.new(0, -h / 2, 0),
		Vector3.new(w, h, t),
		look,
		el,
		{ cool = 2 }
	)
	local t0 = os.clock()
	local function place(y: number)
		slab.CFrame = m.vis() * CFrame.new(0, -h + y, 0) -- y = how far its centre has come up from h below
	end
	local rising = true
	Kit.every(function()
		if not rising then
			return false
		end
		local k = os.clock() - t0
		local y
		if k < 0.07 then
			y = (k / 0.07) * h * 1.12 -- shoots up past its height...
		elseif k < 0.18 then
			y = h * (1.12 - 0.12 * ((k - 0.07) / 0.11)) -- ...and drops back to sit
		else
			y = h
		end
		if slab.Parent then
			place(y)
		end
		if y == h then
			rising = false
			if slab.Parent then
				m.add(slab, false, true)
			end
			return false
		end
		return true
	end)
	Common.cleanup(slab, duration + 6)

	-- frame one: a gold star along its foot and the floor light
	Kit.starFlash(bottom.Position + n * 1.5, el.Primary, math.min(w * 0.9, 14), 3)
	Kit.floorLight(bottom.Position, el.Light, 15, 2.2, 0.6, { budget = budget })
	-- +35 ms sparks, +60 ms rocks, dust along its foot rolling out
	task.delay(0.035, function()
		for _, x in ipairs({ -w * 0.3, w * 0.3 }) do
			Kit.sparks((bottom * CFrame.new(x, 0.5, 0)).Position, 16, {
				el = el,
				dir = n,
				spread = 50,
				speed = { 40, 90 },
				life = { 0.2, 0.4 },
				gravity = 80,
				budget = budget,
			})
		end
	end)
	task.delay(0.06, function()
		for _, x in ipairs({ -w * 0.3, 0, w * 0.3 }) do
			Earth.debris((bottom * CFrame.new(x, 0, 0)).Position, n, 3, {
				look = look,
				size = { 0.5, 1.2 },
				speed = { 6, 16 },
				up = { 25, 45 },
				hot = if x == 0 then 1 else 0,
				el = el,
				dust = true,
				budget = budget,
			})
		end
	end)
	local holder = Common.anchor(bottom * CFrame.new(0, 0.5, 0), 3)
	holder.Size = Vector3.new(w, 0.5, t + 2)
	local nDust = budget:take("particles", math.floor(w * 1.2))
	if nDust > 0 and budget:take("emitters", 1) > 0 then
		Common.burst(
			holder,
			nDust,
			Earth.dustProps({
				Size = Common.nseq({ { 0, 2.2 }, { 1, 6.5 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.1, 0.3 }, { 0.6, 0.6 }, { 1, 1 } }),
				Speed = NumberRange.new(6, 14),
				SpreadAngle = Vector2.new(70, 70),
				EmissionDirection = Enum.NormalId.Top,
				Drag = 3,
				Lifetime = NumberRange.new(1, 1.4),
			})
		)
	end
	Earth.dustRoll(bottom.Position, n, w * 0.55, { jets = 10, budget = budget })
	-- anyone where it bursts up flashes gold (RiseHit)
	Earth.struck(bottom.Position, w / 2, data.caster, el, 0.05)
	Common.shake(0.55, 0.25, cf.Position, 45)
	Common.sound("PillarRise", cf.Position)

	-- 3. plowing: rubble piles up at its foot, a dark furrow, dust and clods thrown ahead while it advances
	local nextMark = 0
	Kit.every(function(dt: number)
		if not slab.Parent then
			return false
		end
		nextMark -= dt
		if m.moving() and nextMark <= 0 then
			nextMark = 0.14
			local foot = m.cf() * CFrame.new(0, -h / 2, 0)
			local g = Ground.find(foot.Position + Vector3.new(0, 1, 0), Vector3.yAxis, 4)
			if g then
				for _, x in ipairs({ -w / 2 - 0.6, w / 2 + 0.6 }) do -- pushed aside at both ends
					Ground.rubble((foot * CFrame.new(x, 0, 0)).Position, g.normal, 1.2, g, 2)
				end
				Ground.scorch(g.position, g.normal, w * 0.35, 3, 0.55) -- the dark furrow
				if math.random() < 0.35 then
					Earth.debris(
						(foot * CFrame.new((math.random() - 0.5) * w, 0, -t / 2 - 0.5)).Position,
						g.normal,
						1,
						{
							look = g,
							dir = m.look,
							size = { 0.4, 0.8 },
							speed = { 8, 14 },
							up = { 10, 18 },
							rest = 0.8,
						}
					)
				end
			end
			local _, a = Common.anchor(foot * CFrame.new(0, 0.6, -t / 2 - 0.6), 1.5)
			local hd = a.Parent :: BasePart
			hd.Size = Vector3.new(w, 0.5, 0.5)
			Common.burst(
				hd,
				Kit.budget.count(4, budget.lod),
				Earth.dustProps({
					Size = Common.nseq({ { 0, 1.8 }, { 1, 4.5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
					Speed = NumberRange.new(5, 10),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(30, 20),
					Drag = 2,
					Lifetime = NumberRange.new(0.7, 1),
				})
			)
		end
		return m.moving() or nextMark > -1
	end)

	-- 4. the crash: rears up, topples forward, slams flat, flares, breaks and sinks
	local state = { mover = m }
	function state.crash(d)
		if state.crashed then
			return
		end
		state.crashed = true
		if rising then -- still rising: finish at once
			rising = false
			if slab.Parent then
				place(h)
				m.add(slab, false, true)
			end
		end
		Common.sound("PillarRise", m.cf().Position)
		m.crash(d, function()
			local zone, zw, zl = WallMove.zone(d)
			local pos = zone.Position
			local g = Ground.find(pos + Vector3.new(0, 2, 0), Vector3.yAxis, 6) or look
			local up: Vector3 = g.normal
			local fwd = zone.LookVector
			local b2 = Kit.budget.new(pos, Kit.isMine(d.caster))
			-- frame one: the seams flare white-hot, a hard star, the floor light
			if heat then
				heat.reheat(1.8)
			end
			Kit.starFlash(pos + up * 1.2, el.Primary, math.min(zw, 14), 3)
			Kit.floorLight(pos, el.Light, 15, 2.4, 0.6, { budget = b2 })
			Common.disc(g.position + up * 0.08, up, el.Core, 3, zw * 0.9, 0.08, 0.15)
			-- chunks break off and bounce; sparks
			task.delay(0.035, function()
				Kit.sparks(pos + up, 30, {
					el = el,
					dir = up,
					spread = 70,
					speed = { 40, 90 },
					life = { 0.2, 0.4 },
					gravity = 80,
					budget = b2,
				})
			end)
			task.delay(0.06, function()
				for _, x in ipairs({ -zw * 0.3, zw * 0.3 }) do
					Earth.debris((zone * CFrame.new(x, 0, 0)).Position, up, 4, {
						look = g,
						chunks = true,
						size = { 0.9, 1.8 },
						speed = { 8, 18 },
						up = { 20, 36 },
						hot = 1,
						el = el,
						dust = true,
						budget = b2,
					})
				end
			end)
			-- the ground: a gouge along the fall, crack lines racing ahead, dust rolling out, a dust wall
			Kit.groundMark(
				"gouge",
				pos,
				up,
				math.max(zl, 8),
				{ el = el, dark = Earth.ASH, dir = fwd, coolTime = 2, budget = b2 }
			)
			for i = -1, 1 do
				local start = (zone * CFrame.new(i * zw * 0.3, 0, -zl * 0.4)).Position
				Earth.crackRun(
					start,
					(fwd + zone.RightVector * i * 0.3).Unit,
					4 + math.random() * 3,
					el,
					{ time = 0.18, width = 0.2, cool = 1.4 }
				)
			end
			Earth.dustRoll(pos, up, zw * 0.7, { jets = 12, budget = b2, life = 1.5 })
			Mesh.play("ShockFront", {
				cf = Mesh.up(g.position + up * 0.1, up),
				scale = Vector3.new(zw * 0.08, 2.5, zw * 0.08),
				grow = Vector3.new(5, 0.6, 5),
				time = 0.35,
				hold = 0,
				color = Earth.DUST:Lerp(g.color, 0.4),
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.45, 1 },
			})
			Earth.struck(pos, math.max(zw, zl) / 2, d.caster, el, 0)
			Common.shake(0.9, 0.4, pos, 55)
			Common.sound("WallBreak", pos)
			Common.sound("SlamImpact", pos)
			-- what is left of the slab sinks into the ground
			task.delay(0.9, function()
				Kit.every(function(_dt: number, tt: number)
					local k = math.clamp(tt / 0.8, 0, 1)
					m.sink = t * 1.6 * k * k
					if k >= 1 then
						if slab.Parent then
							slab:Destroy()
						end
						return false
					end
					return true
				end)
			end)
		end)
	end
	return state
end

function StoneWall.crash(data, state)
	if state and state.crash then
		state.crash(data)
	end
end

return StoneWall
