-- Shared look pieces for the Rare Techniques 8-14 (Phase E wave 2, 2026-12-10): Fissure, Bounce Bomb, Fortress,
-- Leap Slam, Crush, Ram, Laser Orb. They are cast in Arcane (PHASE_E_BRIEF "Wave 2"), so they use the Arcane look
-- family (Fx/Arcane.luau: blue-white energy with white-hot cores, thin rings and runes, a thin gold "force"
-- accent, navy smoke and dark rock next to the glow). Each spell module adds its own signature layers on top
-- (W-038: each technique still looks like itself).
--
-- TechniqueFx.overlay(el) -> Color3          the hit-overlay colour: saturated blue, never near-white
-- TechniqueFx.flashVictims(victims, el, opts)   hit overlay + a small star + sparks on the bodies the server hit
-- TechniqueFx.groundCharge(data, windUp, opts) -> { stop(cancelled), position() }   energy gathering at the feet
-- TechniqueFx.slam(center, normal, r, el, opts) -> budget   a heavy arcane ground slam (the base layer)
-- TechniqueFx.crackLine(a, b, normal, el, opts) -> handle   a thin glowing crack that cools to dark (heat() re-heats)
-- TechniqueFx.bodyHit(point, el, data, minGap)   (NEW, Techniques 15-21) a server BodyHit: overlay + star + sparks
-- TechniqueFx.pathFlash / ghost / skyRune   (Techniques 22-28) bodies passed, after-images, a rune in the sky
-- NEW for Techniques 1-7 (Mortar..Comet): flyShots / endShot (small server-flown shots), lobAt (a lobbed arc).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local TechniqueFx = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD

-- The struck-body colour (Uncommon review: pale overlays paint bodies near-white): the saturated electric blue,
-- lifted a little toward cyan so it still reads on dark clothes.
function TechniqueFx.overlay(el): Color3
	return el.Primary:Lerp(el.Secondary, 0.3)
end

-- when each body last got an overlay from these spells (lingering effects flash a body at most once a second)
local lastOverlay: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

-- The bodies the server really hit (data.victims): overlay once, a 2-frame star and a few streak sparks.
-- opts: dir (spark direction), budget, size (star size, 4), delay (seconds, 0),
--       minGap (seconds: skip the overlay if this body got one from here less than minGap ago; Laser Orb uses 1)
function TechniqueFx.flashVictims(victims: { Model }?, el, opts: any?)
	local o = opts or {}
	if type(victims) ~= "table" then
		return
	end
	local color = TechniqueFx.overlay(el)
	for _, victim in ipairs(victims) do
		local function go()
			local vr = typeof(victim) == "Instance" and victim.Parent and Targets.root(victim)
			if not vr then
				return
			end
			local now = os.clock()
			if not o.minGap or now - (lastOverlay[victim] or -math.huge) >= o.minGap then
				lastOverlay[victim] = now
				Kit.hitOverlay(victim, color)
			end
			Kit.starFlash(vr.Position, el.Secondary, o.size or 4, 2, { pop = false })
			Kit.sparks(vr.Position, 10, {
				el = el,
				color = el.Secondary,
				dir = o.dir,
				spread = if o.dir then 50 else nil,
				speed = { 20, 45 },
				budget = o.budget,
			})
		end
		if (o.delay or 0) > 0 then
			task.delay(o.delay, go)
		else
			go()
		end
	end
end

-- ===== the charge at the feet (Source "Ground" / "Feet") =====

