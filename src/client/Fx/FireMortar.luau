-- Fire Mortar look (Epic pilot, Element + Technique: Fire + Mortar = Bolt + Fire + Slam; Source "BothHands", pose
-- "FireMortar"). "Lobbed shot that pounds the ground where it lands, in Fire. Adds Burn." Server: Forms/Lob (one
-- heavy shell on a fixed arc) with the Epic option Crater (Forms/Crater: a burning crater that keeps burning whoever
-- walks through it). Effects: Launch (bodies thrown up) + Burn.
--
-- Its own look (W-038), not Mortar recoloured: Mortar is a clean blue crystal shell; this is a lump of molten rock.
-- Charge (Charge.luau OWN -> FireMortar.charge; pose: both hands low and cupped, then heaved back over the head):
--   between the palms a molten core swells inside a black cracked crust (Blender MagmaShell, basalt) that grows
--   over it; white-hot light leaks through the seams, flames lick up off it, molten drops fall and hiss, heat smoke
--   curls up, a red floor light grows.
-- Throw (SpellStep "lob"): a fire burst and a star off both hands, a fan of sparks up the arc, soot; the shell
--   tumbles along its high arc, flames streaming off it (two trails: white-hot thin, orange wide), a thick black
--   smoke tail and embers raining from it. The landing spot is marked at once: a glowing heat circle with a thin
--   ring closing in, fire-light flickering on it (so it can be dodged).
-- Landing (SpellStep "land"): a 0.12 s world dim; a 3-frame star; a fireball blooms (the big fire flipbook) and a
--   white-hot column of flame punches straight up (Blender FlameJet) for a beat, a crown of flame (FlameCrown)
--   bursting outward round it, a thin shock ring racing out to the blast radius, the crust thrown out in molten
--   chunks (EmberChunk) cooling black as they fly, dark rocks, a dust wall, a soot mushroom rising, the screen
--   shakes. Bodies the server hit flash fire-orange.
-- Crater (the Epic part, Crater.Duration s): a scorched crater (Crater mesh) with magma cracks cooling, a ring of
--   real flames burning round its rim and low fire across it, embers and heat smoke rising; it dies down through
--   dull red to black at the end. (The Burn on a body is the shared status look, ElementFx.)

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local FireMortar = {}

local SOOT = Color3.fromRGB(30, 24, 22)
local ROCK = Color3.fromRGB(28, 22, 20)

local shells: { [string]: any } = {}
local function key(data, i): string
	return tostring(data.caster) .. ":" .. tostring(data.seq) .. ":" .. tostring(i)
end

-- The point between both palms (Source BothHands).
local function between(char: Model, spellId: string): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 0.25, 0)
	end
	return Common.castPoint(char, spellId)
end

local function dripProps(el, props)
	local base = {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary, el.Primary),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.22 }, { 1, 0.1 } }),
		Speed = NumberRange.new(0, 1.5),
		Acceleration = Vector3.new(0, -45, 0),
		Lifetime = NumberRange.new(0.35, 0.55),
	}
	for k, v in pairs(props or {}) do
		base[k] = v
	end
	return base
end

-- The shell: a white-hot heart, an orange molten skin, a black cracked crust (MagmaShell) round it.
local function makeShell(at: Vector3, el, r: number)
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 1.3,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local skin = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * r * 1.85,
		CFrame = CFrame.new(at),
		Color = el.Primary,
		Transparency = 0.2,
		Parent = heart,
	})
	local crust = Mesh.clone("MagmaShell", {
		Size = Vector3.one * r * 2.1,
		CFrame = CFrame.new(at),
		Material = Enum.Material.Basalt,
		Color = ROCK,
		Parent = heart,
	})
	local h = { heart = heart, skin = skin, crust = crust, r = r }
	function h.place(cf: CFrame, radius: number?)
		local rr = radius or h.r
		h.r = rr
		heart.CFrame = cf
		heart.Size = Vector3.one * rr * 1.3
		skin.CFrame = cf
		skin.Size = Vector3.one * rr * 1.85
		if crust then
			crust.CFrame = cf
			crust.Size = Vector3.one * rr * 2.1
		end
	end
	return h
