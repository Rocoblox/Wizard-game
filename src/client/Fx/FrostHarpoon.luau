-- Frost Harpoon look (Epic pilot, Element + Technique: Frost + Harpoon = Bolt + Frost + Hook; Source "RightHand",
-- pose "FrostHarpoon"). "Long-range hook, in Frost. Adds Slow." Server: Forms/Bolt with Pull + the Epic option Reel
-- (Forms/Reel: the victim is reeled in steadily and stops StopAt studs IN FRONT of the caster, never on him; on
-- arrival its feet freeze to the ground: Root). Effects: Slow + Root.
--
-- Its own look (W-038), not Harpoon recoloured: Harpoon is a clean blue crystal spear on a cable of light; this is a
-- jagged icicle harpoon (Blender IceHarpoon) on a chain of frost that freezes as it flies.
-- Charge (Charge.luau OWN -> FrostHarpoon.charge; pose: the arm drawn back low and wide like a whaler, the left
--   hand pointing): cold mist sinks off the palm, glitter is drawn in, and the icicle harpoon grows on the palm
--   point-first, see-through first and solid ice by the throw, a white edge glowing round it; a pale floor light.
-- Throw (Fx/Bolt.luau Own): a white star, a burst of frost mist and lavender streaks, a thin ring off the palm,
--   ice chips; the harpoon flies spinning on its axis, a white trail and a pale-blue one, glitter and mist streaming
--   behind; behind it the line freezes: a white-hot core line in an ice-blue rim and a soft halo, crusted with
--   small ice crystals sprouting along it (they ride on the line), frost glints running down it.
-- Catch: a 3-frame star, a burst of ice shards and frost mist on the body, it flashes ice-blue; the line goes taut
--   and stays there while the server reels the victim in; frost creeps over the line, the crystals glint; frost
--   mist trails off the dragged body and its feet leave a frosted streak on the floor.
-- Arrival (SpellStep "reelEnd", arrived): ice bursts up round the feet (a frost sheet, a jagged ice cluster
--   locking them) under a star and a mist puff; then the line shatters link by link from the body back to the hand
--   into tumbling ice chunks. (The Root's grip and the Slow are the shared status looks.)
-- Miss: the harpoon bites into the surface: a crown of ice (FrostImpact) bursts out of it, frost spreads, then
--   the line snaps and shatters back toward the hand.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late, plus the
-- SpellStep step reelEnd.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)

local FrostHarpoon = {}

local WHITE = Color3.new(1, 1, 1)
local ICE = Frost.ICE
local EDGE = Frost.EDGE
-- Playtest review 2026-12-10: too small to read from the showcase camera (~25 studs). Bigger, brighter head (a
-- stronger white edge and a cold light), a thicker line (white core, ice-blue rim, wider halo), bigger crystals,
-- heavier frost mist on the dragged body and a much bigger ice burst when the feet lock.
local HEAD_LEN = 5.2 -- studs: the harpoon head's length (was 3.4)
local CRYSTAL_GAP = 3.2 -- studs between the ice crystals crusted along the line

-- ===== the head =====

-- solid ice (SmoothPlastic, cyan), a white Neon edge copy round it, a glassy shell over both
local function head(el, scale: number)
	local body = Mesh.clone("IceHarpoon", { Material = Enum.Material.SmoothPlastic, Color = ICE })
		or Mesh.clone("IceLance", { Material = Enum.Material.SmoothPlastic, Color = ICE })
	if not body then
		return nil
	end
	local tpl = body.Size
	local k = HEAD_LEN / math.max(tpl.Z, tpl.Y)
	local isLance = body.Name ~= "IceHarpoon"
	local edge = body:Clone()
	edge.Material = Enum.Material.Neon
	edge.Color = WHITE
	edge.Transparency = 0.45
	edge.Parent = body.Parent
	local glass = body:Clone()
	glass.Material = Enum.Material.Glass
	glass.Color = EDGE:Lerp(el.Primary, 0.4)
	glass.Transparency = 0.45
	glass.Reflectance = 0.3
	glass.Parent = body.Parent
	local h = { body = body, edge = edge, glass = glass, tpl = tpl, k = k, scale = scale, lance = isLance }
	function h.place(cf: CFrame, s: number?)
		h.scale = s or h.scale
		local size = tpl * k * h.scale
		local turn = if isLance then CFrame.Angles(-math.pi / 2, 0, 0) else CFrame.identity -- (IceLance points -Y)
		body.Size = size
		body.CFrame = cf * turn
		edge.Size = size * 1.08
		edge.CFrame = body.CFrame
		glass.Size = size * 1.12
		glass.CFrame = body.CFrame
	end
	function h.destroy()
		body:Destroy()
		edge:Destroy()
		glass:Destroy()
	end
	return h
