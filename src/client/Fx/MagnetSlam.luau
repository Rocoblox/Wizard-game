-- Magnet Slam look (Epic wave 4, Lightning + Earth + Slam: "ground pound around you, made of Magnet"; Pull).
-- Server: Forms/Slam.luau (SlamCharge / SlamImpact: a small jolt) + option Repulse (Forms/MagnetField.slam:
-- SpellStep "field" = everyone near is dragged in to the caster, "repulse" = the field flips and throws them out).
-- Epic waves brief (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Magnet's pieces (Fx/MagnetKit.luau); its own shape:
-- the caster himself becomes the lodestone: the ground's iron is torn up round him, drawn in, then hurled out.
--
-- In plain words, phase by phase:
--   charge   (pose "MagnetSlam": both fists raised, then a crouch) iron filings race in over the floor to his feet,
--            small stones skid inward, thin arcs flick over the ground, a cold light grows.
--   slam     (both fists into the ground) a star, a jagged shock ring racing out over the floor, current forking
--            out along the ground, dust and rock kicked up, a dark gouge.
--   pull     ("field") a ring of dark lodestone chunks tears out of the ground and circles him at waist height;
--            filings race in over the whole circle, stones skid after them, thin soft field arcs reach from him to
--            every body being dragged (Fx/Pull draws the drag on them).
--   repulse  ("repulse") the chunks stop, a white beat, then the field flips: a star, a short world dim, a white
--            jagged ring racing out, the chunks hurled outward, grit and sparks spraying out, dust rolling away;
--            bodies thrown out flash cobalt.
--   hit      grit bursts off the body, it flashes cobalt, a few thin crackles.
--
-- Interface: charge (Charge.luau OWN and Slam.charge: same handle), impact (Slam.luau Own), field / repulse
-- (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local MK = require(script.Parent.MagnetKit)

local MagnetSlam = {}

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function MagnetSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	if not char then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old -- (Charge.luau OWN and Slam.charge both ask: one charge)
	end
	local inner = MK.groundCharge(data, wu, { radius = 6 })
	if not inner then
		return nil
	end
	local handle = { t0 = os.clock() }
	function handle.stop(cancelled: boolean)
		if active[char] == handle then
			active[char] = nil
		end
		inner.stop(cancelled)
	end
	active[char] = handle
	return handle
end

-- ===== the slam =====

function MagnetSlam.impact(data)
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 10
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	Kit.starFlash(center + n * 1.2, el.Core, 6, 2)
	Shock.spark(center + n * 0.8, 2.2, 2, el.Primary)
	Shock.ring(center + n * 0.1, n, 1, r, 0.3, { dark = el.Dark, rim = el.Secondary })
	-- current forking out along the floor
	local a0 = math.random() * math.pi * 2
	for i = 1, if budget.lod >= 0.5 then 6 else 3 do
		local a = a0 + i / 6 * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		task.delay(i * 0.015, function()
			Shock.fork(center + n * 0.15 + out, center + n * 0.15 + out * r * 0.7, 0.08, MK.WHITE, 0, 0.12, true)
		end)
	end
	local look = Kit.findGround(center + n, n, 6)
	Earth.debris(center, n, 5, { look = look, size = { 0.25, 0.6 }, up = { 12, 22 }, budget = budget })
	Kit.groundMark("gouge", center, n, 5, { el = el, budget = budget })
	Earth.dustRoll(center, n, r * 0.8, { color = MK.DUST, budget = budget, jets = 8 })
	Common.sound("SlamImpact", center)
	Common.sound("ZapStrike", center)
	Common.shake(if mine then 0.4 else 0.15, 0.22, center, 45)
end

-- ===== the pull: the ground's iron drawn in round him =====

local fields: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function MagnetSlam.field(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 18
	local time: number = data.time or 0.9
	local caught: { Model } = data.caught or {}
	local mine = Kit.isMine(caster)
	for _, v in ipairs(caught) do
		mine = mine or Kit.isMine(nil, v)
	end
	local budget = Kit.budget.new(center, mine)
	local filings = MK.filings(center, n, r, time, budget.lod, 110)
	local light = Kit.floorLight(center, el.Light, math.min(r, 16), 1.4, time + 0.4, { budget = budget })
	-- the chunks of lodestone torn out of the ground, circling him
	local chunks = {}
	local count = if budget.lod >= 0.5 then 6 else 4
	local a0 = math.random() * math.pi * 2
	for i = 1, count do
		local a = a0 + i / count * math.pi * 2
		local rock =
			MK.lodestone(CFrame.new(center + Vector3.new(math.cos(a), 0, math.sin(a)) * 4), 0.8 + math.random() * 0.5)
		table.insert(
			chunks,
			{ rock = rock, a = a, s = rock.Size.X, h = 2 + math.random() * 1.5, spin = MK.randomUnit() }
		)
	end
	Earth.debris(center, n, 4, { size = { 0.2, 0.4 }, up = { 8, 14 }, speed = { 3, 8 }, budget = budget })
	local root = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	local stopLines = MK.bodyLines(function()
		return if root and root.Parent then root.Position + Vector3.new(0, 0.5, 0) else center + n * 3
	end, caught, el, time, budget)
	Common.sound("ZapCharge", center)
	local state = { chunks = chunks, alive = true, center = center, n = n }
	fields[caster] = state
	local nextSkid = 0
	Kit.every(function(_dt, t)
		if not state.alive or t > time + 0.4 then
			return false
		end
		local rise = math.min(t / 0.25, 1)
		for _, c in ipairs(chunks) do
			if c.rock.Parent then
				c.a += _dt * 3.2
				local rr = 4 - rise * 0.8
				local p = center
					+ Vector3.new(math.cos(c.a) * rr, c.h * rise + math.sin(t * 8 + c.a) * 0.15, math.sin(c.a) * rr)
				c.rock.CFrame = CFrame.new(p) * CFrame.fromAxisAngle(c.spin, t * 3)
				if math.random() < 0.12 then
					MK.crackle(p, c.s * 0.5, el)
				end
			end
		end
		if t >= nextSkid and t < time then
			nextSkid = t + 0.1
			MK.skid(center, n, r, 3, budget.lod)
			local s = center + MK.randomFlat() * r * (0.3 + math.random() * 0.6) + n * 0.12
			Shock.fork(s, s + (center - s).Unit * (1.5 + math.random() * 2), 0.06, el.Secondary, 0.2, 0.07, true)
		end
		return true
	end)
	function state.stop()
		if not state.alive then
			return
		end
		state.alive = false
		filings.Enabled = false
		stopLines()
		if light then
			Kit.fade(light, 0.3)
		end
	end
	task.delay(time + 0.8, function() -- safety: the repulse never came
		if fields[caster] == state then
			fields[caster] = nil
			state.stop()
			for _, c in ipairs(chunks) do
				Kit.removeInOrder({ c.rock }, 0, "stone", { el = el })
			end
		end
	end)
end

-- ===== the repulse: the field flips =====

function MagnetSlam.repulse(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or 8
	local mine = Kit.isMine(caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(center, mine)
	local state = fields[caster]
	fields[caster] = nil
	if state then
		state.stop()
	end
	local mid = center + n * 2.5
	-- a white beat on the chunks, then the flip
	Kit.starFlash(mid, MK.WHITE, 3, 2, { pop = false, streak = false })
	task.delay(0.06, function()
		Kit.stage({ from = mid, hold = 0.12, worldOnly = true, world = 0.2, tint = el.Light })
		Kit.starFlash(mid, el.Primary, 8, 3)
		Shock.spark(mid, 2.8, 3, el.Primary)
		Shock.ring(center + n * 0.1, n, 1.5, r * 2, 0.35, { dark = el.Dark, rim = el.Secondary })
		Kit.floorLight(center, el.Light, r * 2, 2, 0.5, { budget = budget })
		if state then
			for _, c in ipairs(state.chunks) do
				if c.rock.Parent then
					local out = Vector3.new(c.rock.Position.X - center.X, 0, c.rock.Position.Z - center.Z)
					out = if out.Magnitude > 0.1 then out.Unit else MK.randomFlat()
					local p = c.rock.Position
					local s = c.rock.Size.X
					c.rock:Destroy()
					Mesh.play("Rock" .. math.random(1, 4), {
						cf = CFrame.new(p) * Mesh.randomTurn(),
						scale = s * 0.5,
						vel = out * (45 + math.random() * 15) + n * 10,
						gravity = 60,
						spin = MK.randomUnit() * 10,
						time = 0.9,
						hold = 0.75,
						color = MK.IRON,
						material = Enum.Material.Slate,
					})
				end
			end
		end
		Kit.sparks(mid, 36, { el = el, speed = { 50, 90 }, life = { 0.18, 0.35 }, gravity = 30, budget = budget })
		local calls = {}
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2
			calls[k] = function()
				MK.grit(center + n, 10, Vector3.new(math.cos(a), 0.25, math.sin(a)), 30)
			end
		end
		Kit.spread(calls, 2)
		Earth.dustRoll(center, n, r * 1.4, { color = MK.DUST, budget = budget })
		Shock.burn(center, n, 5, el)
		Common.sound("OrbImpact", mid)
		Common.sound("ZapStrike", mid)
		Common.shake(if mine then 0.5 else 0.2, 0.3, mid, 50)
	end)
end

-- ===== a struck body =====

function MagnetSlam.hit(point: Vector3, el, data)
	MK.hit(point, el, data)
end

return MagnetSlam