end

-- ===== charge: molten rock gathering between the palms =====

function FireMortar.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = between(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local shell = makeShell(p0, el, 0.12)
	local att = Instance.new("Attachment")
	att.Parent = shell.heart
	local up = Instance.new("Attachment")
	up.Parent = shell.heart
	local lick = Common.emitter(
		up,
		FR.flame({
			Color = Common.seq(el.Secondary, el.Primary),
			Rate = 20,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(30, 30),
			Speed = NumberRange.new(1.5, 3.5),
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 0.7 }, { 1, 0.15 } }),
			Lifetime = NumberRange.new(0.2, 0.32),
			LightEmission = 0.5,
		})
	)
	local drips = Common.emitter(att, dripProps(el, { Rate = 8 * lod }))
	local smoke = Common.emitter(
		up,
		FR.smoke(SOOT, {
			Rate = if lod > 0.3 then 10 else 0,
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(20, 20),
			Speed = NumberRange.new(2, 3),
			Acceleration = Vector3.new(0, 3, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.8),
		})
	)
	local pull = Common.emitter(
		att,
		FR.streaks(Common.seq(el.Core, el.Secondary), { -- heat streaks drawn in
			Rate = 30 * lod,
			Speed = NumberRange.new(-10, -7),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.16),
			LockedToPart = true,
		})
	)
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local light = Kit.floorLight(p0, el.Light, 12, 2, 0.5, { grow = windUp })
	Common.sound("CastCharge", p0)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		local p = between(char, data.spell)
		if p then
			shell.place(CFrame.new(p) * CFrame.Angles(t * 1.4, t * 2, 0), 0.12 + 0.55 * e)
			up.WorldPosition = p + Vector3.new(0, shell.r, 0)
		end
		-- the crust closes over the core as it gathers: see-through first, solid black by the throw
		if shell.crust then
			shell.crust.Transparency = math.max(0, 0.7 - k * 0.9)
		end
		lick.Size = Common.nseq({ { 0, shell.r * 1.8 }, { 1, shell.r * 0.4 } })
		drips.Rate = (6 + 22 * e) * lod
		if not glinted and k >= 0.8 and p then
			glinted = true
			Kit.starFlash(p, el.Secondary, 3, 2, { pop = false })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			local p = shell.heart.Position
			for _, e in ipairs({ lick, drips, smoke, pull }) do
				e.Enabled = false
			end
			for _, d in ipairs(shell.heart:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Transparency = 1
				end
			end
			shell.heart.Transparency = 1
			Common.cleanup(shell.heart, 1)
			if cancelled then
				Kit.popLight(light, true)
				Common.burst(
					att,
					10,
					dripProps(el, { Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180) })
				)
				Kit.flipBurst(
					p,
					"SmokeRoll",
					3,
					FR.smoke(SOOT, {
						Speed = NumberRange.new(1, 3),
						Acceleration = Vector3.new(0, 4, 0),
						Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
						Lifetime = NumberRange.new(0.5, 0.8),
					})
				)
				Common.sound("CastFizzle", p)
			else
				Kit.popLight(light)
			end
		end,
		position = function(): Vector3
			return shell.heart.Position
		end,
	}
end

-- ===== the throw: the shell on its arc, the landing marked =====