end

-- ===== charge =====

function FrostHarpoon.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local p0 = Frost.palm(char, data.spell)
	if not p0 then
		return nil
	end
	local lod = Kit.budget.lod(p0, Kit.isMine(char, nil))
	local holder, att = Common.anchor(CFrame.new(p0), windUp + 3)
	local motes = Common.emitter(
		att,
		Frost.glitterProps({
			Rate = 40 * lod + 8,
			Speed = NumberRange.new(-8, -5),
			Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Lifetime = NumberRange.new(0.25, 0.3),
			LockedToPart = true,
			Acceleration = Vector3.zero,
		})
	)
	motes.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	local breath = Common.emitter(
		att,
		Frost.mist({ -- cold mist sinking off the palm
			Rate = 10,
			Speed = NumberRange.new(0.5, 1.5),
			Acceleration = Vector3.new(0, -3, 0),
			Size = Common.nseq({ { 0, 0.6 }, { 1, 2 } }),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local h = head(el, 0.2)
	if h then
		h.body.Transparency = 0.8
		h.glass.Transparency = 0.85
	end
	local light = Kit.floorLight(p0, el.Light, 10, 1.6, 0.4, { grow = windUp })
	Common.sound("CastCharge", p0)
	local done = false
	local glinted = false
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local p = Frost.palm(char, data.spell)
		if not root or not p then
			return true
		end
		holder.CFrame = CFrame.new(p)
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local e = 1 - (1 - k) ^ 2
		if h then
			local s = 0.2 + 0.45 * e -- (the head grew bigger: keep the one in the palm about as big as before)
			local fwd = root.CFrame.LookVector
			h.place(CFrame.lookAt(p, p + fwd) * CFrame.new(0, 0, -HEAD_LEN * s * 0.35) * CFrame.Angles(0, 0, t * 2), s)
			h.body.Transparency = math.max(0, 0.8 - k)
			h.glass.Transparency = math.max(0.45, 0.85 - k * 0.5)
			h.edge.Transparency = 0.8 - 0.25 * k
		end
		if not glinted and k >= 0.8 then
			glinted = true
			Kit.starFlash(p, EDGE, 2.6, 3, { pop = false, core = WHITE })
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			motes.Enabled = false
			breath.Enabled = false
			Common.cleanup(holder, 1.2)
			local at = if h then h.body.Position else holder.Position
			if h then
				h.destroy()
			end
			if cancelled then
				Kit.popLight(light, true)
				Frost.shatter(at, Vector3.yAxis, 4, 0.35, 10)
				Frost.puff(at, 2, 1.2, nil)
				Common.sound("CastFizzle", at)
			else
				Kit.popLight(light)
			end
		end,
		position = function(): Vector3
			return holder.Position
		end,
	}
end

-- ===== throw =====

function FrostHarpoon.muzzle(origin: Vector3, dir: Vector3, _el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, EDGE, 7, 3, { core = WHITE })
	Frost.puff(origin + dir, if lod >= 0.5 then 3 else 1, 1.6, nil, {
		Speed = NumberRange.new(6, 12),
		EmissionDirection = Enum.NormalId.Front,
		SpreadAngle = Vector2.new(30, 30),
	})
	Mesh.play("ThinRing", {
		cf = Mesh.up(origin + dir * 0.4, dir),
		scale = Vector3.new(0.3, 1.5, 0.3),
		grow = Vector3.new(4, 0.4, 4),
		time = 0.18,
		hold = 0,
		color = EDGE,
		alpha = { 0.1, 1 },
	})
	Frost.streaks(origin, 14, { dir = dir, spread = 20, speed = { 45, 85 }, life = { 0.08, 0.2 }, lod = lod })
	local _, att = Common.anchor(CFrame.lookAt(origin, origin + dir), 1.2)
	Frost.chips(att, 6, { Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(25, 25) })
	Common.sound("HookCast", origin)
	Common.sound("ShardCast", origin)
end

type Rig = {
	head: any,
	a0: Attachment,
	a1: Attachment,
	holder: BasePart,
	beams: { Beam },
	crystals: { { part: MeshPart, k: number, roll: number, size: number } },
	el: any,
	spin: number,
	t: number,
	lod: number,
}
local rigs: { [Instance]: Rig } = setmetatable({}, { __mode = "k" }) :: any

-- the line from the palm to the head's socket, and the crystals crusted along it
local function placeRig(rig: Rig, tip: Vector3, headPos: Vector3, facing: Vector3, dt: number)
	rig.t += dt
	if rig.head then
		rig.head.place(CFrame.lookAt(headPos, headPos + facing) * CFrame.Angles(0, 0, rig.spin))
	end
	rig.holder.CFrame = CFrame.new(tip)
	local socket = headPos - facing * (HEAD_LEN * 0.5)
	rig.a1.WorldPosition = socket
	local d = socket - tip
	local len = d.Magnitude
	-- a crystal appears once the line is long enough to reach its spot (the frost creeps after the head)
	local want = if rig.lod >= 1 then 14 elseif rig.lod >= 0.5 then 8 else 4
	local need = math.min(math.floor(len / CRYSTAL_GAP), want)
	while #rig.crystals < need do
		local p = Mesh.clone("IceShard", { Material = Enum.Material.SmoothPlastic, Color = ICE:Lerp(EDGE, 0.3) })
		if not p then
			break
		end
		p.Parent = rig.holder
		local s = 0.8 + math.random() * 0.5
		table.insert(rig.crystals, { part = p, k = 0, roll = math.random() * math.pi * 2, size = s })
		Kit.starFlash(socket, EDGE, 1.2, 2, { pop = false, streak = false })
	end
	for i, c in ipairs(rig.crystals) do
		c.k = i / (#rig.crystals + 1)
		local at = tip:Lerp(socket, c.k)
		if len > 0.5 then
			-- tilted off the line like frost needles, pointing back toward the hand
			c.part.CFrame = Mesh.along(at, -d.Unit, c.roll) * CFrame.Angles(0.5, 0, 0)
			c.part.Size = Vector3.new(0.45, 1.5, 0.45) * c.size
		end
	end
end

function FrostHarpoon.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local h = head(el, 1)
	if h then
		h.body.Parent = core
		h.edge.Parent = core
		h.glass.Parent = core
		local glow = Instance.new("PointLight") -- a cold light so the head reads on the dark floor
		glow.Color = EDGE
		glow.Range = 9
		glow.Brightness = 2
		glow.Shadows = false
		glow.Parent = core
	else -- no kit: a small white-hot ball
		core.Transparency = 0
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.one * 0.8
		core.Color = EDGE
	end
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin), Parent = core })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = core
	-- the frozen line: a white core, an ice-blue rim, a soft halo (visible on the dark floor)
	local beams = Kit.beam(a0, a1, {
		el = el,
		core = WHITE,
		color = EDGE:Lerp(el.Primary, 0.45),
		width = 0.34, -- was 0.16
		halo = 5,
		alpha = 0,
		parent = core,
	})
	local att = Instance.new("Attachment")
	att.Parent = core
	local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
		local t0 = Instance.new("Attachment")
		t0.Position = Vector3.new(0, width / 2, 0)
		t0.Parent = core
		local t1 = Instance.new("Attachment")
		t1.Position = Vector3.new(0, -width / 2, 0)
		t1.Parent = core
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = t0, t1
		tr.Lifetime = life
		tr.FaceCamera = true
		tr.LightEmission = 1
		tr.Color = color
		tr.Transparency = alpha
		tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
		tr.Parent = core
	end
	trail(0.5, 0.14, Common.seq(WHITE, EDGE), Common.nseq({ { 0, 0 }, { 1, 1 } }))
	trail(2, 0.22, Common.seq(EDGE, el.Primary), Common.nseq({ { 0, 0.45 }, { 1, 1 } }))
	Common.emitter(att, Frost.glitterProps({ Rate = 30 * lod + 6, Speed = NumberRange.new(0.5, 2) }))
	if lod > 0.3 then
		Common.emitter(
			att,
			Frost.mist({
				Rate = 16,
				Speed = NumberRange.new(0.2, 1),
				Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
				Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
			})
		)
	end
	rigs[core] = {
		head = h,
		a0 = a0,
		a1 = a1,
		holder = holder,
		beams = beams,
		crystals = {},
		el = el,
		spin = 0,
		t = 0,
		lod = lod,
	}
	return core
