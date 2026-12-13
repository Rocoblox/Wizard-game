-- Heaven's Ray look (Epic batch 1, Element + Technique: Light + Sky Beam = Beam + Light + Rain; Source "RightHand",
-- pose "SkyBeam"). "Call down a beam of holy light from the sky and steer it. Every hit heals you, and it ends in a
-- blinding blast." Server: Forms/SkyBeam with the option FinalBlast (one last slam with Dazzle). Effects: Heal (the
-- caster) + Dazzle (the final blast). One shape word: HALO. Light is the second priciest Element (owner
-- 2026-12-12): a wide beam and a big ending.
--
-- Charge: Sky Beam's charge in gold (a small sun in the palm, a thin ray shot up into the sky on release).
-- Warn (SpellStep "warn"): high above the spot a golden halo opens (a ring of light with a sun flare of rays
--   turning inside it, Blender LightRays), a thin thread of light hangs from it to the ground, a gold rune circle
--   draws itself on the ground (it can be dodged).
-- Beam (after the warning): a 2-frame star; a wide beam of light pours down from the halo, white-hot in the middle
--   and gold at the edges, with a thin white core; where it hits the ground, rays spin flat on the floor, gold
--   rings keep rippling out, sparkles rise, the floor is lit gold. The caster steers it (Remotes.SteerAim), every
--   screen follows the server's "move".
-- Stop (SpellStep "stop"): with blast = radius (it ran its full time): the world dims for a beat, a 3-frame star, a
--   column of light shoots up and thins, a white ring and a gold ring race out to the blast's edge, a huge flare of
--   rays bursts flat on the ground, a fountain of sparkles; the halo in the sky closes. Without: it just fades.

local Players = game:GetService("Players")

local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Arcane = require(script.Parent.Arcane)
local SkyBeam = require(script.Parent.SkyBeam)

local LightSkyBeam = {}
LightSkyBeam.OwnSteps = true -- Fx/init.luau routes this spell's steps, charge and body hits here

local WHITE = Color3.new(1, 1, 1)
local HEIGHT = 55 -- studs over the spot where the halo opens

type State = {
	alive: boolean,
	struck: boolean,
	target: Vector3,
	pos: Vector3,
	stopAll: () -> (),
}
local states: { [string]: State } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

function LightSkyBeam.charge(data, windUp: number)
	return SkyBeam.charge(data, windUp)
end

-- ===== warn, then the beam =====

