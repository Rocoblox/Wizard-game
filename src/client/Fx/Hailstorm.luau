-- Hailstorm look (Frost + Rain, Source "RightHand", pose "Hailstorm"; Phase E 2026-12-10, look rules in
-- Docs/VfxReference/VFX_OVERHAUL_PLAN.md section 1, frost palette from frost_breakdown.md). A hard, fast burst of
-- real hailstones out of a cold grey cloud: they crack into the ground, bounce and roll, and leave frost.
--
--   charge   the cold gathers in the raised right palm (Frost.palmCharge): sparkle motes pulled in, a cold breath
--            sinking off the hand, then three small ice chunks pop in on the palm under a star and mist.
--   release  a thin white needle of cold shoots from the palm into the sky, lavender streaks flung up with it.
--   warning  a thin cyan ring marks the area (dark twin outside it) and the ground inside frosts over (a white
--            frost sheet over a dark-blue stain); a low cold mist creeps over it. Overhead a heavy grey-blue cloud
--            rolls in, snow glitter drifting down out of it.
--   fall     hailstones (Blender Hailstone: lumpy white ice) drop fast out of the cloud, each with a thin white
--            streak behind it.
--   land     every stone cracks into the ground: a 2-frame star, a puff of frost mist, ice flakes, a small frost
--            crack on the floor; then it BOUNCES (real bounces, losing height) and rolls to a stop, or now and then
--            shatters into chunks instead. Anyone close flashes ice blue.
--   end      the cloud and mist thin out, the hailstones lie a moment then melt into the ground, the frost fades.
-- Landing spots and timing come from the server (server/Forms/Rain.luau), shared plumbing in Fx/SkyRain.luau.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyRain = require(script.Parent.SkyRain)

local Hailstorm = {}

local HIGH = 30 -- studs above the area where the cloud hangs
local HAIL = Color3.fromRGB(222, 238, 248) -- a hailstone: frosted white ice with a cold tint
local CLOUD = Color3.fromRGB(96, 112, 130) -- cold grey-blue cloud

-- ===== charge: three ice chunks forming on the raised palm, then a needle of cold into the sky =====

function Hailstorm.charge(data, windUp: number)
	local pieces = {}
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		table.insert(pieces, {
			name = "IceChunk",
			rel = CFrame.new(math.cos(a) * 0.15, 0, math.sin(a) * 0.15) * CFrame.Angles(math.cos(a) * 0.4, a, 0),
			length = 0.45,
		})
	end
	local h = Frost.palmCharge(data, windUp, { pieces = pieces, formAt = 0.4 })
	if not h then
		return nil
	end
	local el = Common.element(data.spell)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		inner(cancelled)
		if cancelled then
			return
		end
		local char: Model? = data.caster
		local p = char and Common.castPoint(char, data.spell)
		if not p then
			return
		end
		SkyRain.skyCall(char, data.spell, el, el.Primary, { height = HIGH + 4, width = 0.18 })
		Frost.streaks(p, 10, { dir = Vector3.yAxis, spread = 20, speed = { 40, 70 } })
		Frost.puff(p, 2, 1, nil)
	end
	return h
end

-- ===== helpers =====

local function newStone(size: number): BasePart
	local s = Mesh.clone("Hailstone", {
		Material = Enum.Material.SmoothPlastic,
		Color = HAIL,
		Reflectance = 0.12,
	})
	if s then
		s.Size *= size / math.max(s.Size.X, s.Size.Y, s.Size.Z)
		return s
	end
	local b = Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = HAIL })
	b.Material = Enum.Material.SmoothPlastic
	return b
end

-- ===== the cast =====

