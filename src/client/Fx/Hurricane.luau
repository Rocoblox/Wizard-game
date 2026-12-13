-- Hurricane look (Rare, Wind + Water: "a big swirl that pulls players in, then throws them out", Wizard Combo Spells
-- §4 row 20; Soaked, Knockback). Server: Forms/Swirl.luau Mode "PullThrow" (SpellFx "SpellStep" fx "Hurricane":
-- cast, land, burst; the pull on each body is StatusService.pull, drawn by Fx/Pull.luau). Phase C/E look rules;
-- colours: Config Elements.Hurricane (sea blue-grey, white foam and spray, storm-sea dark).
--
-- In plain words, phase by phase:
--   charge   (pose "Hurricane": both arms circling each other in front of the chest, the body twisting with them)
--            water is drawn up between the hands and whirled: droplets spiral in, pale foam ribbons spin round the
--            hands faster and faster, fine spray hangs round them.
--   cast     the hands thrust down at the spot: a churning ball of water is hurled there, trailing drops; a foam ring
--            marks how far the swirl will reach.
--   land     the swirl stands up: a see-through spinning funnel of water (Blender TwisterFunnel, kept translucent),
--            foam ribbons whipping round it, spray and mist torn round the edge, drops slung off it. Foam rings
--            keep closing in over the ground toward its eye (you see the pull); the bodies being dragged skid in.
--   burst    the eye bursts: a short world dim, a white-blue star, a crown of water erupting, a razor ring of air and
--            a foam ring racing out, sheets of spray and drops flung everywhere; the funnel tears apart; a puddle and
--            wet ground stay. Bodies thrown out flash sea blue.
--
-- Interface: Hurricane.charge(data, windUp) (Fx/Charge.luau OWN), Hurricane.cast / land / burst (SpellStep).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Wind = require(script.Parent.Wind)

local Hurricane = {}

-- the swirl standing now per caster (its funnel and ribbons), so the burst can tear it apart
local live: { [Instance]: { funnels: { any }, vortex: any } } = {}

local function overlay(victim: Model?, el)
	if victim then
		Kit.hitOverlay(victim, el.Primary, 0.4) -- sea blue, never the pale foam (near-white overlays read as ghosts)
	end
end

-- ===== charge: water whirled between the hands =====

function Hurricane.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Common.castPoint(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char))
	local vortex = Wind.vortex({ n = if lod >= 0.5 then 5 else 3, color = el.Secondary, life = windUp + 1 })
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 1.5)
	local spray = Common.emitter(
		att,
		Kit.flip("FrostMist", {
			Color = ColorSequence.new(Water.colors(el).mist),
			LightEmission = 0.1,
			LightInfluence = 0.7,
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.6 }, { 1, 1 } }),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.4, 0.6),
			Rate = 12 * lod,
		})
	)
	Common.sound("SplashCast", holder)
	local t0 = os.clock()
	local done = false
	local nextDrop = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		holder.CFrame = CFrame.new(p)
		vortex.update(p, 2.4 - 1 * k, 7 + 9 * k, 1.4, 0)
		if t >= nextDrop then
			nextDrop = t + 0.05
			local a = t * 9 + math.random() * 0.5
			local r = 1.6 - 0.8 * k
			local from = p + Vector3.new(math.cos(a) * r, (math.random() - 0.5) * 0.8, math.sin(a) * r)
			Mesh.water("Blob", {
				cf = CFrame.new(from),
				scale = 0.07 + math.random() * 0.06,
				vel = (p - from) * 5 + Vector3.new(-math.sin(a), 0, math.cos(a)) * 6,
				time = 0.2,
				hold = 0.6,
				alpha = { 0.15, 1 },
			}, el)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			spray.Enabled = false
			vortex.stop()
			Common.cleanup(holder, 1)
			if cancelled then
				Water.drops(holder.Position, 10, el, { Speed = NumberRange.new(2, 6) })
				Common.sound("CastFizzle", holder.Position)
			end
		end,
	}
end

-- ===== cast: the ball of water hurled at the spot =====

