-- Dark Flame Slam look (Epic wave 2, Fire + Shadow + Slam: "ground pound around you, made of Dark Flame"; Long Burn).
-- Server: Forms/Slam.luau with option RingSpeed (a slow ring: each body is hit when the black fire reaches it, so it
-- can be outrun at the edge). Colours: Config Elements.DarkFlame; family pieces in Fx/DarkFlameKit.luau. Its own
-- shape (W-038): not a blast, a ring of black fire that CRAWLS outward over the floor from the caster's fists,
-- like fire spreading through dry grass but black. Nothing big or bright stays on the caster.
--
-- In plain words, phase by phase:
--   charge   (pose "DarkFlameSlam": both fists raised over the head, up on the toes) black fire catches on both fists,
--            black smoke curling off them; a thin violet ring on the floor marks how far the ring will crawl.
--   impact   (a deep crouch, both fists driven into the floor) a small violet star at the fists, a thin violet disc
--            on the floor, a short world dim (0.15 s, world only), dark cracks splitting out under the caster.
--   crawl    a ring of black fire on a violet edge crawls outward over the floor (timed to the server's RingSpeed,
--            so a body is hit just as the fire reaches it), sparks spitting off it; behind it the floor is left
--            scorched with violet cracks cooling to black.
--   end      at the edge the ring gutters out into thin black smoke.
--   hit      black fire licks off the body; it flashes violet (once a second at most).
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- handle), impact(data) (Fx/Slam.luau Own), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local DK = require(script.Parent.DarkFlameKit)

local DarkFlameSlam = {}

local STEPS = 9 -- rings of fire laid down on the way out

local function fist(char: Model, name: string): Vector3?
	local h = char:FindFirstChild(name) :: BasePart?
	return if h and h:IsA("BasePart") then h.Position + Vector3.new(0, 0.3, 0) else nil
end

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function DarkFlameSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local right = DK.charge(data, wu, {
		size = 0.9,
		where = function()
			return fist(char, "RightHand")
		end,
	})
	local left = DK.charge(data, wu, {
		size = 0.9,
		light = false,
		pull = false,
		where = function()
			return fist(char, "LeftHand")
		end,
	})
	-- a thin violet ring marking how far the fire will crawl, faintly pulsing
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	local ring = g
		and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.65 })
	if ring and g then
		local s = ring.Size
		local r = spell.Radius
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(g.position + g.normal * 0.08, g.normal)
		Common.cleanup(ring, wu + 1)
		local t0 = os.clock()
		Kit.every(function()
			if not ring.Parent then
				return false
			end
			ring.Transparency = 0.65 + 0.12 * math.sin((os.clock() - t0) * 12)
			return true
		end)
	end
	local handle = { t0 = os.clock() }
	local done = false
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		if active[char] == handle then
			active[char] = nil
		end
		for _, h in ipairs({ right, left }) do
			if h then
				h.stop(cancelled)
			end
		end
		if ring then
			Kit.fade(ring, if cancelled then 0.3 else 0.08, { thin = "XZ" })
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact: the crawling ring =====

function DarkFlameSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local speed: number = spell.RingSpeed or 18
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local lod = budget.lod
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the fists, a thin violet disc, a short dim, dark cracks under the caster
	Kit.starFlash(center + n * 0.8, el.Primary, 5, 2, { core = el.Core })
	Common.disc(center + n * 0.08, n, el.Primary, 1.5, r * 0.35, 0.1, 0.15)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.22, tint = el.Light })
	Ground.crack(center, n, 6, { glow = el.Primary, glowCore = el.Secondary, glowTime = 1, life = 3 })
	DK.scorch(center, n, 5, el, budget, 2.5)
	Kit.floorLight(center, el.Light, r * 0.8, 1.8, r / speed + 0.4, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("FlameCast", center)
	Common.shake(0.45, 0.3, center, 50)

	-- the ring: STEPS rings of black-fire tongues standing on the floor, each laid when the hit reaches it
	local runTime = r / speed
	local scale = if lod >= 1 then 1 elseif lod >= 0.5 then 0.65 else 0.4
	local flameV = DK.violet(el, {
		Rate = 0,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(10, 10),
		Speed = NumberRange.new(1.5, 3),
		Acceleration = Vector3.new(0, 7, 0),
		Size = Common.nseq({ { 0, 1.6 }, { 0.4, 2.8 }, { 1, 0.6 } }),
		Transparency = Common.nseq({ { 0, 0.1 }, { 0.7, 0.35 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.55),
	})
	local flameB = DK.black(el, {
		Rate = 0,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(10, 10),
		Speed = NumberRange.new(1.5, 3),
		Acceleration = Vector3.new(0, 7, 0),
		Size = Common.nseq({ { 0, 1.2 }, { 0.4, 2.2 }, { 1, 0.4 } }),
		Transparency = Common.nseq({ { 0, 0.05 }, { 0.7, 0.25 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.4, 0.55),
		ZOffset = 0.3,
	})
	local phase = math.random() * math.pi * 2
	for k = 1, STEPS do
		local dist = r * k / STEPS
		task.delay(dist / speed, function()
			local b = Kit.budget.new(center, mine) -- (each ring its own share: one budget would run dry by ring 2)
			local count = math.clamp(math.floor((2 * math.pi * dist) / 2.6 * scale), 5, 26)
			local jobs = {}
			for i = 1, count do
				local a = phase + k * 0.3 + (i / count) * math.pi * 2
				local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * dist + n * 0.4
				table.insert(jobs, { at = p, n = 1 })
			end
			Kit.emitMany(flameV, jobs, { budget = b, lanes = 2 })
			Kit.emitMany(flameB, jobs, { budget = b, lanes = 2 })
			-- sparks spitting off the front of the fire
			if k % 2 == 0 then
				local a = phase + math.random() * math.pi * 2
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				DK.sparks(center + out * dist + n * 1.5, 6, {
					el = el,
					dir = (out + n).Unit,
					spread = 50,
					speed = { 12, 24 },
					gravity = 40,
					life = { 0.25, 0.45 },
					budget = b,
				})
			end
			-- the floor it passed is left scorched, violet cracks cooling to black
			if k % 3 == 0 and lod >= 0.5 then
				local a = phase + math.random() * math.pi * 2
				local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * (dist - 1)
				local g = Ground.find(p + n * 2, n, 5)
				if g then
					DK.scorch(g.position, g.normal, 3.5, el, b, 2)
				end
			end
		end)
	end
	-- a thin violet ring running out with the fire (keeps its front readable)
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.12, n),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(r * 0.95, 0.2, r * 0.95),
		growEase = "linear",
		time = runTime,
		hold = 0.1,
		color = el.Primary,
		alpha = { 0.25, 0.9 },
		dark = el.Dark,
	})
	-- the end: it gutters out at the edge in thin black smoke
	task.delay(runTime + 0.15, function()
		local jobs = {}
		local count = if lod >= 0.75 then 10 else 5
		for i = 1, count do
			local a = phase + i / count * math.pi * 2
			table.insert(jobs, { at = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r + n * 1.2, n = 1 })
		end
		Kit.emitMany(
			DK.smoke(el, {
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 4),
				Acceleration = Vector3.new(0, 3, 0),
				Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
				Lifetime = NumberRange.new(1, 1.4),
			}),
			jobs,
			{ budget = Kit.budget.new(center, mine), lanes = 2 }
		)
	end)
end

-- ===== a struck body =====

function DarkFlameSlam.hit(point: Vector3, el, data)
	DK.hit(point, el, data, 1.1)
end

return DarkFlameSlam
