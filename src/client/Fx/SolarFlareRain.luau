-- Solar Flare Rain look (Epic wave 2, Rain + Fire + Light: "falls on the aimed spot after a warning, made of Solar
-- Flare"; Burn, Blind). Server: Forms/Rain.luau -> Forms/SeekRain.luau (option Seek: "RainCast" for the warning,
-- SpellStep "strike" per strike, then "fade"). Brief: Docs/VfxReference/EPIC_WAVES_BRIEF.md. Solar Flare's palette
-- and pieces (Fx/SolarKit.luau), its own shape: a small sun flung up over the aimed circle that spits lances of
-- sun-fire down at it; the new behaviour: the sun's flares HUNT whoever stands inside the circle (Seek.Chance per
-- strike to lock onto the nearest body; leave the circle and it can't follow).
--
-- In plain words, phase by phase:
--   charge   (pose "SolarFlareRain": both hands raised high, palms up round a swelling sun) a sun grows over the
--            raised palms, its corona spinning, prominences circling.
--   warning  the sun is flung up: a streak of fire from the hands into the sky; over the aimed circle a small sun
--            hangs high (never huge: it must not light the whole sky), its light falling on the floor; on the ground
--            a thin gold ring marks the circle and embers rise inside it.
--   strike   (each, from the server) the sun pulses, then a lance of sun-fire stabs straight
--            down to the spot (white-gold core, gold rim, orange halo) and a flare bursts there (ring of fire out to
--            DropRadius, prominences, sparks, a sun scorch). A strike that hunted someone ("seeking") first draws a
--            thin gold ring round its spot as the sun turns toward them.
--   fade     the sun gutters out in a shower of sparks and embers; the ring thins away.
--   hit      a struck body: gold fire licks up it for a moment; it flashes sun orange (once a second).
--
-- Interface: SolarFlareRain.charge(data, windUp) (Fx/Charge.luau OWN), SolarFlareRain.cast(data) (Fx/Rain.luau Own),
-- SolarFlareRain.strike / fade (SpellStep), SolarFlareRain.hit(point, el, data) (BodyHit via Fx/init.luau).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local FR = require(script.Parent.FireReactions)
local SK = require(script.Parent.SolarKit)

local SolarFlareRain = {}

local HIGH = 18 -- how high the sun hangs over the circle
local SUN_R = 1.5

local skies: { [Instance]: any } = setmetatable({}, { __mode = "k" }) :: any

local function overHead(char: Model): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 0.8, 0)
	end
	return Common.castPoint(char, nil)
end

-- ===== charge =====

function SolarFlareRain.charge(data, windUp: number)
	local char: Model = data.caster
	return SK.charge(data, windUp, {
		point = function()
			return overHead(char)
		end,
		r0 = 0.15,
		r1 = 0.6,
		loops = 2,
	})
end

-- ===== the warning: the sun hung over the circle =====

