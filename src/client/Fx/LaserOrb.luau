-- Laser Orb look (Rare Technique, Beam + Orb, cast in Arcane, Source "RightHand", pose "LaserOrb"; Phase E wave 2).
-- "A floating orb that fires short beams around it" (Wizard Combo Spells §5 row 14). Server: Forms/LaserOrb (the
-- orb floats out, then every pulse fires Beams beams around it, turning like a lighthouse).
--
-- Charge (Charge.luau OWN -> LaserOrb.charge): the right palm held up; the Arcane charge forms in it (white heart,
--   cyan skin, spinning rings) and inside it a faceted crystal emitter (Blender PrismCore) grows and spins faster.
-- Launch (SpellStep "launch"): a star at the palm; the orb glides out at chest height: the crystal emitter spinning
--   round a white-hot heart, two thin rings gyrating round it, a thin blue trail. Where it parks a rune circle
--   projects onto the floor under it and turns slowly for as long as it hangs there.
-- Each pulse (SpellStep "pulse"): the crystal heats white just before; then a star at the orb and the beams snap
--   out to their ends at once: a white-hot core, a blue rim, a wide soft blue halo so they read against a dark
--   floor; a streak of light spills along the floor under each beam; sparks and a small star where a beam ends;
--   the beams thin away in a tenth of a second; bodies the server hit flash blue with sparks along the beam.
-- Fade (SpellStep "fade"): the crystal flares white, the rings collapse inward, a star, the crystal shatters into
--   faceted splinters, a navy puff; the rune fades.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)

local LaserOrb = {}

local WHITE = Arcane.WHITE
local SIZE = 2.4 -- studs across the crystal emitter in flight

type Orb = {
	heart: BasePart,
	crystal: BasePart?,
	tpl: Vector3?,
	att: Attachment,
	cage: any,
	halo: ParticleEmitter,
	rune: any,
	pos: Vector3,
	heat: number,
	alive: boolean,
}
local orbs: { [string]: Orb } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

local function makeOrb(at: Vector3, el, size: number): Orb
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * size * 0.32,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local crystal = Arcane.neon("PrismCore", el.Secondary, 0.05)
	local tpl = crystal and crystal.Size
	if crystal and tpl then
		crystal.Size = tpl * (size / tpl.X)
		crystal.CFrame = CFrame.new(at)
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	local halo = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(size * 1.8),
		Transparency = Common.nseq({ { 0, 0.65 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local orb: Orb = {
		heart = heart,
		crystal = crystal,
		tpl = tpl,
		att = att,
		cage = nil,
		halo = halo,
		rune = nil,
		pos = at,
		heat = 0,
		alive = true,
	}
	orb.cage = Arcane.gyro({
		count = 2,
		colors = { WHITE, el.Secondary },
		radius = size * 0.75,
		alpha = 0.3,
		spin = 6,
		centre = function()
			return if orb.alive then orb.pos else nil
		end,
	})
	return orb
end

local function placeOrb(orb: Orb, pos: Vector3, t: number, size: number, el)
	orb.pos = pos
	orb.heart.CFrame = CFrame.new(pos)
	orb.heart.Size = Vector3.one * size * (0.32 + 0.08 * orb.heat)
	if orb.crystal and orb.tpl then
		orb.crystal.Size = orb.tpl * (size / orb.tpl.X)
		orb.crystal.CFrame = CFrame.new(pos) * CFrame.Angles(0.25 * math.sin(t * 1.3), t * 2.2, 0)
		orb.crystal.Color = el.Secondary:Lerp(WHITE, orb.heat)
	end
end

local function killOrb(orb: Orb)
	if not orb.alive then
		return
	end
	orb.alive = false
	orb.cage.stop()
	orb.halo.Enabled = false
	orb.heart:Destroy()
	if orb.crystal then
		orb.crystal:Destroy()
	end
	if orb.rune then
		orb.rune:stop()
	end
end

-- ===== charge =====

function LaserOrb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.4, rings = 2, cage = 1.8 })
	if not base then
		return nil
	end
	local crystal = Arcane.neon("PrismCore", el.Secondary, 0.2)
	local tpl = crystal and crystal.Size
	local done = false
	Kit.every(function(_dt, t)
		if done or not crystal or not tpl then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Arcane.palm(char, data.spell, 0.5 + 0.6 * k)
		if p then
			local size = 0.4 + 1.4 * (1 - (1 - k) ^ 2)
			crystal.Size = tpl * (size / tpl.X)
			crystal.CFrame = CFrame.new(p) * CFrame.Angles(0, t * (3 + 10 * k), 0)
			crystal.Transparency = 0.2 - 0.15 * k
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			if crystal then
				if cancelled then
					Arcane.shatter(crystal.Position, 4, el, { speed = { 6, 12 }, scale = 0.4 })
				end
				crystal:Destroy()
			end
			base.stop(cancelled)
		end,
	}
end

-- ===== launch =====

function LaserOrb.launch(data)
	local el = Common.element(data.spell)
	local from: Vector3 = data.from
	local park: Vector3 = data.park
	local travel: number = math.max(data.travel, 0.05)
	local budget = Kit.budget.new(park, Kit.isMine(data.caster))
	Kit.starFlash(from, el.Secondary, 6, 3)
	Common.sound("OrbCast", from)
	local old = orbs[key(data)]
	if old then
		killOrb(old)
	end
	local orb = makeOrb(from, el, SIZE)
	orbs[key(data)] = orb
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.35, 0)
	a0.Parent = orb.heart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.35, 0)
	a1.Parent = orb.heart
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.2
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.3 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	trail.Parent = orb.heart
	local light = Kit.floorLight(park, el.Light, 10, 1.3, travel + data.duration + 0.4, { budget = budget })
	local parked = false
	Kit.every(function(dt, t)
		if not orb.alive then
			return false
		end
		if t > travel + data.duration + 2 then -- safety: the fade step never came
			if orbs[key(data)] == orb then
				orbs[key(data)] = nil
			end
			killOrb(orb)
			return false
		end
		local k = math.clamp(t / travel, 0, 1)
		local e = 1 - (1 - k) ^ 2
		local pos = from:Lerp(park, e) + Vector3.new(0, 0.15 * math.sin(t * 3), 0)
		orb.heat = math.max(orb.heat - dt * 4, 0)
		placeOrb(orb, pos, t, SIZE, el)
		local lp = light and light.Parent
		if lp and lp:IsA("BasePart") then
			lp.CFrame = CFrame.new(pos)
		end
		if not parked and k >= 1 then
			parked = true
			trail.Enabled = false
			orb.rune = Arcane.sigil(park, Vector3.yAxis, 7, {
				el = el,
				color = el.Secondary,
				life = data.duration + 0.4,
				spin = 0.7,
				reach = 12,
			})
			Kit.starFlash(park, el.Secondary, 5, 2, { pop = false })
		end
		return true
	end)