-- look (optional, for spells that borrow this look): coreColor (the thin centre beam, default white),
-- brightness (default 1.4), ringColor (the strike ring, default white), alpha (the main beam's see-through, 0.1)
function LightSkyBeam.warn(data, look)
	look = look or {}
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local warning: number = data.warning or 0.7
	local time: number = data.time or 2.8
	local radius: number = data.radius or 5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local lod = budget.lod
	local old = states[key(data)]
	if old then
		old.stopAll()
	end
	local life = warning + time + 0.5

	-- the gold rune on the ground
	local rune = Arcane.sigil(point, Vector3.yAxis, radius * 2.6, {
		el = el,
		color = el.Primary,
		life = warning + time + 0.3,
		spin = 1,
		reach = 12,
	})
	-- the halo in the sky: a ring of light, a flare of rays turning inside it
	local haloRing = Arcane.neon("RingThin", WHITE, 0.2)
	local haloTpl = haloRing and haloRing.Size
	local haloGold = Arcane.neon("RingThin", el.Primary, 0.3)
	local rays = Mesh.clone("LightRays", { Material = Enum.Material.Neon, Color = el.Secondary, Transparency = 0.5 })
	local raysTpl = rays and rays.Size
	local top, topAtt = Common.anchor(CFrame.new(point + Vector3.new(0, HEIGHT, 0)), life + 1)
	local foot, footAtt = Common.anchor(CFrame.new(point + Vector3.new(0, 0.2, 0)), life + 1)
	local guide = Kit.beam(topAtt, footAtt, { el = el, width = 0.06, halo = 5, alpha = 0.5 })
	Common.light(top, el.Light, 40, 2)
	Common.sound("RainWarn", point)
	Common.sound("BeamCharge", point)

	local state: State = {
		alive = true,
		struck = false,
		target = point,
		pos = point,
		stopAll = function() end,
	}
	states[key(data)] = state
	if data.caster == Players.LocalPlayer.Character then
		SkyBeam.steer(state, warning + time + 0.3)
	end

	local beams: { Beam } = {}
	local core: { Beam } = {}
	local floorRays: MeshPart? = nil
	local floorRaysTpl: Vector3? = nil
	local sparkle: ParticleEmitter? = nil
	local light: PointLight? = nil
	local haloSize = radius * 2.2

	state.stopAll = function()
		if not state.alive then
			return
		end
		state.alive = false
		if rune then
			rune:stop()
		end
		Kit.fade(guide, 0.1)
		Kit.fade(beams, 0.18)
		Kit.fade(core, 0.08)
		for _, p in ipairs({ haloRing, haloGold, rays, floorRays } :: { any }) do
			if p then
				Kit.fade(p, 0.25, { thin = "Y" })
			end
		end
		if sparkle then
			sparkle.Enabled = false
		end
		if light then
			Kit.popLight(light, true)
		end
		Common.cleanup(top, 1.2)
		Common.cleanup(foot, 1.2)
		states[key(data)] = nil
	end

	local function strike()
		if not state.alive then
			return
		end
		state.struck = true
		Kit.fade(guide, 0.05)
		Kit.starFlash(state.pos + Vector3.new(0, 1.5, 0), el.Secondary, radius * 1.6, 2)
		Arcane.ring(
			Mesh.up(state.pos + Vector3.new(0, 0.2, 0), Vector3.yAxis),
			1,
			radius * 2.2,
			0.25,
			look.ringColor or WHITE
		)
		beams = Kit.beam(topAtt, footAtt, {
			el = el,
			color = el.Primary,
			core = el.Secondary,
			width = radius * 0.3,
			halo = 2,
			brightness = look.brightness or 1.4,
			alpha = look.alpha or 0.1,
		})
		local cc = look.coreColor or WHITE
		core = Kit.beam(topAtt, footAtt, { color = cc, core = cc, width = radius * 0.1, soft = "none" })
		floorRays = Mesh.clone("LightRays", { Material = Enum.Material.Neon, Color = el.Primary, Transparency = 0.35 })
		floorRaysTpl = floorRays and floorRays.Size
		sparkle = Common.emitter(footAtt, {
			Texture = Common.Tex.Sparkle or Common.Tex.Spark,
			Color = ColorSequence.new(WHITE, el.Primary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.35 }, { 1, 0 } }),
			Speed = NumberRange.new(6, 16),
			SpreadAngle = Vector2.new(35, 35),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 4, 0),
			Lifetime = NumberRange.new(0.6, 1.1),
			Rate = 40 * lod + 10,
		})
		light = Kit.floorLight(state.pos, el.Light, radius * 3, 2.5, time + 0.2, { budget = budget })
		Common.sound("BeamFire", state.pos)
		Common.sound("FlashBurst", state.pos)
	end
	task.delay(warning, strike)

	local nextRipple = 0
	Kit.every(function(dt, t)
		if not state.alive then
			return false
		end
		if t > life + 1 then -- safety: no "stop" came
			state.stopAll()
			return false
		end
		-- the spot slides smoothly toward the server's last position
		state.pos = state.pos:Lerp(state.target, math.min(1, dt * 10))
		top.CFrame = CFrame.new(state.pos + Vector3.new(0, HEIGHT, 0))
		foot.CFrame = CFrame.new(state.pos + Vector3.new(0, 0.2, 0))
		-- the halo opens over the warning, then breathes
		local open = math.clamp(t / math.max(warning, 0.1), 0, 1)
		local hs = haloSize * (0.3 + 0.7 * (1 - (1 - open) ^ 3)) * (1 + 0.04 * math.sin(t * 5))
		local sky = state.pos + Vector3.new(0, HEIGHT, 0)
		if haloRing and haloTpl then
			local s = hs / (haloTpl.X / 2)
			haloRing.Size = Vector3.new(haloTpl.X * s, haloTpl.Y * 2.5, haloTpl.Z * s)
			haloRing.CFrame = Mesh.up(sky, Vector3.yAxis, t * 0.6)
			if haloGold then
				haloGold.Size = haloRing.Size * Vector3.new(1.18, 1.4, 1.18)
				haloGold.CFrame = Mesh.up(sky + Vector3.new(0, 0.3, 0), Vector3.yAxis, -t * 0.4)
			end
		end
		if rays and raysTpl then
			local s = (hs * 1.8) / raysTpl.X
			rays.Size = raysTpl * s
			rays.CFrame = Mesh.up(sky, -Vector3.yAxis, t * 0.9)
		end
		if state.struck then
			if floorRays and floorRaysTpl then
				local s = (radius * 3.4) / floorRaysTpl.X * (1 + 0.08 * math.sin(t * 9))
				floorRays.Size = floorRaysTpl * s
				floorRays.CFrame = Mesh.up(state.pos + Vector3.new(0, 0.25, 0), Vector3.yAxis, t * 1.6)
			end
			nextRipple -= dt
			if nextRipple <= 0 then
				nextRipple = if lod >= 1 then 0.22 else 0.4
				Arcane.ring(
					Mesh.up(state.pos + Vector3.new(0, 0.15, 0), Vector3.yAxis),
					radius * 0.6,
					radius * 1.6,
					0.35,
					el.Primary,
					{ thick = 1.2, alpha = 0.2 }
				)
			end
		end
		return true
	end)