function Hurricane.cast(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local travel: number = data.travel or 0.4
	local radius: number = data.radius or 15
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	Water.glint(from, el, 3.5)
	Common.sound("SplashCast", from)
	Water.foamRing(point, normal, radius, radius * 0.96, travel + 0.3, el, 0.35)
	local cur: CFrame? = CFrame.new(from)
	local ball = Water.body("Blob", {
		cf = CFrame.new(from),
		follow = function()
			return cur
		end,
		scale = 0.7,
		time = travel + 0.1,
		hold = 0.9,
		alpha = { 0.05, 0.4 },
	}, el)
	local att = Instance.new("Attachment")
	if ball then
		att.Parent = ball
		Common.emitter(att, {
			Texture = Common.Tex.Specs,
			Color = Common.seq(el.Core, el.Secondary),
			LightEmission = 0.3,
			LightInfluence = 0.5,
			Size = Common.nseq({ { 0, 0.2 }, { 1, 0.1 } }),
			Speed = NumberRange.new(1, 3),
			Acceleration = Vector3.new(0, -40, 0),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.3, 0.5),
			Rate = 40 * budget.lod,
		})
	end
	local peak = math.max(4, (point - from).Magnitude * 0.25)
	local t0 = os.clock()
	Kit.every(function()
		local k = math.clamp((os.clock() - t0) / math.max(travel, 0.05), 0, 1)
		local pos = from:Lerp(point + normal * 1.5, k) + Vector3.new(0, math.sin(k * math.pi) * peak, 0)
		cur = if k < 1 then CFrame.new(pos) * CFrame.Angles(0, os.clock() * 12, 0) else nil
		return k < 1
	end)
end

-- ===== land: the swirl stands and pulls =====

