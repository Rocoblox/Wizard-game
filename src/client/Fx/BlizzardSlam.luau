-- Blizzard Slam look (Epic wave 3, Frost + Slam + Wind: "Ground pound around you, made of Blizzard"; Strong Slow).
-- Server: Forms/Slam.luau with option Carry (everyone the blast reaches is swept up limp into a whirl of snow where
-- they stand, whirled round and thrown out, Forms/WindCarry.luau). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Blizzard's palette and pieces (Fx/BlizzardKit.luau); its own shape: not a
-- storm on a spot, a whirlwind of snow bursting up out of the floor round the caster, and a little snow devil
-- catching each body it reaches. Nothing big or bright stays on the caster: the snow races outward.
--
-- In plain words, phase by phase:
--   charge   (pose "BlizzardSlam": a hop with both arms swept up and round overhead) snow swirls in low over the
--            floor round the feet, wind ribbons circling and tightening, wind lines combed into the floor, frost.
--   impact   both palms hit: a small white star at the feet, a short world dim (0.12 s), two thin wind rings racing
--            out to the slam's edge, driven snow blasted outward along the floor all round, a whirl of snow bursting
--            up round the caster and thinning away, frost spreading over the floor.
--   carry    every body inside the radius gets its own snow devil: a whirl of driving snow and wind ribbons that
--            follows the limp body while the wind holds it (Carry.Time s), thin so the body always shows.
--   hit      the body flashes ice blue (once a second), snow bursts off it, a crescent of wind past it.
--
-- Interface: BlizzardSlam.charge(data, windUp?) (Fx/Slam.luau Own AND Fx/Charge.luau OWN: the second call returns
-- the same handle), BlizzardSlam.impact(data) (Fx/Slam.luau Own), BlizzardSlam.hit(point, el, data) (BodyHit).

local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Wind = require(script.Parent.Wind)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)
local BK = require(script.Parent.BlizzardKit)

local BlizzardSlam = {}

-- ===== charge =====

local active: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

function BlizzardSlam.charge(data, windUp: number?)
	local char: Model = data.caster
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local _, spell = Common.element(data.spell)
	local wu: number = windUp or data.windUp or spell.WindUp or 0.5
	local old = active[char]
	if old and os.clock() - old.t0 < 0.25 then
		return old
	end
	local inner = BK.groundCharge(data, wu, {
		center = function()
			if not root.Parent then
				return nil
			end
			local g = Ground.find(root.Position, Vector3.yAxis, 8)
			return if g then g.position else root.Position - Vector3.new(0, 3, 0)
		end,
		radius = 4,
		light = 12,
	})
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
		if inner then
			inner.stop(cancelled)
		end
	end
	active[char] = handle
	return handle
end

-- ===== impact =====

function BlizzardSlam.impact(data)
	local el, spell = Common.element(data.spell)
	local center: Vector3 = data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius or spell.Radius
	local budget = Kit.budget.new(center, Kit.isMine(data.caster))
	local old = data.caster and active[data.caster]
	if old then
		old.stop(false)
	end

	-- frame one: a small star at the feet, two thin wind rings racing out (no world dim: review 2026-12-10)
	Kit.starFlash(center + n * 0.8, el.Core, 4, 2, { pop = false })
	Wind.ring(Mesh.up(center + n * 0.3, n), 1.5, r, 0.4, el.Secondary, 0.45)
	Wind.ring(Mesh.up(center + n * 1.6, n, 0.7), 1, r * 0.8, 0.35, el.Primary, 0.6)
	Kit.floorLight(center, el.Light, r * 1.1, 1.6, 0.7, { budget = budget })
	Kit.groundMark("frost", center, n, r * 1.2, { el = el, life = 3.5 })
	Common.sound("SlamImpact", center)
	Common.sound("CloudCast", center)
	Common.shake(0.45, 0.3, center, 50)

	-- driven snow blasted outward along the floor all round: only thin, fast streaks and a few flakes, no wind
	-- crescents and no mist (review 2026-12-10: ten full gusts added up to an opaque white mass over the targets)
	local spokes = if budget.lod >= 1 then 8 elseif budget.lod >= 0.5 then 5 else 3
	local a0 = math.random() * math.pi * 2
	local streak = BK.snow(el, {
		SpreadAngle = Vector2.new(10, 4),
		Speed = NumberRange.new(r * 2.6, r * 3.6),
		Drag = 1.5,
		Acceleration = Vector3.zero,
		Size = Common.nseq({ { 0, 0.12 }, { 1, 0.04 } }),
		Squash = Common.nseq({ { 0, 3.2 }, { 1, 2 } }),
		Transparency = Common.nseq({ { 0, 0.2 }, { 0.6, 0.5 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.35),
	})
	local flake = BK.flakes(el, {
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(25, 10),
		Speed = NumberRange.new(r * 0.8, r * 1.4),
		Lifetime = NumberRange.new(0.4, 0.7),
	})
	for i = 1, spokes do
		local a = a0 + i / spokes * math.pi * 2
		local out = Vector3.new(math.cos(a), 0.06, math.sin(a)).Unit
		local from = center + n * 0.8 + out * 2
		local _, att = Common.anchor(CFrame.lookAt(from, from + out), 1)
		Common.burst(att, Kit.budget.count(7, budget.lod), streak)
		Common.burst(att, Kit.budget.count(3, budget.lod), flake)
		if budget.lod >= 0.5 and i % 2 == 0 then
			Wind.streaks(center + out * r * 0.5, out, 1, r * 0.6, { life = 1, spread = 0.5 })
		end
	end
	-- the whirl bursting up round the caster, thinning away fast (it never stays on him)
	BK.storm({
		el = el,
		center = center,
		radius = 5,
		height = 9,
		duration = 0.45,
		budget = budget,
		spokes = 3,
		ribbons = 2,
		mist = false,
		spin = 6,
		grow = 0.1,
		up = n,
	})

	-- every body inside gets its own snow devil while the wind carries it
	local carry = spell.Carry
	local time = (carry and carry.Time or 1) + 0.3
	for _, body in ipairs(Wind.victims(center, r, data.caster)) do
		local untilT = os.clock() + time
		BK.overlay(body)
		BK.storm({
			el = el,
			center = function()
				local br = Targets.root(body)
				if not br or os.clock() > untilT then
					return nil
				end
				return br.Position - Vector3.new(0, 2.5, 0)
			end,
			radius = 2.6,
			height = 6,
			duration = time,
			budget = budget,
			spokes = 2,
			ribbons = 1,
			mist = false,
			spin = 7,
			rate = 0.8,
		})
	end
end

-- ===== a struck body =====

function BlizzardSlam.hit(point: Vector3, el, data)
	BK.hit(point, el, data)
end

return BlizzardSlam