function FireMortar.lob(data)
	local el, spell = Common.element(data.spell)
	if type(data.shots) ~= "table" then
		return
	end
	local flight: number = spell.FlightTime
	for _, s in ipairs(data.shots) do
		local budget = Kit.budget.new(s.from, Kit.isMine(data.caster))
		local lod = budget.lod
		local normal = s.normal or Vector3.yAxis
		local landIn = (s.delay or 0) + flight
		-- the telegraph: a heat circle on the ground, a thin ring closing in, a faint flicker of fire-light
		local mark = Kit.groundMark("rune", s.to, normal, spell.Radius * 1.7, {
			el = el,
			color = el.Primary,
			core = el.Secondary,
			life = landIn + 0.25,
		})
		Arcane.ring(
			Mesh.up(s.to + normal * 0.1, normal),
			spell.Radius * 1.1,
			spell.Radius * 0.15,
			landIn,
			el.Secondary,
			{ thick = 2.5, alpha = 0.15 }
		)
		Arcane.ring(
			Mesh.up(s.to + normal * 0.08, normal),
			spell.Radius * 1.15,
			spell.Radius * 0.2,
			landIn,
			SOOT,
			{ thick = 3, alpha = 0.5, material = Enum.Material.SmoothPlastic }
		)
		-- the heave: a burst of fire off both hands, a star, sparks up the arc, soot
		local upDir = (TechniqueFx.lobAt(s.from, s.to, s.apex, 0.05) - s.from).Unit
		Kit.starFlash(s.from, el.Secondary, 8, 3)
		Kit.flipBurst(s.from, "FireBurstHD", 2, {
			Color = Common.seq(el.Core, el.Secondary, el.Primary),
			Size = Common.nseq({ { 0, 2 }, { 1, 4.5 } }),
			Lifetime = NumberRange.new(0.22, 0.3),
			Speed = NumberRange.new(4, 8),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(25, 25),
			LightEmission = 0.6,
		}, { budget = budget })
		Kit.sparks(s.from, 20, { el = el, dir = upDir, spread = 30, speed = { 30, 65 }, gravity = 40, budget = budget })
		Kit.flipBurst(
			s.from,
			"SmokeRoll",
			3,
			FR.smoke(SOOT, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1 }, { 1, 3.2 } }),
				Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.8),
			}),
			{ budget = budget }
		)
		Common.sound("OrbCast", s.from)
		Common.sound("FlameCast", s.from)

		local shell = makeShell(s.from, el, 0.85)
		local heart = shell.heart
		local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, width / 2, 0)
			a0.Parent = heart
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -width / 2, 0)
			a1.Parent = heart
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = life
			tr.FaceCamera = true
			tr.LightEmission = 1
			tr.Color = color
			tr.Transparency = alpha
			tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
			tr.Parent = heart
		end
		trail(0.45, 0.22, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
		trail(1.8, 0.35, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
		local att = Instance.new("Attachment")
		att.Parent = heart
		-- flames streaming off the shell (world space, so they stream back along the arc)
		Common.emitter(
			att,
			FR.flame({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Rate = 40 * lod + 10,
				Speed = NumberRange.new(0.5, 2),
				SpreadAngle = Vector2.new(180, 180),
				Size = Common.nseq({ { 0, 2.2 }, { 1, 0.6 } }),
				Lifetime = NumberRange.new(0.18, 0.28),
				LightEmission = 0.6,
			})
		)
		Common.emitter(att, dripProps(el, { Rate = 26 * lod, Lifetime = NumberRange.new(0.4, 0.7) }))
		if lod > 0.3 then
			Common.emitter(
				att,
				FR.smoke(SOOT, {
					Rate = 30,
					Speed = NumberRange.new(0.3, 1),
					Size = Common.nseq({ { 0, 1.2 }, { 1, 4 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.35 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 1),
				})
			)
			Common.emitter(
				att,
				FR.embers(el, { Rate = 18, Speed = NumberRange.new(1, 3), Lifetime = NumberRange.new(0.5, 0.9) })
			)
		end
		local entry = { shell = shell, mark = mark, gone = false }
		shells[key(data, s.i)] = entry
		local t0 = -(s.delay or 0)
		local spin = 0
		Kit.every(function(dt, _t)
			if entry.gone then
				return false
			end
			t0 += dt
			if t0 < 0 then
				return true
			end
			spin += dt * 4
			local k = math.clamp(t0 / flight, 0, 1)
			local pos = TechniqueFx.lobAt(s.from, s.to, s.apex, k)
			shell.place(CFrame.new(pos) * CFrame.Angles(spin, spin * 0.6, 0))
			if t0 > flight + 1 then -- the landing never came (lag, caster left): just fade it
				FireMortar.finish(entry)
				return false
			end
			return true
		end)
	end
end

function FireMortar.finish(entry)
	if entry.gone then
		return
	end
	entry.gone = true
	if entry.mark then
		entry.mark:stop()
	end
	local heart = entry.shell.heart
	for _, d in ipairs(heart:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		elseif d:IsA("BasePart") then
			d.Transparency = 1
		end
	end
	heart.Transparency = 1
	Common.cleanup(heart, 1)
end

-- ===== the burning crater (the Epic part) =====

local function crater(point: Vector3, normal: Vector3, el, spell, budget)
	local c = spell.Crater
	if not c then
		return
	end
	local life: number = c.Duration
	local r: number = c.Radius
	local lod = budget.lod
	local g = Kit.findGround(point + normal * 0.5, normal, 6)
	local at = if g then g.position else point
	local n = if g then g.normal else normal
	-- the scorched bowl and the magma cracks cooling to black over its life
	Mesh.play("Crater", {
		cf = Mesh.up(at + n * 0.05, n),
		scale = Vector3.new(r * 0.32, 1.1, r * 0.32),
		time = life + 1.5,
		hold = 0.85,
		color = ROCK,
		material = Enum.Material.Basalt,
		alpha = { 0, 1 },
	})
	Kit.groundMark("magma", at, n, r * 2.1, { el = el, coolTime = life + 0.6, budget = budget })
	-- a ring of real flames round the rim and low fire across the bowl, dying down at the end
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = Mesh.up(at + n * 0.3, n) })
	local emitters = {}
	local count = if lod >= 1 then 8 elseif lod >= 0.5 then 5 else 3
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + math.random() * 0.3
		local att = Instance.new("Attachment")
		att.Position = Vector3.new(math.cos(a) * r * 0.85, 0, math.sin(a) * r * 0.85)
		att.Parent = holder
		table.insert(
			emitters,
			Common.emitter(
				att,
				FR.flame({
					Color = Common.seq(el.Core, el.Secondary, el.Primary),
					Rate = 7,
					EmissionDirection = Enum.NormalId.Top,
					SpreadAngle = Vector2.new(12, 12),
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 4, 0),
					Size = Common.nseq({ { 0, 2.2 }, { 0.6, 1.6 }, { 1, 0.3 } }),
					Lifetime = NumberRange.new(0.45, 0.7),
					LightEmission = 0.5,
				})
			)
		)
	end
	-- low fire licking across the bowl and embers rising out of it (emitted from the whole flat holder part)
	local bowl = Common.part({
		Size = Vector3.new(r * 1.5, 0.2, r * 1.5),
		Transparency = 1,
		CFrame = Mesh.up(at + n * 0.3, n),
	})
	local mid = bowl
	table.insert(
		emitters,
		Common.emitter(
			bowl,
			FR.flame({
				Color = Common.seq(el.Secondary, el.Primary),
				Rate = 14 * lod + 4,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(1, 2.5),
				Size = Common.nseq({ { 0, 1.2 }, { 1, 0.3 } }),
				Lifetime = NumberRange.new(0.35, 0.55),
				LightEmission = 0.4,
			})
		)
	)
	table.insert(
		emitters,
		Common.emitter(
			bowl,
			FR.embers(el, {
				Rate = 12 * lod,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(2, 5),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.4),
			})
		)
	)
	if lod > 0.3 then
		table.insert(
			emitters,
			Common.emitter(
				mid,
				FR.smoke(SOOT, {
					Rate = 5,
					EmissionDirection = Enum.NormalId.Top,
					Speed = NumberRange.new(2, 4),
					Acceleration = Vector3.new(0, 2, 0),
					Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.2, 0.55 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.5),
				})
			)
		)
	end
	-- it dies down: flames shrink and dull from orange toward dark red over the last second, then stop
	Kit.every(function(_dt, t)
		if not holder.Parent then
			return false
		end
		local left = life - t
		if left <= 0 then
			for _, e in ipairs(emitters) do
				e.Enabled = false
			end
			Common.cleanup(holder, 1.6)
			Common.cleanup(bowl, 1.8)
			return false
		end
		if left < 1 then
			local k = 1 - left
			for i = 1, count do
				local e = emitters[i]
				e.Size = Common.nseq({ { 0, 2.2 * (1 - 0.7 * k) }, { 1, 0.2 } })
				e.Color = Common.seq(el.Secondary:Lerp(el.Primary, k), el.Primary:Lerp(SOOT, k))
			end
		end
		return true
	end)