function Hurricane.land(data)
	local caster: Model = data.caster
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or spell.Radius or 15
	local height: number = spell.Height or 14
	local pullTime: number = data.pullTime or spell.PullTime or 1.6
	local budget = Kit.budget.new(point, Kit.isMine(caster))
	local c = Water.colors(el)

	-- it splashes down and stands up
	Water.glint(point + normal * 2, el, 6, 2)
	Water.crown(point, normal, 6, el, { time = 0.4 })
	Water.splash(point + normal, 4, el, { Size = Common.nseq({ { 0, 4 }, { 1, 6 } }) }, budget)
	Common.sound("SplashCast", point)
	Common.sound("GustCast", point)
	Kit.floorLight(point, el.Light, math.min(radius, 16), 1.2, pullTime + 0.5, { budget = budget })

	-- the funnel: two see-through spinning copies (never a solid neon shape)
	local funnels = {}
	local name = if Mesh.has("TwisterFunnel") then "TwisterFunnel" elseif Mesh.has("Funnel") then "Funnel" else nil
	if name then
		for i, spec in ipairs({ { el.Primary, 0.62, 1 }, { c.foam, 0.78, 0.78 } }) do
			local p = Mesh.clone(name, {
				Material = if i == 1 then Enum.Material.SmoothPlastic else Enum.Material.Neon,
				Color = spec[1],
				Transparency = spec[2],
			})
			if p then
				p.Size = Vector3.new(radius * 0.55 * spec[3], height, radius * 0.55 * spec[3])
				table.insert(funnels, { part = p, alpha = spec[2], dir = if i == 1 then 1 else -1.4 })
				Common.cleanup(p, pullTime + 2)
			end
		end
	end
	local vortex = Wind.vortex({ n = if budget.lod >= 0.5 then 7 else 4, color = c.foam, life = pullTime + 2 })
	-- spray and mist torn round the edge (two riders), drops slung off one of them
	local holder = Common.part({ Size = Vector3.one, CFrame = CFrame.new(point + normal * 3), Transparency = 1 })
	Common.cleanup(holder, pullTime + 2.5)
	local riders, emitters = {}, {}
	for i = 1, 2 do
		local a = Instance.new("Attachment")
		a.Parent = holder
		table.insert(
			emitters,
			Common.emitter(
				a,
				Kit.flip("FrostMist", {
					Color = ColorSequence.new(c.mist),
					LightEmission = 0.1,
					LightInfluence = 0.7,
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.5 }, { 1, 1 } }),
					Speed = NumberRange.new(1, 3),
					SpreadAngle = Vector2.new(180, 180),
					Lifetime = NumberRange.new(0.6, 0.9),
					Rate = 16 * budget.lod,
				})
			)
		)
		if i == 1 then
			table.insert(
				emitters,
				Common.emitter(a, {
					Texture = Common.Tex.Specs,
					Color = Common.seq(el.Core, el.Secondary),
					LightEmission = 0.3,
					LightInfluence = 0.5,
					Size = Common.nseq({ { 0, 0.22 }, { 1, 0.12 } }),
					Speed = NumberRange.new(14, 24),
					EmissionDirection = Enum.NormalId.Front,
					SpreadAngle = Vector2.new(20, 30),
					Acceleration = Vector3.new(0, -50, 0),
					Lifetime = NumberRange.new(0.4, 0.7),
					Rate = 40 * budget.lod,
				})
			)
		end
		table.insert(riders, { att = a, phase = (i - 1) * math.pi })
	end
	budget:take("emitters", #emitters)

	local nextRing = 0
	Kit.every(function(_dt, t)
		if t > pullTime + 0.1 or not holder.Parent then
			for _, e in ipairs(emitters) do
				e.Enabled = false
			end
			return false
		end
		local k = math.clamp(t / 0.25, 0, 1) -- it stands up fast (full size on the first frames)
		for _, f in ipairs(funnels) do
			local p = f.part
			if p.Parent then
				p.CFrame = Mesh.up(point + normal * (p.Size.Y * 0.5 * (0.7 + 0.3 * k)), normal, t * 6 * f.dir)
			end
		end
		for _, r in ipairs(riders) do
			local a = t * 5 + r.phase
			local rr = radius * (0.65 - 0.2 * t / pullTime)
			local pos = Vector3.new(math.cos(a) * rr, math.sin(t * 2 + r.phase) * 2, math.sin(a) * rr)
			local tangent = Vector3.new(-math.sin(a), 0.25, math.cos(a))
			r.att.CFrame = CFrame.lookAt(pos, pos + tangent)
		end
		vortex.update(point + normal * height * 0.45, radius * (0.75 - 0.25 * t / pullTime), 5 + 3 * t, height * 0.9, 0)
		-- foam rings closing in toward the eye: the pull made visible
		if t >= nextRing then
			nextRing = t + 0.3
			Mesh.play(if Mesh.has("FoamRing") then "FoamRing" else "RingThin", {
				cf = Mesh.up(point + normal * 0.08, normal, math.random() * 6),
				scale = Vector3.new(radius, 1.4, radius),
				grow = Vector3.new(0.12, 0.4, 0.12),
				growEase = "in",
				time = 0.55,
				hold = 0.5,
				color = c.foam,
				material = Enum.Material.SmoothPlastic,
				alpha = { 0.2, 1 },
			})
		end
		return true
	end)
	live[caster] = { funnels = funnels, vortex = vortex }
	task.delay(pullTime + 1.5, function()
		vortex.stop()
	end)
end

-- ===== burst: thrown out =====

function Hurricane.burst(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 7
	local mine = Kit.isMine(caster)
	for _, h in ipairs(data.hits or {}) do
		mine = mine or Kit.isMine(nil, h.victim)
	end
	local budget = Kit.budget.new(point, mine)
	local swirl = live[caster]
	if swirl then
		live[caster] = nil
		swirl.vortex.stop()
		for _, f in ipairs(swirl.funnels) do
			Kit.fade(f.part, 0.25, { thin = "XZ" })
		end
	end
	local eye = point + normal * 2.5
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light, world = 0.3 })
	Water.glint(eye, el, 9, 3)
	Common.sound("OrbImpact", point)
	Common.sound("SplashCast", point)
	Common.shake(if mine then 0.4 else 0.15, 0.25, point, 45)
	Water.crown(point, normal, radius * 1.6, el, { time = 0.55, tall = 1.4 })
	Water.splash(point + normal * 1.2, 6, el, { Size = Common.nseq({ { 0, 5 }, { 1, 8 } }) }, budget)
	for _, h in ipairs(data.hits or {}) do
		if h.outcome == "hit" then
			overlay(h.victim, el)
			local torso = h.victim:FindFirstChild("UpperTorso") or h.victim:FindFirstChild("HumanoidRootPart")
			if torso and torso:IsA("BasePart") then
				Water.drops(torso.Position, 8, el, { Speed = NumberRange.new(6, 14) }, budget)
			end
		end
	end
	task.delay(0.035, function()
		Kit.sparks(eye, 30, {
			color = el.Secondary,
			core = el.Core,
			spread = 180,
			speed = { 30, 60 },
			life = { 0.2, 0.45 },
			gravity = 60,
			budget = budget,
		})
		Water.dropMeshes(eye, if budget.lod >= 0.5 then 8 else 4, el, Vector3.yAxis, 30, 0.3)
	end)
	task.delay(0.06, function()
		Wind.ring(Mesh.up(point + normal * 0.6, normal), 1, radius * 2.6, 0.4, Wind.AIR, 0.2)
		Water.foamRing(point, normal, 1, radius * 2.2, 0.6, el, 0.1)
		Wind.crescentRing(eye, normal, if budget.lod >= 0.5 then 5 else 3, radius, {
			el = el,
			color = el.Secondary,
			time = 0.3,
			sweep = 1.3,
			budget = budget,
			minor = true,
		})
		Water.mist(eye, 6, el, { Speed = NumberRange.new(8, 16), SpreadAngle = Vector2.new(180, 180) }, budget)
	end)
	Water.puddle(point, normal, radius * 0.9, el, 3)
end

return Hurricane