-- Energy gathering at the feet while the spell charges: a rune sigil under the body, thin rings spinning low
-- round the legs and tightening, streak sparks drawn down into the ground, small arcs crawling over the floor, a
-- floor light growing (popped on the release), a star glint just before it goes.
-- opts: sigil (diameter, 7), rings (count, 2), cage (start radius, 3.4), height (ring height over the floor, 0.6),
--       arcs (true), gold (true), color (sigil colour)
function TechniqueFx.groundCharge(data, windUp: number, opts: any?)
	local o = opts or {}
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return nil
	end
	local el = Common.element(data.spell)
	local budget = Kit.budget.new(root.Position, Kit.isMine(char))
	local lod = budget.lod
	local function floorAt(): (Vector3, Vector3)
		local look = Ground.find(root.Position, Vector3.yAxis, 8)
		if look then
			return look.position, look.normal
		end
		return root.Position - Vector3.new(0, 3, 0), Vector3.yAxis
	end
	local floor, up = floorAt()
	local rune = Arcane.sigil(floor, up, o.sigil or 7, {
		el = el,
		color = o.color or el.Secondary,
		life = windUp + 0.25,
		spin = 1.6,
	})
	local hub, hubAtt = Common.anchor(CFrame.lookAt(floor + up * 0.1, floor + up * 2), windUp + 1.5)
	hub.Size = Vector3.new(4, 0.2, 4)
	local pull = Common.emitter(hubAtt, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 3 }, { 1, 1.8 } }),
		Color = Common.seq(el.Secondary, WHITE),
		LightEmission = 1,
		Brightness = 2,
		Size = Common.nseq({ { 0, 0.08 }, { 1, 0.15 } }),
		Transparency = Common.nseq({ { 0, 0.6 }, { 0.5, 0 }, { 1, 0 } }),
		Speed = NumberRange.new(-14, -9),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Lifetime = NumberRange.new(0.2, 0.26),
		Rate = math.floor(90 * lod),
		LockedToPart = true,
	})
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local wisp = Common.emitter(
		hubAtt,
		Arcane.smoke(el.Dark, {
			Rate = if lod >= 0.5 then 8 else 0,
			Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(60, 60),
			Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.25, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.8),
		})
	)
	local done = false
	local cage0 = o.cage or 3.4
	local height = o.height or 0.6
	local cage = Arcane.gyro({
		count = o.rings or (if lod >= 1 then 3 else 2),
		colors = if o.gold == false then { WHITE, el.Secondary } else { WHITE, el.Secondary, GOLD },
		radius = cage0,
		alpha = 0.4,
		spin = 6,
		centre = function()
			if done or not root.Parent then
				return nil
			end
			local f, u = floorAt()
			return f + u * height
		end,
	})
	local light = Kit.floorLight(floor, el.Light, 11, 2, 0.45, { budget = budget, grow = windUp })
	Common.sound("SlamCharge", root)

	local handle = {}
	local nextArc = 0
	local glinted = false
	function handle.position(): Vector3
		return (floorAt())
	end
	function handle.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		pull.Enabled = false
		wisp.Enabled = false
		cage.stop()
		if rune then
			rune:stop()
		end
		Kit.popLight(light, cancelled)
		Common.cleanup(hub, 1)
		if cancelled then
			local p = (floorAt())
			Kit.sparks(p + Vector3.new(0, 0.5, 0), 12, { el = el, speed = { 6, 14 }, gravity = 50, lod = lod })
			Common.burst(
				hubAtt,
				3,
				Arcane.smoke(el.Dark, {
					Speed = NumberRange.new(1, 3),
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 0.35 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.7),
				})
			)
			Common.sound("CastFizzle", p)
		end
	end
	Kit.every(function(dt, t)
		if done then
			return false
		end
		if not root.Parent or t > windUp + 2 then
			task.defer(handle.stop, false)
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local f, u = floorAt()
		hub.CFrame = CFrame.lookAt(f + u * 0.1, f + u * 2)
		cage.radius = cage0 - (cage0 * 0.55) * k
		cage.alpha = 0.4 - 0.3 * k
		pull.Rate = (40 + 110 * k) * lod
		nextArc -= dt
		if o.arcs ~= false and nextArc <= 0 and lod >= 0.5 then
			nextArc = 0.06 - 0.03 * k
			local a = math.random() * math.pi * 2
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local q = f + u * 0.15 + d * (0.6 + math.random() * cage0 * 0.8)
			local q2 = q + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2.4
			Common.arc(q, q2, WHITE, 0.05, 0.06, 0.35, 3)
			Common.arc(q, q2, el.Secondary, 0.12, 0.05, 0.35, 3)
		end
		if not glinted and k >= 0.75 then
			glinted = true
			Kit.starFlash(f + u * 1.2, el.Secondary, 5, 3, { pop = false })
		end
		return true
	end)
	return handle