end

function LightSkyBeam.move(data)
	local state = states[key(data)]
	if state and typeof(data.point) == "Vector3" then
		state.target = data.point
	end
end

-- ===== stop: the final blast =====

function LightSkyBeam.stop(data)
	local el = Common.element(data.spell)
	local state = states[key(data)]
	local at: Vector3 = if state then state.pos else data.point
	local struck = state and state.struck
	if state then
		state.stopAll()
	end
	local blast: number? = data.blast
	if not struck then
		return
	end
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	if not blast then
		Kit.starFlash(at + Vector3.new(0, 1, 0), el.Secondary, 6, 2)
		Kit.flipBurst(
			at + Vector3.new(0, 0.5, 0),
			"EmberSpecks",
			12,
			Arcane.embers(el, { Speed = NumberRange.new(3, 8) })
		)
		return
	end
	local r: number = blast
	Kit.stage({ from = at, hold = 0.12, worldOnly = true, world = 0.25, tint = el.Light })
	Kit.starFlash(at + Vector3.new(0, 2, 0), el.Secondary, r * 1.8, 3)
	Common.sound("FlashBurst", at)
	Common.sound("SlamImpact", at)
	Common.shake(0.6, 0.35, at, 50)
	-- a column of light shooting up and thinning
	local base = CFrame.lookAt(at, at + Vector3.yAxis) * CFrame.Angles(0, math.rad(90), 0)
	local w0 = r * 0.7
	local col =
		Common.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, w0, w0), CFrame = base, Color = WHITE })
	local colGlow = Common.part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(4, w0 * 1.5, w0 * 1.5),
		CFrame = base,
		Color = el.Primary,
		Transparency = 0.3,
	})
	Kit.every(function(_dt, t)
		local k = t / 0.45
		if k >= 1 then
			col:Destroy()
			colGlow:Destroy()
			return false
		end
		local len = 6 + 70 * (1 - (1 - k) ^ 3)
		local thin = 1 - k
		col.Size = Vector3.new(len, w0 * thin + 0.05, w0 * thin + 0.05)
		col.CFrame = base * CFrame.new(len / 2, 0, 0)
		colGlow.Size = Vector3.new(len * 0.9, w0 * 1.5 * thin + 0.1, w0 * 1.5 * thin + 0.1)
		colGlow.CFrame = base * CFrame.new(len * 0.45, 0, 0)
		col.Transparency = k ^ 2
		colGlow.Transparency = 0.3 + 0.7 * k
		return true
	end)
	-- rings racing out to the blast's edge: white, gold a beat later, a warm dark twin on the ground
	local flat = Mesh.up(at + Vector3.new(0, 0.2, 0), Vector3.yAxis)
	Arcane.ring(flat, 1, r * 1.05, 0.25, WHITE, { thick = 1.6 })
	task.delay(0.04, function()
		Arcane.ring(flat, 1.5, r * 1.15, 0.32, el.Primary, { thick = 2.2 })
	end)
	Arcane.ring(flat, 1.5, r * 1.2, 0.38, el.Dark, { thick = 2, alpha = 0.5, material = Enum.Material.SmoothPlastic })
	-- a huge flare of rays bursting flat on the ground
	if Mesh.has("LightRays") then
		Mesh.play("LightRays", {
			cf = Mesh.up(at + Vector3.new(0, 0.3, 0), Vector3.yAxis, math.random() * 6.28),
			scale = r * 0.6,
			grow = 2.4,
			spin = Vector3.new(0, 1, 0),
			time = 0.4,
			hold = 0.1,
			color = WHITE,
			colorTo = el.Primary,
			alpha = { 0, 1 },
		})
	end
	-- a fountain of sparkles and gold dust
	Kit.flipBurst(
		at + Vector3.new(0, 1, 0),
		"EmberSpecks",
		if budget.lod >= 1 then 40 else 16,
		Arcane.embers(el, {
			Speed = NumberRange.new(12, 30),
			SpreadAngle = Vector2.new(50, 50),
			EmissionDirection = Enum.NormalId.Top,
			Lifetime = NumberRange.new(0.8, 1.4),
		}),
		{ budget = budget }
	)
	Kit.sparks(at + Vector3.new(0, 1, 0), 30, { el = el, speed = { 30, 60 }, life = { 0.2, 0.4 }, budget = budget })
	Kit.floorLight(at, el.Light, r * 2.5, 4, 0.6, { budget = budget })
end

-- ===== bodies hit: a gold flash (at most once a second per body), a small star =====

function LightSkyBeam.hit(point: Vector3, el, data)
	FR.overlay(data and data.victim, el.Primary)
	Kit.starFlash(point, el.Secondary, 3, 2, { pop = false })
end

return LightSkyBeam
