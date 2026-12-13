-- Crystal Shock Rain look (Epic wave 2, Frost + Lightning + Rain: "falls on the aimed spot after a warning, made of
-- Crystal Shock"; Slow, Shock). Server: Forms/Rain.luau with option Crystals (Forms/ShockCrystals.luau, Shape "drop":
-- every shard stays standing where it lands as a shock crystal, so the circle fills with them). Epic waves brief
-- (Docs/VfxReference/EPIC_WAVES_BRIEF.md). Crystal Shock's palette and pieces (Fx/CrystalShockKit.luau), its own shape:
-- no cloud (nothing opaque over the players): a crown of charged ice crystals hangs over the circle, crackling, and
-- strikes its shards down like lightning bolts.
--
-- In plain words, phase by phase:
--   charge   (pose "CrystalShockRain": both palms together at the chest, then thrust straight up) a geode of crystals
--            grows between the palms; on the release a thin needle of light shoots from the hands into the sky.
--   warning  a thin cold ring marks the circle on the ground, frost spreading inside it; high over it a crown of
--            crystals forms point-down one by one, arcs leaping between them, a soft cold glow under it.
--   strikes  one after another a crystal shard is struck down from the crown onto its spot inside a lightning bolt:
--            a white + gold star, an electric ring, frost, chips where it lands, and the shard stays standing there
--            (the server's Crystals), humming with current.
--   end      the crown discharges into its shards and shatters; the standing crystals pop one by one later.
--   hit      the body flashes electric blue with current crawling over it (once a second at most), ice chips.
--
-- Interface: charge (Fx/Charge.luau OWN), cast (Fx/Rain.luau Own), crystals / touch (SpellStep), hit (BodyHit).

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local SkyRain = require(script.Parent.SkyRain)
local CSK = require(script.Parent.CrystalShockKit)

local CrystalShockRain = {}

local WHITE = CSK.WHITE
local ARC = CSK.ARC
local HIGH = 20 -- studs above the circle where the crown hangs
local CROWN = 6 -- crystals in the crown

-- ===== charge =====

function CrystalShockRain.charge(data, windUp: number)
	local h = CSK.bothCharge(data, windUp, { size = 1.8, count = 5 })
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
		if char then
			SkyRain.skyCall(char, data.spell, el, ARC, { height = HIGH + 6, width = 0.22 })
			local p = Common.castPoint(char, data.spell)
			if p then
				Common.sound("ZapStrike", p)
			end
		end
	end
	return h
end

-- ===== the cast =====

function CrystalShockRain.cast(data)
	local R = SkyRain.begin(data)
	local el = R.el
	local top = R.base + R.up * HIGH
	Common.sound("RainWarn", R.point)
	Common.sound("ZapCharge", R.point)
	local edge = SkyRain.edge(R, el.Light, { alpha = 0.3 })
	Kit.groundMark("frost", R.base, R.up, R.r * 1.6, { el = el, life = R.total + 1.5, budget = R.budget })

	-- the soft cold glow under the crown (see-through: no cloud)
	local glowPart, glowAtt = Common.anchor(CFrame.new(top - R.up * 0.5), R.total + 1)
	local glow = Common.emitter(glowAtt, {
		Texture = Common.Tex.Glow,
		Color = Common.seq(el.Light, el.Primary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, R.r * 0.7 }, { 1, R.r * 0.9 } }),
		Transparency = Common.nseq({ { 0, 1 }, { 0.3, 0.75 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.3, 0.45),
		Rate = 8,
		Speed = NumberRange.new(0),
		ZOffset = -2,
	})
	local light = if R.budget:take("lights", 1) > 0 then Common.light(glowPart, el.Light, 18, 1) else nil

	-- the crown: crystals point-down round the middle, slowly turning
	local crown: { any } = {}
	local spin = 0
	local alive = true
	local function crownCf(i: number): CFrame
		local a = i / CROWN * math.pi * 2 + spin
		local p = top + Vector3.new(math.cos(a), 0, math.sin(a)) * 2.2
		local d = (-R.up + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.35).Unit
		return Mesh.along(p, d, a)
	end
	Kit.every(function(dt, t)
		if not alive then
			return false
		end
		spin += dt * 0.8
		for i, c in pairs(crown) do
			if c.part.Parent then
				c.setBase(crownCf(i))
			end
		end
		if t >= (R.nextArc or 0) then
			R.nextArc = t + 0.06 + math.random() * 0.05
			local a = crown[math.random(1, CROWN)]
			local b = crown[math.random(1, CROWN)]
			if a and b and a ~= b and a.part.Parent and b.part.Parent then
				Shock.bolt(a.tip(), b.tip(), 0.25, 0.08, false, ARC)
			end
			if a and math.random() < 0.5 then
				CSK.current(a, nil, false)
			end
		end
		return true
	end)

	SkyRain.run(R, {
		form = function(i: number)
			if i <= CROWN then
				local c = Frost.crystal("ShockCrystal", crownCf(i), 2.6, 0.9)
				if c then
					Frost.grow(c, { lavender = false })
					crown[i] = c
					Kit.starFlash(c.tip(), WHITE, 1.6, 2, { pop = false, streak = false })
				end
			end
			if i == 1 then
				Kit.starFlash(top, el.Secondary, 5, 2, { pop = false })
			end
		end,
		fall = function(_i: number, at: Vector3)
			-- the shard struck down from the crown onto its spot inside a lightning bolt
			local g = SkyRain.ground(at, 6)
			local from = top + Vector3.new((math.random() - 0.5) * 3, 0, (math.random() - 0.5) * 3)
			local to = g.position + g.normal * 0.3
			local c = CSK.crystal(from, (to - from).Unit, 2.4, 0.8)
			if c then
				Frost.flashIn(c)
				local dir = (to - from).Unit
				Kit.every(function(_dt, t)
					if not c.part.Parent then
						return false
					end
					local k = math.clamp(t / math.max(R.fall, 0.05), 0, 1)
					c.setBase(Mesh.along(from:Lerp(to, k * k) - dir * 2.4, dir, t * 6))
					if k >= 1 then
						c.part:Destroy()
						return false
					end
					return true
				end)
			end
			task.delay(math.max(R.fall - 0.06, 0), function()
				Shock.bolt(from, to, 0.5, 0.14, false, ARC)
			end)
		end,
		land = function(i: number, at: Vector3, g)
			local db = SkyRain.dropBudget(R, at)
			local gp, gn = g.position, g.normal
			CSK.burst(gp, gn, el, 0.7, db)
			if i % 2 == 1 then
				Common.sound("RainDrop", gp)
			end
			for _, v in ipairs(SkyRain.struck(R, at)) do
				CSK.overlay(v, el)
			end
		end,
		finish = function()
			edge.stop()
			glow.Enabled = false
			if light then
				Kit.fade(light, 0.3)
			end
			-- the crown discharges into the circle and shatters
			for _, c in pairs(crown) do
				if c.part.Parent then
					Shock.bolt(
						c.tip(),
						R.base + Frost.outDir(R.up, math.random() * 6.28) * R.r * 0.5,
						0.3,
						0.12,
						false,
						ARC
					)
				end
			end
			task.delay(0.12, function()
				alive = false
				local list = {}
				for _, c in pairs(crown) do
					table.insert(list, c)
				end
				Frost.popInOrder(list, 0.03, el, R.budget)
			end)
			Common.sound("ZapStrike", R.point)
		end,
	})
end

-- ===== the standing shards, a struck body =====

CrystalShockRain.crystals = CSK.field
CrystalShockRain.touch = CSK.touch

function CrystalShockRain.hit(point: Vector3, el, data)
	CSK.hit(point, el, data)
end

return CrystalShockRain