end

-- ===== the heavy arcane slam (base layer) =====

-- A heavy hit on the ground: star, white ground flash, razor-thin shock rings (white / cyan / navy twin), a gold
-- force ring, an upright air front, streak sparks, crescents rising, broken ground (cracks cooling to navy, slabs,
-- pebbles), dark rocks and crystal splinters thrown up, cool grey dust rolling out, navy smoke at the core, embers
-- and small arcs crackling over the cracks for a while. Returns the budget.
-- opts: budget, mine, scale (1 = Force Slam size), gold (true), dome (false: the HexDome burst), crater (true),
--       rocks (count), shards (count), dust (true), slashes (count), crackle (seconds, 1.2), shake (0.6),
--       sound ("SlamImpact"), front (true), victims (bodies to flash, flashed as the wave reaches them)
function TechniqueFx.slam(center: Vector3, normal: Vector3, r: number, el, opts: any?)
	local o = opts or {}
	local budget = o.budget or Kit.budget.new(center, o.mine)
	local lod = budget.lod
	local sc = o.scale or 1
	local lift = center + normal * 0.25
	local _, att = Common.anchor(CFrame.lookAt(lift, lift + normal), 4)

	-- frame one
	Kit.starFlash(center + normal * 1.5, el.Secondary, 12 * sc, 3)
	Common.disc(center + normal * 0.08, normal, WHITE, 3 * sc, r * 1.1, 0.07, 0.05)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(lift, normal), scale = 2 * sc, time = 0.05, cut = true, dark = false }, el)
	if o.dome then
		local dome = Arcane.neon("HexDome", el.Secondary, 0.2)
		if dome then
			local tpl = dome.Size
			local cf = Mesh.up(center, normal)
			Kit.every(function(_dt, t)
				local k = t / 0.3
				if k >= 1 or not dome.Parent then
					dome:Destroy()
					return false
				end
				local g = 1 - (1 - k) ^ 3
				local s = (1 + (r - 1) * g) / (tpl.X / 2)
				dome.Size = Vector3.new(tpl.X * s, tpl.Y * s * 0.5 * (1 - 0.6 * k), tpl.Z * s)
				dome.CFrame = cf * CFrame.new(0, dome.Size.Y / 2 - 0.2, 0)
				dome.Transparency = 0.2 + 0.8 * k ^ 1.4
				return true
			end)
		end
	end
	Kit.floorLight(center, el.Light, math.min(r * 1.6, 18), 2.4, 0.55, { budget = budget, reach = 4 })

	-- the shock
	Arcane.shockRings(center, normal, r, el, 0.32)
	if o.gold ~= false then
		Arcane.ring(Mesh.up(center + normal * 0.12, normal), 1, r * 0.75, 0.4, GOLD, { thick = 2, alpha = 0.1 })
	end
	if o.front ~= false then
		Mesh.play("ShockFront", {
			cf = Mesh.up(lift, normal),
			scale = Vector3.new(r * 0.1, 3.5 * sc, r * 0.1),
			grow = Vector3.new(9, 0.4, 9),
			time = 0.32,
			hold = 0,
			color = el.Secondary,
			alpha = { 0.45, 1 },
		})
	end
	task.delay(0.04, function()
		Kit.sparks(att, math.floor(36 * sc), {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 65,
			speed = { 40, 90 },
			life = { 0.2, 0.45 },
			gravity = 70,
			drag = 5,
			budget = budget,
		})
		if o.gold ~= false then
			Kit.sparks(
				lift + normal * 0.5,
				12,
				{ color = GOLD, speed = { 30, 60 }, life = { 0.15, 0.3 }, budget = budget }
			)
		end
	end)
	Arcane.risingSlashes(center, el, o.slashes or (if lod >= 1 then 4 else 2), { el.Secondary, GOLD, WHITE }, 1.5 + sc)
	if o.victims then
		TechniqueFx.flashVictims(o.victims, el, { budget = budget, dir = normal, delay = 0.04 })
	end

	-- the ground breaks
	local look = nil
	if o.crater ~= false then
		look = Ground.impact(center, normal, r * 0.6, {
			glow = el.Primary,
			glowCore = WHITE,
			glowTime = 1.2,
			crackScale = 1.3,
			slabs = if lod >= 1 then math.floor(10 * sc) else 5,
			pebbleCount = if lod >= 1 then 8 else 4,
		})
		Mesh.rock("Crater", {
			cf = Mesh.up(center + normal * 0.05, normal),
			scale = Vector3.new(r * 0.18, 1.1, r * 0.18),
			grow = Vector3.new(1.15, 1.1, 1.15),
			time = 3,
			hold = 0.85,
		}, look)
	else
		look = Ground.find(center, normal, 6)
	end
	if look then
		local darkLook = table.clone(look)
		darkLook.color = look.color:Lerp(Arcane.ROCK, 0.7)
		Mesh.throwRocks(center, normal, r * 0.4, darkLook, o.rocks or math.max(3, math.floor(8 * lod * sc)), sc)
	end
	Arcane.shatter(center + normal * 0.6, o.shards or math.max(3, math.floor(7 * lod)), el, {
		dir = normal,
		spread = 0.9,
		speed = { 16, 34 },
		scale = 0.85,
	})
	if o.dust ~= false and look then
		local dustColor = look.color:Lerp(Arcane.DUST, 0.6)
		local _, dustAtt = Common.anchor(CFrame.lookAt(lift + normal * 0.4, lift + normal * 2), 3)
		Kit.flipBurst(dustAtt, "DustBurst", math.floor(14 * sc), {
			Color = ColorSequence.new(dustColor),
			EmissionDirection = Enum.NormalId.Front,
			SpreadAngle = Vector2.new(88, 88),
			Speed = NumberRange.new(r * 1.1, r * 1.7),
			Drag = 3.5,
			Acceleration = Vector3.new(0, 1, 0),
			Size = Common.nseq({ { 0, 2.5 * sc }, { 1, 7 * sc } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.4 }, { 1, 1 } }),
			Lifetime = NumberRange.new(1, 1.5),
			LightInfluence = 0,
			LightEmission = 0,
		}, { budget = budget })
	end
	if lod >= 0.5 then
		Kit.flipBurst(
			att,
			"SmokeRoll",
			4,
			Arcane.smoke(el.Dark, {
				Size = Common.nseq({ { 0, 3 * sc }, { 1, 6 * sc } }),
				Speed = NumberRange.new(2, 5),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.8, 1.1),
			}),
			{ budget = budget }
		)
	end

	-- the tail: embers, arcs crackling over the cracks
	task.delay(0.3, function()
		Kit.flipBurst(
			att,
			"EmberSpecks",
			14,
			Arcane.embers(el, {
				EmissionDirection = Enum.NormalId.Front,
				SpreadAngle = Vector2.new(70, 70),
				Speed = NumberRange.new(4, 10),
				Acceleration = Vector3.new(0, 3, 0),
				Lifetime = NumberRange.new(0.8, 1.4),
			}),
			{ budget = budget }
		)
	end)
	local crackle = o.crackle or 1.2
	local nextCrackle = 0.25
	Kit.every(function(_dt, t)
		if t > crackle then
			return false
		end
		if t >= nextCrackle and lod >= 0.5 then
			nextCrackle = t + 0.05 + t * 0.1
			local a = math.random() * math.pi * 2
			local q = center + Vector3.new(math.cos(a), 0, math.sin(a)) * math.random() * r * 0.5 + normal * 0.2
			local d = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			if d.Magnitude > 1e-3 then
				local q2 = q + d.Unit * (1.5 + math.random() * 2)
				Common.arc(q, q2, WHITE, 0.06, 0.07, 0.4, 3)
				Common.arc(q, q2, el.Secondary, 0.14, 0.06, 0.4, 3)
			end
		end
		return true
	end)

	Common.sound(o.sound or "SlamImpact", center)
	Common.shake(o.shake or 0.6, 0.35, center, 50)
	return budget