end

-- ===== the landing =====

function FireMortar.land(data)
	local el, spell = Common.element(data.spell)
	local entry = shells[key(data, data.i)]
	shells[key(data, data.i)] = nil
	if entry then
		FireMortar.finish(entry)
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	if normal.Magnitude < 1e-3 then
		normal = Vector3.yAxis
	end
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.outcome == "blocked" then -- a deflect wave caught it: it bursts in the air in a small fireball
		Kit.impact(point, { el = el, normal = normal, size = 0.7, budget = budget, sparks = 20, sound = "OrbImpact" })
		return
	end
	local r: number = data.radius or spell.Radius or 10
	-- owner review: the sky went black and the fireball filled the screen: a lighter dim, a smaller fireball
	Kit.stage({ from = point, hold = 0.1, worldOnly = true, world = 0.22, tint = el.Light })
	-- the base hit (star, fireball flipbook, glow mass, floor light, sparks, ring, embers, smoke, magma mark)
	Kit.impact(point, {
		el = el,
		normal = normal,
		size = 1.25,
		budget = budget,
		sparks = 40,
		smoke = true,
		mark = "magma",
		markSize = r * 1.6,
		markOpts = { coolTime = 2.2 },
		shake = 0.8,
		sound = "SlamImpact",
	})
	Common.sound("OrbImpact", point)
	local up = normal
	-- a white-hot column of flame punching straight up for a beat, an orange one a little longer
	if Mesh.has("FlameJet") then
		Mesh.play("FlameJet", {
			cf = Mesh.up(point + up * 3.5, up),
			scale = Vector3.new(1.6, 2.6, 1.6),
			grow = Vector3.new(0.5, 1.5, 0.5),
			time = 0.12,
			hold = 0,
			color = el.Core,
			alpha = { 0, 1 },
		})
		Mesh.play("FlameJet", {
			cf = Mesh.up(point + up * 4, up),
			scale = Vector3.new(2.6, 3, 2.6),
			grow = Vector3.new(0.3, 1.6, 0.3),
			time = 0.32,
			hold = 0.05,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.15, 1 },
		})
	else
		Mesh.play("Needle", {
			cf = Mesh.along(point + up * 5, up),
			scale = Vector3.new(9, 5, 9),
			time = 0.06,
			cut = true,
			color = el.Core,
		})
	end
	-- a crown of flame bursting outward round it
	if Mesh.has("FlameCrown") then
		local crownCf = Mesh.up(point + up * 0.2, up)
		Mesh.play("FlameCrown", {
			cf = crownCf * CFrame.new(0, 1.4, 0),
			scale = Vector3.new(1.8, 2.6, 1.8),
			grow = Vector3.new(r * 0.32, 0.45, r * 0.32),
			time = 0.34,
			hold = 0.12,
			color = el.Secondary,
			colorTo = el.Primary,
			alpha = { 0.1, 1 },
		})
		Mesh.play("FlameCrown", {
			cf = crownCf * CFrame.new(0, 1, 0) * CFrame.Angles(0, 0.4, 0),
			scale = Vector3.new(1.3, 1.8, 1.3),
			grow = Vector3.new(r * 0.25, 0.35, r * 0.25),
			time = 0.18,
			hold = 0.08,
			color = el.Core,
			colorTo = el.Secondary,
			alpha = { 0.05, 1 },
		})
	end
	-- a thin shock ring racing out to the edge of the blast, a soot twin just behind it
	Arcane.ring(Mesh.up(point + up * 0.15, up), 1.5, r * 1.05, 0.28, el.Secondary, { thick = 1.6 })
	Arcane.ring(
		Mesh.up(point + up * 0.12, up),
		1.6,
		r * 1.1,
		0.32,
		SOOT,
		{ thick = 2, alpha = 0.4, material = Enum.Material.SmoothPlastic }
	)
	-- the crust thrown out as molten chunks cooling black as they fly, dark rocks and dust
	Kit.spread({
		function()
			if Mesh.has("EmberChunk") then
				for _ = 1, (if budget.lod >= 1 then 9 elseif budget.lod >= 0.5 then 5 else 2) do
					local out = (up + Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 2).Unit
					Mesh.play("EmberChunk", {
						cf = CFrame.new(point + up * 0.8) * Mesh.randomTurn(),
						scale = 0.45 + math.random() * 0.55,
						vel = out * (26 + math.random() * 26),
						gravity = 90,
						drag = 0.5,
						spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16,
						time = 0.9 + math.random() * 0.5,
						hold = 0.75,
						color = el.Secondary,
						colorTo = ROCK,
						alpha = { 0, 1 },
					})
				end
			end
		end,
		function()
			local look = Kit.findGround(point + up, up, 6)
			if look then
				local dark = table.clone(look)
				dark.color = look.color:Lerp(ROCK, 0.7)
				Mesh.throwRocks(look.position, look.normal, r * 0.5, dark, if budget.lod >= 1 then 6 else 3, 1.2)
			end
		end,
		function()
			if budget.lod >= 0.5 then
				Kit.flipBurst(point + up, "DustBurst", 6, {
					Color = ColorSequence.new(Color3.fromRGB(120, 108, 98)),
					Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
					Speed = NumberRange.new(14, 22),
					Drag = 4,
					SpreadAngle = Vector2.new(80, 10),
					EmissionDirection = Enum.NormalId.Top,
					Lifetime = NumberRange.new(0.8, 1.2),
				}, { budget = budget })
			end
		end,
		function()
			-- a soot mushroom rising off the blast
			Kit.flipBurst(
				point + up * 2,
				"SmokeRoll",
				if budget.lod >= 1 then 6 else 3,
				FR.smoke(SOOT, {
					Speed = NumberRange.new(4, 9),
					Acceleration = Vector3.new(0, 5, 0),
					SpreadAngle = Vector2.new(30, 30),
					EmissionDirection = Enum.NormalId.Top,
					Size = Common.nseq({ { 0, 3 }, { 1, 8 } }),
					Transparency = Common.nseq({ { 0, 0.25 }, { 1, 1 } }),
					Lifetime = NumberRange.new(1, 1.6),
				}),
				{ budget = budget }
			)
		end,
	}, 2)
	-- the bodies the server really hit flash fire orange (never near-white)
	if type(data.victims) == "table" then
		for _, v in ipairs(data.victims) do
			if typeof(v) == "Instance" and v:IsA("Model") then
				FR.overlay(v, el.Primary:Lerp(el.Secondary, 0.25))
			end
		end
	end
	crater(point, up, el, spell, budget)
end

-- end one shell's flight (Epic Fire Rain draws its own small landing)
function FireMortar.finishShot(data)
	local entry = shells[key(data, data.i)]
	shells[key(data, data.i)] = nil
	if entry then
		FireMortar.finish(entry)
	end
end
FireMortar.makeShell = makeShell
FireMortar.crater = crater -- (point, normal, el, spell, budget): the burning crater of a Crater option -- (Epic Giant Fireball, Inferno Vortex reuse the molten shell)

return FireMortar