end

-- ===== a pulse of beams =====

function LaserOrb.pulse(data)
	local el = Common.element(data.spell)
	local orb = orbs[key(data)]
	local park: Vector3 = if orb and orb.alive then orb.pos else data.park
	local budget = Kit.budget.new(park, Kit.isMine(data.caster))
	local lod = budget.lod
	if orb then
		orb.heat = 1
	end
	Kit.starFlash(park, WHITE, 7, 2)
	local _, hub = Common.anchor(CFrame.new(park), 0.6)
	local allBeams = {}
	for i, stop in ipairs(data.ends or {}) do
		local d = stop - park
		local len = d.Magnitude
		if len > 0.2 then
			local _, endAtt = Common.anchor(CFrame.new(stop), 0.6)
			local beams = Kit.beam(hub, endAtt, {
				el = el,
				width = 0.28,
				halo = 5,
				alpha = 0,
				brightness = 3,
			})
			for _, b in ipairs(beams) do
				table.insert(allBeams, b)
			end
			-- the end: a star and sparks
			Kit.starFlash(stop, el.Secondary, 3.5, 2, { pop = false })
			if lod >= 0.5 or i == 1 then
				Kit.sparks(stop, 8, { el = el, dir = -d.Unit, spread = 60, speed = { 15, 35 }, budget = budget })
			end
			-- light spilling along the floor under the beam (reads on a dark floor)
			local g0 = Kit.findGround(park, Vector3.yAxis, 8)
			if g0 then
				local flat = Vector3.new(d.X, 0, d.Z)
				local a = g0.position + g0.normal * 0.05
				local spill = Common.part({
					Size = Vector3.new(1.4, 0.05, flat.Magnitude),
					CFrame = CFrame.lookAt(a + flat / 2, a + flat, g0.normal),
					Color = el.Primary,
					Transparency = 0.55,
				})
				Kit.fade(spill, 0.3, { thin = "X" })
			end
		end
	end
	task.delay(0.08, function()
		Kit.fade(allBeams, 0.12)
	end)
	TechniqueFx.flashVictims(data.victims, el, { budget = budget, size = 4, minGap = 1 }) -- (once a second max)
	Common.sound("ZapStrike", park)
end

-- ===== fade =====

function LaserOrb.fade(data)
	local el = Common.element(data.spell)
	local orb = orbs[key(data)]
	orbs[key(data)] = nil
	local at: Vector3 = if orb and orb.alive then orb.pos else data.park
	if orb and orb.alive then
		orb.heat = 1
		orb.cage.burst(0.1, 0.12)
		task.delay(0.1, function()
			killOrb(orb)
		end)
	end
	task.delay(0.1, function()
		Kit.starFlash(at, el.Secondary, 8, 3)
		Arcane.shatter(at, 6, el, { dir = Vector3.yAxis, spread = 1.3, speed = { 10, 24 }, scale = 0.7 })
		Kit.flipBurst(
			at,
			"SmokeRoll",
			3,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1.5 }, { 1, 4 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			})
		)
		Common.sound("CastFizzle", at)
	end)
end

return LaserOrb