end

-- ===== a glowing crack line =====

-- A thin crack from a to b lying on the ground (up = normal): a white-hot Neon core inside a wider blue glow and a
-- dark scar under both; it glows white, cools to the blue, then to a dim ember and near-black, thinning, over
-- `life` seconds, then fades. opts: width (0.22), life (1.6). Returns a handle (or nil):
--   handle:heat(hold)  back to white-hot for `hold` seconds, then it cools again over the rest of its life
--   handle:stop()      fade out now
function TechniqueFx.crackLine(a: Vector3, b: Vector3, normal: Vector3, el, opts: any?)
	local o = opts or {}
	local d = b - a
	local len = d.Magnitude
	if len < 0.05 then
		return nil
	end
	local w = o.width or 0.22
	local mid = (a + b) / 2 + normal * 0.04
	local cf = CFrame.lookAt(mid, mid + d, normal)
	local scar = Common.part({
		Size = Vector3.new(w * 3.2, 0.06, len + w),
		CFrame = cf * CFrame.new(0, -0.02, 0),
		Color = el.Dark:Lerp(Color3.new(), 0.5),
		Material = Enum.Material.SmoothPlastic,
		Transparency = 0.1,
	})
	local glow = Common.part({
		Size = Vector3.new(w * 2, 0.08, len + w * 0.5),
		CFrame = cf,
		Color = el.Primary,
		Transparency = 0.25,
	})
	local core = Common.part({
		Size = Vector3.new(w * 0.7, 0.1, len),
		CFrame = cf * CFrame.new(0, 0.02, 0),
		Color = WHITE,
	})
	local dark = el.Dark
	local ember = el.Primary:Lerp(dark, 0.5)
	local black = dark:Lerp(Color3.new(), 0.6)
	local life = o.life or 1.6
	local coolStart = os.clock()
	local coolLen = life
	local endAt = coolStart + life
	local hotUntil = 0
	local handle = {}
	function handle.heat(_self, hold: number)
		local now = os.clock()
		hotUntil = now + hold
		coolStart = hotUntil
		coolLen = math.max(endAt - coolStart, 0.6)
		endAt = coolStart + coolLen
	end
	function handle.stop(_self)
		endAt = os.clock()
	end
	Kit.every(function(_dt, _t)
		if not core.Parent then
			return false
		end
		local now = os.clock()
		if now >= endAt then
			core:Destroy()
			glow:Destroy()
			Kit.fade(scar, 0.6, { thin = "X" })
			return false
		end
		if now < hotUntil then
			core.Color = WHITE
			glow.Color = el.Secondary
			core.Size = Vector3.new(w * 0.8, 0.1, len)
			glow.Size = Vector3.new(w * 2.4, 0.08, len + w * 0.5)
			glow.Transparency = 0.15 + math.random() * 0.1 -- a tremble
			return true
		end
		local k = math.clamp((now - coolStart) / coolLen, 0, 1)
		local c
		if k < 0.15 then
			c = WHITE:Lerp(el.Secondary, k / 0.15)
		elseif k < 0.5 then
			c = el.Secondary:Lerp(ember, (k - 0.15) / 0.35)
		else
			c = ember:Lerp(black, (k - 0.5) / 0.5)
		end
		core.Color = c
		glow.Color = c:Lerp(el.Primary, 0.4 * (1 - k))
		core.Size = Vector3.new(w * 0.7 * (1 - 0.7 * k), 0.1, len)
		glow.Size = Vector3.new(w * 2 * (1 - 0.6 * k), 0.08, len + w * 0.5)
		glow.Transparency = 0.25 + 0.75 * k
		return true
	end)
	return handle