function Hailstorm.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	Common.sound("RainWarn", R.point)
	local edge = SkyRain.edge(R, el.Primary)

	-- the ground frosts over the whole area, a low cold mist creeps over it
	Frost.frostSheet(R.base, R.up, R.r * 2.3, R.total + 2.5, el)
	local mistBox = Common.part({
		Size = Vector3.new(R.r * 1.8, 0.5, R.r * 1.8),
		CFrame = CFrame.new(R.base + R.up * 0.4),
		Transparency = 1,
	})
	Common.cleanup(mistBox, R.total + 3)
	local mist = Common.emitter(
		mistBox,
		Frost.mist({
			Shape = Enum.ParticleEmitterShape.Box,
			Rate = if R.lod >= 0.5 then 10 else 4,
			Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.7 }, { 1, 1 } }),
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -0.3, 0),
			Lifetime = NumberRange.new(1.2, 1.6),
		})
	)

	-- the cloud overhead and the snow glitter falling out of it
	local cloud = SkyRain.deck(R, HIGH, {
		Texture = Common.Tex.SmokeSim,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = Common.seq(CLOUD, el.Dark),
		LightEmission = 0,
		LightInfluence = 0.5,
		Size = Common.nseq({ { 0, R.r * 0.9 }, { 1, R.r * 1.6 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.2 }, { 0.8, 0.35 }, { 1, 1 } }),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		Lifetime = NumberRange.new(1.6, 2),
		Rate = if R.lod >= 0.5 then 18 else 8,
	})
	local snow = SkyRain.deck(
		R,
		HIGH - 2,
		Frost.glitterProps({
			Rate = 30 * R.lod,
			Speed = NumberRange.new(4, 8),
			EmissionDirection = Enum.NormalId.Bottom,
			SpreadAngle = Vector2.new(10, 10),
			Acceleration = Vector3.new(0, -6, 0),
			Lifetime = NumberRange.new(2.5, 3.2),
			Size = Common.nseq({ { 0, 0 }, { 0.15, 0.3 }, { 1, 0.15 } }),
		}),
		1.8
	)
	Kit.starFlash(R.base + Vector3.new(0, HIGH - 2, 0), el.Secondary, 6, 2, { pop = false })

	local stones: { BasePart } = {}
	local lit = false
	SkyRain.run(R, {
		fall = function(_i: number, at: Vector3)
			local size = 0.55 + math.random() * 0.45
			local stone = newStone(size)
			table.insert(stones, stone)
			local top = at + Vector3.new((math.random() - 0.5) * 3, HIGH - 3, (math.random() - 0.5) * 3)
			local g = SkyRain.ground(at, 6)
			local stop = g.position + g.normal * size * 0.4
			-- a thin white streak behind it
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(size * 0.3, 0, 0)
			a0.Parent = stone
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(-size * 0.3, 0, 0)
			a1.Parent = stone
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.FaceCamera = true
			tr.LightEmission = 0.8
			tr.Lifetime = 0.1
			tr.Color = Common.seq(Frost.WHITE, Frost.EDGE)
			tr.Transparency = Common.nseq({ { 0, 0.15 }, { 1, 1 } })
			tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
			tr.Parent = stone
			SkyRain.slide(stone, top, stop, R.fall, (math.random() - 0.5) * 20)
			task.delay(R.fall, function()
				tr.Enabled = false
			end)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			local stone = stones[i]
			if not lit then
				lit = true
				Kit.floorLight(R.base, el.Light, 16, 1.4, R.rainTime + 0.3, { budget = R.budget })
			end
			Common.sound(if i % 3 == 1 then "ShardImpact" else "RainDrop", gp)
			Kit.starFlash(gp + gn * 0.5, el.Secondary, 2.4, 2, { pop = false, streak = false })
			local _, att = Common.anchor(CFrame.lookAt(gp + gn * 0.2, gp + gn * 2), 2)
			Frost.puff(att, 2, 1.1, db, { EmissionDirection = Enum.NormalId.Front, SpreadAngle = Vector2.new(70, 70) })
			if db:take("emitters", 1) > 0 then
				Frost.chips(att, db:take("particles", 6), { Speed = NumberRange.new(6, 12) })
			end
			if i % 2 == 1 or db.lod >= 1 then
				Kit.groundMark("frost", gp, gn, 2.2 + math.random(), { el = el, budget = db, coolTime = 1.6 })
			end
			for _, v in ipairs(SkyRain.struck(R, at)) do
				Kit.hitOverlay(v, el.Primary)
			end
			if not (stone and stone.Parent) then
				return
			end
			if math.random() < 0.25 then
				-- this one breaks on the ground
				Frost.shatter(gp + gn * 0.4, gn, if db.lod >= 0.5 then 4 else 2, 0.35, 14)
				stone:Destroy()
				return
			end
			-- it bounces: kicked back up and sideways, losing height each time, rolls to a stop, melts away
			local side = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
			Earth.drop(stone, side * (5 + math.random() * 8) + gn * (14 + math.random() * 10), {
				bounce = 0.45,
				rest = 0.5 + math.random() * 0.6,
				sink = 0.5,
				gravity = 120,
			})
		end,
		finish = function()
			edge.stop()
			cloud.Enabled = false
			snow.Enabled = false
			mist.Enabled = false
			Kit.flipBurst(
				R.base + R.up * 0.6,
				"FrostMist",
				6,
				Frost.mist({
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 2.5 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 0.6 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					Lifetime = NumberRange.new(0.9, 1.3),
				}),
				{ budget = R.budget }
			)
		end,
	})
	-- safety: nothing outlives the cast by long
	task.delay(R.total + 5, function()
		for _, s in ipairs(stones) do
			if s.Parent then
				s:Destroy()
			end
		end
	end)
end

return Hailstorm
