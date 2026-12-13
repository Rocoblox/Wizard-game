-- Frostbite Slam look (Epic wave 3, Frost + Shadow + Slam = a Slam made of Frostbite, Wizard Combo Spells §6; Slow +
-- Blind). Server: Forms/Slam.luau (SlamCharge / SlamImpact) + Forms/FrostbiteMist.luau option Mist, Shape "aura"
-- (SpellStep "mist" = the cold settles round the caster and moves with him, "bite" = it bites whoever stays near).
-- Colours: Config Elements.Frostbite; family pieces in Fx/FrostbiteKit.luau. Its own shape (W-038): not a mist on a
-- spot, a freezing blast that rolls out low over the whole circle, then the cold stays wrapped round the caster.
--
-- In plain words, phase by phase:
--   charge   (pose "FrostbiteSlam": both fists drawn up to the chest, head bowed, shoulders hunched against the cold,
--            then up on the toes) cold darkness gathers on both fists, frost specks drawn in; frost creeps out over
--            the ground at the feet and a thin pale ring shows how far the blast reaches.
--   impact   (both fists driven into the floor) a cold star, a short world dim (0.15 s), frost cracks under the
--            caster; a low wave of dark mist rolls out over the floor to the edge (see-through, a pale frost rim on
--            its front), a thin pale ring racing with it; at the edge frost needles crust up out of the ground in a
--            ring, then pop.
--   aura     (Mist "aura") a low ring of the dark mist settles round the caster and follows him for Mist.Duration s,
--            a thin pale ring at its edge breathing, frost glints in it, wisps curling up; whoever stays inside is
--            bitten (frost needles crust on them, more the longer they stay). The caster is never hidden: the mist is
--            low, thin and open in the middle.
--   hit      dark mist and ice streaks off the body; it flashes cold indigo (once a second at most).
--
-- Interface: charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns the same
-- handle), impact(data) (Fx/Slam.luau Own), mist / bite (SpellStep), hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FK = require(script.Parent.FrostbiteKit)

local FrostbiteSlam = {}

local function fist(char: Model, name: string): Vector3?
	local h = char:FindFirstChild(name) :: BasePart?
	return if h and h:IsA("BasePart") then h.Position + Vector3.new(0, 0.2, 0) else nil
end

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function FrostbiteSlam.charge(data, windUp: number?)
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
	local right = FK.charge(data, wu, {
		size = 0.75,
		where = function()
			return fist(char, "RightHand")
		end,
	})
	local left = FK.charge(data, wu, {
		size = 0.75,
		light = false,
		pull = false,
		where = function()
			return fist(char, "LeftHand")
		end,
	})
	-- frost creeping out at the feet, a thin pale ring marking the blast's reach, faintly pulsing
	local g = Ground.find(root.Position, Vector3.yAxis, 8)
	if g then
		Frost.frostSheet(g.position, g.normal, 6, wu + 1, el)
	end
	local ring = g
		and Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.72 })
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
			ring.Transparency = 0.72 + 0.1 * math.sin((os.clock() - t0) * 12)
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

-- ===== impact: the freezing blast rolling out =====

function FrostbiteSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local mine = Kit.isMine(data.caster)
	local budget = Kit.budget.new(center, mine)
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a cold star at the fists, a short dim, frost cracks under the caster
	FK.star(center + n * 0.8, el, 6)
	Kit.stage({ from = center, hold = 0.15, worldOnly = true, world = 0.2, tint = el.Light })
	Ground.crack(center, n, 6, { glow = el.Secondary, glowCore = el.Core, glowTime = 0.8, life = 3 })
	Kit.groundMark("frost", center, n, 9, { el = el, coolDark = true, budget = budget })
	Kit.floorLight(center, el.Light, r * 0.8, 1.8, 0.6, { budget = budget })
	Common.sound("SlamImpact", center)
	Common.sound("CloudCast", center)
	Common.shake(0.45, 0.3, center, 50)

	-- the wave: dark mist rolling out low over the floor from all round the caster (see-through), a pale frost rim
	-- on its front, and a thin pale ring racing with it
	local count = if budget.lod >= 0.75 then 14 elseif budget.lod >= 0.4 then 9 else 6
	local jobs = {}
	for i = 1, count do
		local a = i / count * math.pi * 2 + math.random() * 0.2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = center + n * 0.9 + out * 1.2
		table.insert(jobs, { at = CFrame.lookAt(p, p + out + n * 0.05), n = 1 })
	end
	local roll = {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(12, 4),
		Speed = NumberRange.new(r * 1.6, r * 2),
		Drag = 3.2,
		Acceleration = Vector3.new(0, -0.5, 0),
		Lifetime = NumberRange.new(0.7, 0.9),
		RotSpeed = NumberRange.new(-40, 40),
	}
	local dark = table.clone(roll)
	dark.Size = Common.nseq({ { 0, 2 }, { 0.5, 3.6 }, { 1, 4.5 } })
	local rimRoll = table.clone(roll)
	rimRoll.Size = Common.nseq({ { 0, 1.2 }, { 0.5, 2.4 }, { 1, 3 } })
	rimRoll.Speed = NumberRange.new(r * 1.7, r * 2.1)
	local b2 = Kit.budget.new(center, mine)
	Kit.emitMany(FK.mist(el, dark), jobs, { budget = b2, lanes = 2 })
	Kit.emitMany(FK.rim(el, rimRoll), jobs, { budget = b2, lanes = 2 })
	Mesh.play("RingThin", {
		cf = Mesh.up(center + n * 0.12, n),
		scale = Vector3.new(1, 3, 1),
		grow = Vector3.new(r * 0.95, 0.2, r * 0.95),
		time = 0.45,
		hold = 0.05,
		color = el.Secondary,
		alpha = { 0.2, 1 },
		dark = el.Dark,
	})
	task.delay(0.035, function()
		FK.streaks(center + n * 1.2, 22, {
			el = el,
			dir = n,
			spread = 85,
			speed = { 30, 60 },
			gravity = 30,
			budget = budget,
		})
	end)
	-- at the edge, frost needles crust up out of the ground in a ring as the wave reaches it, then pop
	task.delay(0.3, function()
		local nb = if budget.lod >= 0.75 then 10 elseif budget.lod >= 0.4 then 6 else 3
		local all = {}
		local phase = math.random() * math.pi * 2
		for i = 1, nb do
			local a = phase + i / nb * math.pi * 2
			local p = center + Vector3.new(math.cos(a), 0, math.sin(a)) * r * 0.85
			local h = FK.needles(p, 1, el, { radius = 0.6, size = 1.1, normal = n })
			table.insert(all, h)
		end
		task.delay(1.4, function()
			for _, h in ipairs(all) do
				h.stop(0.02)
			end
		end)
	end)
end

-- ===== the cold round the caster (Forms/FrostbiteMist "aura", SpellStep) =====

function FrostbiteSlam.mist(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local root = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	FK.cloud(el, {
		radius = data.radius or 8,
		height = 4, -- low: the caster stands clear above it
		duration = data.duration or 4,
		follow = function()
			return if root.Parent then root.Position else nil
		end,
		ring = true,
		hollow = true, -- open in the middle: the caster is never hidden
		wisps = 6,
		mine = Kit.isMine(caster),
	})
end

FrostbiteSlam.bite = FK.bite

-- ===== a struck body =====

function FrostbiteSlam.hit(point: Vector3, el, data)
	FK.hit(point, el, data, 1.1)
end

return FrostbiteSlam