end

-- ===== NEW (Rare Techniques 1-7, Phase E wave 2): small server-flown shots and lobbed shells =====
-- Shared flight bookkeeping only: each spell module draws its own shot (W-038).
--
-- TechniqueFx.flyShots(data, o)   draws every shot of a server "shots" message (data.list = { tag, from, dir })
--   o.speed / o.range   the shot's numbers (same as the server's, Forms/Shot.luau)
--   o.make(from, dir, i, budget) -> shot   the look; shot:place(pos, dir, dt) every frame,
--   shot:stop(point, normal, victim, outcome, budget)   it ends (outcome "local": this screen's own hit test)
--   o.radius            hit test radius on this screen (default 0.5)
-- TechniqueFx.endShot(data, overlay)   a server "shotEnd": ends the shot there (if this screen hasn't), and flashes
--   the struck body (overlay = the colour) when the server says it really hit.
-- TechniqueFx.lobAt(from, to, apex, k)   where a lobbed shell is at k (0..1): the same maths as server Forms/Lob.

local shotsLive: { [string]: any } = {}
local function shotKey(data, tag): string
	return tostring(data.caster) .. ":" .. tostring(data.seq) .. ":" .. tostring(tag)
end

function TechniqueFx.flyShots(data, o)
	if type(data.list) ~= "table" or #data.list == 0 then
		return
	end
	local budget = Kit.budget.new(data.list[1].from, Kit.isMine(data.caster))
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { Common.Folder }
	if typeof(data.caster) == "Instance" then
		table.insert(ignore, data.caster)
	end
	params.FilterDescendantsInstances = ignore
	for i, s in ipairs(data.list) do
		local key = shotKey(data, s.tag)
		local old = shotsLive[key]
		if old and old.ended then
			continue -- the server's end came first (lag): nothing to fly
		end
		local shot = o.make(s.from, s.dir, i, budget)
		local entry = { shot = shot, ended = false, pos = s.from, dir = s.dir, budget = budget }
		shotsLive[key] = entry
		local traveled = 0
		Kit.every(function(dt, _t)
			if entry.ended then
				return false
			end
			local step = math.min(o.speed * dt, o.range - traveled)
			local hit = workspace:Spherecast(entry.pos, o.radius or 0.5, entry.dir * step, params)
			if hit then
				local model = hit.Instance:FindFirstAncestorOfClass("Model")
				local body = model and model:FindFirstChildOfClass("Humanoid") and model or nil
				entry.ended = true
				shot:stop(hit.Position, hit.Normal, body, "local", budget)
				return false
			end
			entry.pos += entry.dir * step
			traveled += step
			shot:place(entry.pos, entry.dir, dt)
			if traveled >= o.range - 1e-3 then
				entry.ended = true
				shot:stop(entry.pos, -entry.dir, nil, "fizzle", budget)
				return false
			end
			return true
		end)
		task.delay(o.range / math.max(o.speed, 1) + 2, function()
			if shotsLive[key] == entry then
				shotsLive[key] = nil
			end
		end)
	end
end

function TechniqueFx.endShot(data, overlay: Color3?)
	local key = shotKey(data, data.tag)
	local entry = shotsLive[key]
	if not entry then
		shotsLive[key] = { ended = true } -- ended before it started here: a late "shots" is skipped
		task.delay(2, function()
			if shotsLive[key] and not shotsLive[key].shot then
				shotsLive[key] = nil
			end
		end)
	elseif not entry.ended then
		entry.ended = true
		entry.shot:stop(data.point, data.normal or Vector3.yAxis, data.victim, data.outcome, entry.budget)
	end
	-- the server's word on who was really struck
	if overlay and data.outcome == "hit" and typeof(data.victim) == "Instance" and data.victim.Parent then
		local now = os.clock()
		if now - (lastOverlay[data.victim] or -math.huge) >= 0.3 then
			lastOverlay[data.victim] = now
			Kit.hitOverlay(data.victim, overlay)
		end
	end
end

function TechniqueFx.lobAt(from: Vector3, to: Vector3, apex: number, k: number): Vector3
	return from:Lerp(to, k) + Vector3.new(0, 4 * apex * k * (1 - k), 0)
end

-- ===== added by Rare Techniques 22-28 (Rolling Orb, Cage, Pin, Bulldozer, Sky Lift, Bomber Run, Grapple) =====

-- Look only (the server decides the hits): every body (not `char`) within `radius` of the segment prev -> now that
-- isn't in `passed` yet gets the overlay, a 2-frame star and streak sparks along `dir`, and is put in `passed`.
function TechniqueFx.pathFlash(
	char: Model,
	prev: Vector3,
	now: Vector3,
	radius: number,
	passed: { [Instance]: boolean },
	el,
	dir: Vector3?,
	budget: any?
)
	local ab = now - prev
	local len2 = ab:Dot(ab)
	for _, victim in ipairs(Targets.all()) do
		local vr = victim ~= char and not passed[victim] and Targets.root(victim)
		if vr then
			local k = if len2 > 1e-6 then math.clamp((vr.Position - prev):Dot(ab) / len2, 0, 1) else 0
			if (prev + ab * k - vr.Position).Magnitude <= radius then
				passed[victim] = true
				TechniqueFx.flashVictims({ victim }, el, { dir = dir, budget = budget, size = 5 })
			end
		end
	end
end

-- After-images: a pale see-through copy of every body part where it is now, thinning out over `time` (0.22).
function TechniqueFx.ghost(char: Model, el, time: number?)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and p.Size.Magnitude < 8 then
			local g = Common.part({
				Size = p.Size * 1.02,
				CFrame = p.CFrame,
				Color = WHITE:Lerp(el.Secondary, 0.55),
				Transparency = 0.55,
			})
			Kit.fade(g, time or 0.22, { thin = "XZ" })
		end
	end
end

-- ===== NEW (Techniques 15-21, Phase E wave 2): Laser Gate, Sky Beam, Tractor Beam, Lance, Dome, Giant Drop, Vortex =====

-- A body hit by one of these spells (server "BodyHit", routed by Fx/init.luau to the spell module's hit()): the
-- blue overlay (at most once every minGap seconds per body, for lingering spells), a small star and sparks along
-- the push. minGap: seconds (nil = always).
function TechniqueFx.bodyHit(point: Vector3, el, data, minGap: number?)
	local victim = data and data.victim
	if typeof(victim) ~= "Instance" then
		return
	end
	local budget = Kit.budget.new(point, Kit.isMine(nil, victim))
	TechniqueFx.flashVictims({ victim :: Model }, el, {
		dir = if typeof(data.dir) == "Vector3" and data.dir.Magnitude > 0.1 then data.dir else nil,
		budget = budget,
		size = 3.5,
		minGap = minGap,
	})
end

-- A rune circle in the sky (RuneSigil facing down): white over a faint cyan copy, popping in and turning; where()
-- gives its centre each frame (nil ends it). Returns { stop() } (it thins out over 0.25 s).
function TechniqueFx.skyRune(el, size: number, where: () -> Vector3?)
	local core = Arcane.neon("RuneSigil", WHITE, 1)
	local glow = Arcane.neon("RuneSigil", el.Secondary, 1)
	local tpl = core and core.Size
	local stopAt: number? = nil
	local h = {}
	function h.stop()
		if not stopAt then
			stopAt = 0
		end
	end
	if not core or not glow or not tpl then
		if core then
			core:Destroy()
		end
		if glow then
			glow:Destroy()
		end
		return h
	end
	local t0 = os.clock()
	Kit.every(function(_dt, t)
		local at = where()
		if stopAt == 0 then
			stopAt = t
		end
		local fade = if stopAt then math.clamp((t - stopAt) / 0.25, 0, 1) else 0
		if not at or fade >= 1 then
			core:Destroy()
			glow:Destroy()
			return false
		end
		local grow = 1 - (1 - math.clamp(t / 0.15, 0, 1)) ^ 3
		local d = size * (0.6 + 0.4 * grow)
		local s = d / tpl.X
		local thin = math.max(1 - fade, 0.05)
		local cf = Mesh.up(at, -Vector3.yAxis, (os.clock() - t0) * 1.4)
		core.Size = Vector3.new(tpl.X * s, tpl.Y * thin, tpl.Z * s)
		core.CFrame = cf
		core.Transparency = 0.45 + 0.55 * (1 - grow) + 0.5 * fade
		glow.Size = Vector3.new(tpl.X * s * 1.03, tpl.Y * 2 * thin, tpl.Z * s * 1.03)
		glow.CFrame = cf * CFrame.new(0, 0.03, 0)
		glow.Transparency = 0.6 + 0.4 * (1 - grow) + 0.4 * fade
		return true
	end)
	return h
end

return TechniqueFx