function SolarFlareRain.cast(data)
	local el, spell = Common.element(data.spell)
	local caster = data.caster
	local point: Vector3 = data.point
	local r: number = spell.Radius or 11
	local warning: number = data.warning or 1
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	local feet, up = FR.ground(point + Vector3.new(0, 2, 0), 8)
	local skyPos = feet + up * HIGH
	local old = skies[caster]
	if old then
		old.finish()
	end

	-- a streak of fire from the hands into the sky
	local from = (caster and overHead(caster)) or (feet + Vector3.new(0, 4, 0))
	SK.ray(from, from + Vector3.new(0, 14, 0), el, { width = 0.3, life = 0.25, lick = false })
	SK.flash(from, el, 3, 2, { pop = false })
	Common.sound("RainWarn", feet)
	Common.sound("FlameCast", from)

	-- the small sun appearing high over the circle (it grows in over the warning)
	local sun = SK.sun(skyPos, 0.3, el, { loops = 3, flame = 50, coronaAlpha = 0.5 })
	local light = Kit.floorLight(feet, el.Light, r * 1.4, 2, warning + 3, { budget = budget, grow = warning })
	-- the thin gold ring on the ground and embers rising inside it
	local ring = Mesh.clone("RingThin", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.45 })
	if ring then
		local s = ring.Size
		ring.Size = Vector3.new(s.X * r, s.Y * 2, s.Z * r)
		ring.CFrame = Mesh.up(feet + up * 0.08, up)
	end
	local pad = Common.part({
		Size = Vector3.new(r * 1.6, 0.2, r * 1.6),
		CFrame = CFrame.new(feet + up * 0.3),
		Transparency = 1,
	})
	local emb = if budget:take("emitters", 1) > 0
		then Common.emitter(
			pad,
			FR.embers(el, {
				Rate = 14,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 5),
				Lifetime = NumberRange.new(0.8, 1.4),
			})
		)
		else nil

	local t0 = os.clock()
	local over = false
	local entry = { sun = sun, skyPos = skyPos, feet = feet, up = up, budget = budget }
	function entry.finish()
		if over then
			return
		end
		over = true
		if skies[caster] == entry then
			skies[caster] = nil
		end
		local p = sun.heart.Position
		sun:off()
		Kit.sparks(p, 20, { el = el, speed = { 10, 25 }, gravity = 30, life = { 0.3, 0.6 }, budget = budget })
		if emb then
			emb.Enabled = false
		end
		Common.cleanup(pad, 2)
		if ring then
			Kit.fade(ring, 0.4, { thin = "XZ" })
		end
		if light then
			Kit.fade(light, 0.4)
		end
	end
	skies[caster] = entry
	Kit.every(function()
		if over then
			return false
		end
		local t = os.clock() - t0
		local k = math.clamp(t / warning, 0, 1)
		local pulse = if entry.pulseAt then math.max(0, 1 - (os.clock() - entry.pulseAt) / 0.15) else 0
		sun:place(
			skyPos + Vector3.new(0, math.sin(t * 2) * 0.3, 0),
			SUN_R * (0.2 + 0.8 * (1 - (1 - k) ^ 2)) * (1 + pulse * 0.25)
		)
		return true
	end)
	-- safety: the server's steps never came
	task.delay(warning + 12, function()
		if skies[caster] == entry then
			entry.finish()
		end
	end)
end

-- ===== one strike =====

function SolarFlareRain.strike(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.point
	local radius: number = data.radius or 4
	local entry = data.caster and skies[data.caster]
	local feet, up = FR.ground(at + Vector3.new(0, 3, 0), 10)
	local skyPos = if entry then entry.sun.heart.Position else feet + up * HIGH
	local budget = Kit.budget.new(feet, Kit.isMine(data.caster))
	if entry then
		entry.pulseAt = os.clock()
	end
	if data.seeking then -- it hunted someone: a thin gold ring round its spot
		Mesh.play("RingThin", {
			cf = Mesh.up(feet + up * 0.1, up),
			scale = Vector3.new(radius * 1.4, 3, radius * 1.4),
			grow = Vector3.new(0.6, 1, 0.6),
			time = 0.2,
			hold = 0.3,
			color = el.Secondary,
			alpha = { 0.1, 1 },
		})
	end
	-- the lance of sun-fire straight down, and a flare where it lands
	SK.ray(skyPos, feet + up * 0.3, el, { width = 0.55, life = 0.2, halo = 3, lick = false, budget = budget })
	SK.flare(feet + up * 0.6, up, el, {
		radius = radius,
		size = 0.9,
		budget = budget,
		shake = 0.2,
		loops = 2,
		sound = false,
	})
	Common.sound("RainDrop", feet)
	Common.sound("FlashBurst", feet)
end

-- ===== the end =====

function SolarFlareRain.fade(data)
	local entry = data.caster and skies[data.caster]
	if entry then
		entry.finish()
	end
end

-- ===== a struck body =====

function SolarFlareRain.hit(point: Vector3, el, data)
	SK.body(data and data.victim, point, el)
end

return SolarFlareRain