end

function FrostHarpoon.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local rig = rigs[entry.core]
	entry.origin = entry.origin or pos
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
	if not rig then
		return
	end
	rig.spin += dt * 5
	placeRig(rig, HookRig.tip(entry), pos, dir, dt)
end

-- the line shatters, from the head back to the hand, into tumbling ice chunks
local function shatterLine(rig: Rig, tip: Vector3, headPos: Vector3)
	local list = rig.crystals
	for i = #list, 1, -1 do
		local c = list[i]
		task.delay((#list - i) * 0.025, function()
			if c.part.Parent then
				local at = c.part.Position
				c.part:Destroy()
				Kit.starFlash(at, EDGE, 1.4, 2, { pop = false, streak = false })
				Frost.shatter(at, Vector3.yAxis, 1, 0.3, 10)
			end
		end)
	end
	local d = headPos - tip
	if d.Magnitude > 1 and rig.lod >= 0.5 then
		local n = math.clamp(math.floor(d.Magnitude / 6), 1, 6)
		for i = 1, n do
			Frost.puff(tip:Lerp(headPos, i / (n + 1)), 1, 1, nil, { Speed = NumberRange.new(0.5, 2) })
		end
	end
	Kit.fade(rig.beams, 0.15)
end

-- server word that the reel ended, per caster
local reelDone: { [Instance]: { at: number, victim: Instance?, arrived: boolean } } = setmetatable({}, { __mode = "k" }) :: any

function FrostHarpoon.stop(entry, data)
	local core = entry.core
	local rig = rigs[core]
	if not rig then
		core:Destroy()
		return
	end
	local spell = Common.Config.Spells.List[data.spell]
	local maxHold = (spell.Reel and spell.Reel.Time or 1) + 0.3
	entry.victim = entry.victim or data.victim
	local caster = entry.caster
	local start = os.clock()
	local pos: Vector3 = data.point
	local last = start
	local back = 0
	local frosted = 0
	local finished = false
	local function finish(headAt: Vector3)
		if finished then
			return
		end
		finished = true
		shatterLine(rig, HookRig.tip(entry), headAt)
		if rig.head then
			local at = rig.head.body.Position
			rig.head.destroy()
			Kit.starFlash(at, EDGE, 3, 2, { core = WHITE })
			Frost.shatter(at, Vector3.yAxis, if rig.lod >= 0.5 then 4 else 2, 0.45, 14)
			Common.sound("ShardImpact", at)
		end
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("ParticleEmitter") or c:IsA("Trail") then
				c.Enabled = false
			end
		end
		Common.cleanup(core, 0.8)
	end
	Kit.every(function(_dt, _t)
		if finished then
			return false
		end
		local now = os.clock()
		local dt = now - last
		last = now
		local t = now - start
		local tip = HookRig.tip(entry)
		local victim = entry.victim
		local vRoot = victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		local ended = caster and reelDone[caster]
		local holding = vRoot ~= nil and t < maxHold and not (ended and ended.at >= start)
		if holding and vRoot then
			pos = vRoot.Position + (tip - vRoot.Position).Unit * 0.9
			-- frost mist off the dragged body, a frosted streak under its feet
			frosted -= dt
			if frosted <= 0 and rig.lod >= 0.5 then
				frosted = 0.1
				local g = Kit.findGround(vRoot.Position, Vector3.yAxis, 5)
				if g then
					Frost.frostSheet(g.position, g.normal, 3.4, 1.6, rig.el)
				end
				-- thick frost mist streaming off the whole body (legs and chest), glitter in it
				Frost.puff(vRoot.Position - Vector3.new(0, 1.5, 0), 2, 2, nil, { Speed = NumberRange.new(0.5, 2) })
				Frost.puff(vRoot.Position + Vector3.new(0, 0.5, 0), 1, 1.8, nil, { Speed = NumberRange.new(0.5, 2) })
				Frost.streaks(vRoot.Position, 3, { dir = Vector3.yAxis, spread = 80, speed = { 6, 14 }, lod = rig.lod })
			end
		else
			if not vRoot then
				-- a miss: the head stays bitten in for a beat, then the line snaps
				if t > 0.35 then
					finish(pos)
					return false
				end
			else
				back += dt
				if back > 0.05 then
					finish(pos)
					return false
				end
			end
		end
		local facing = pos - tip
		placeRig(rig, tip, pos, if facing.Magnitude > 0.1 then facing.Unit else (entry.dir or Vector3.zAxis), dt)
		if t > maxHold + 1 then
			finish(pos)
			return false
		end
		return true
	end)
end

-- ===== the bite =====

-- the harpoon bites a body: ice shards and frost mist burst off it, it flashes ice-blue (once per throw)
local function bodyBite(entry, victim: Model, point: Vector3, normal: Vector3, el, budget)
	if entry then
		if entry.bitten then
			return
		end
		entry.bitten = true
	end
	Kit.hitOverlay(victim, el.Primary)
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	Kit.starFlash(point, EDGE, 9, 3, { core = WHITE })
	Frost.shatter(point, normal, if budget.lod >= 0.5 then 5 else 2, 0.4, 20)
	Frost.puff(att, if budget.lod >= 0.5 then 3 else 1, 1.8, budget)
	Frost.streaks(att, 16, { dir = normal, spread = 70, speed = { 25, 55 }, budget = budget })
	Kit.floorLight(point, el.Light, 10, 1.6, 0.35, { budget = budget })
	Common.sound("HookGrab", point)
	Common.sound("ShardImpact", point)
end

function FrostHarpoon.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local victim = data.victim
	if not victim then -- this screen's own hit test came first: is there a body right there?
		local near = Shock.near(point, 2.5, data.caster)
		victim = near[1] and near[1].model
	end
	if victim then
		bodyBite(entry, victim, point, normal, el, budget)
		return
	end
	-- it bites in: a crown of ice bursts out of the surface, frost spreads round it
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	Kit.starFlash(point, EDGE, 6, 2, { core = WHITE })
	if Mesh.has("FrostImpact") then
		Mesh.ice("FrostImpact", {
			cf = Mesh.up(point + normal * 0.6, normal),
			scale = 1.1,
			time = 1.4,
			hold = 0.8,
			alpha = { 0, 1 },
		}, el)
	end
	Frost.frostSheet(point, normal, 6, 2.2, el)
	Kit.groundMark("frost", point, normal, 5, { el = el, budget = budget })
	Frost.puff(att, 2, 1.5, budget)
	Frost.streaks(att, 10, { dir = normal, spread = 60, speed = { 20, 45 }, budget = budget })
	Common.sound("ShardImpact", point)
end

function FrostHarpoon.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and typeof(data.point) == "Vector3" then
		local el = Common.element(data.spell)
		bodyBite(entry, data.victim, data.point, data.normal or Vector3.yAxis, el, Kit.budget.new(data.point))
	end
end

-- ===== the reel ends (server Forms/Reel) =====

function FrostHarpoon.reelEnd(data)
	local caster = data.caster
	if typeof(caster) == "Instance" then
		reelDone[caster] = { at = os.clock(), victim = data.victim, arrived = data.arrived == true }
	end
	local victim = data.victim
	if not data.arrived or typeof(victim) ~= "Instance" or not victim:IsA("Model") then
		return
	end
	local el = Common.element(data.spell)
	local vRoot = victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not vRoot then
		return
	end
	local g = Kit.findGround(vRoot.Position, Vector3.yAxis, 6)
	if not g then
		return
	end
	local budget = Kit.budget.new(g.position, Kit.isMine(caster, victim))
	-- the feet freeze to the ground: a star, a burst of ice round them, frost spreading, a mist puff
	Kit.starFlash(g.position + g.normal, EDGE, 9, 3, { core = WHITE })
	Frost.groundFlash(g.position, g.normal, 7)
	-- ice shards and frost streaks thrown up and out round the feet as they lock
	Frost.shatter(g.position + g.normal * 0.5, g.normal, if budget.lod >= 0.5 then 7 else 3, 0.5, 18)
	Frost.streaks(
		g.position + g.normal,
		if budget.lod >= 0.5 then 18 else 8,
		{ dir = g.normal, spread = 65, speed = { 20, 45 }, budget = budget }
	)
	Kit.floorLight(g.position, el.Light, 12, 2, 0.4, { budget = budget })
	local root = Common.Config.Spells.Effects.Root
	local hold = (root and root.Time) or 1.5
	local name = if Mesh.has("IceSpikeCluster") then "IceSpikeCluster" else "IceCluster"
	local cf = Mesh.up(g.position + g.normal * 0.5, g.normal) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	Mesh.ice(name, { cf = cf, scale = Vector3.new(2, 1.1, 2), time = hold + 0.2, hold = 0.85, alpha = { 0, 1 } }, el)
	if Mesh.has("IceFeetPatch") then
		Mesh.ice("IceFeetPatch", { cf = cf, scale = 1.8, time = hold + 0.3, hold = 0.85, alpha = { 0, 1 } }, el)
	end
	Frost.frostSheet(g.position, g.normal, 7.5, hold + 0.8, el)
	Frost.puff(g.position + g.normal, if budget.lod >= 0.5 then 5 else 2, 2.4, budget)
	Kit.hitOverlay(victim, el.Primary, 0.3)
	Common.sound("ShardImpact", g.position)
	-- the ice breaks off when the root ends
	task.delay(hold, function()
		Frost.shatter(g.position + g.normal, g.normal, if budget.lod >= 0.5 then 4 else 2, 0.4, 12)
		Frost.puff(g.position + g.normal, 1, 1.2, nil)
	end)
end

return FrostHarpoon
