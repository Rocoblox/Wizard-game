-- Sky Lift look (Rare Technique, Rain + Hook, cast in Arcane, Source "RightHand", pose "SkyLift"; Phase E wave 2).
-- "Pull the target up into the air" (Wizard Combo Spells §5 row 26). Server: Forms/SkyLift (a rune marks the spot
-- for Warning seconds, then a claw drops out of the sky and hauls everyone within Radius straight up, holds them,
-- and lets them fall).
--
-- Charge (Charge.luau OWN -> SkyLift.charge): the right arm reaches forward and up, fingers hooked; a white-hot knot
--   on the palm (Arcane charge) with a thin gold ring.
-- Warning (SpellStep "cast"): the right hand closes and starts to lift; a rune circle draws itself on the ground at
--   the spot, a second rune opens high in the sky over it, and the crane claw (Blender "LiftTalon": three talons
--   hanging from a knuckle ring, white core in a see-through cyan rim) hangs open under it on a thin tether of
--   light; faint motes stream up out of the ground rune.
-- Grab (SpellStep "grab"): the claw plunges in two frames, a star and a short world dim, the talons snap shut,
--   thin shock rings and dust; the bodies caught flash blue. The claw hauls them straight up (thin rings racing up
--   the column, sparks and grit falling off), hangs there turning, then opens under a star and lets go; the claw
--   and the sky rune thin away.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Targets = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Modules.Targets)

local SkyLift = {}

local WHITE = Arcane.WHITE
local CLAW = 2.2 -- the claw's scale (LiftTalon is ~2.1 studs tall)
local ABOVE = 7 -- studs the sky rune sits over the top of the lift

type Lift = {
	claw: MeshPart?,
	rim: MeshPart?,
	tpl: Vector3?,
	pos: Vector3,
	open: number, -- 1 = open (talons spread), 0 = shut
	spin: number,
	rune: any,
	runeAt: Vector3,
	ground: any,
	holder: BasePart,
	topAtt: Attachment,
	clawAtt: Attachment,
	beams: { Beam },
	motes: ParticleEmitter?,
	done: boolean,
}
local lifts: { [Instance]: { [number]: Lift } } = setmetatable({}, { __mode = "k" }) :: any

function SkyLift.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, { size = 0.32, rings = 2, cage = 1.3 })
end

local function place(l: Lift)
	local s = 1 + 0.18 * l.open
	if l.claw and l.tpl then
		l.claw.Size = Vector3.new(l.tpl.X * s, l.tpl.Y, l.tpl.Z * s)
		l.claw.CFrame = CFrame.new(l.pos) * CFrame.Angles(0, l.spin, 0)
	end
	if l.rim and l.claw then
		l.rim.Size = l.claw.Size * 1.12
		l.rim.CFrame = l.claw.CFrame
	end
	l.clawAtt.WorldPosition = l.pos + Vector3.new(0, (l.tpl and l.tpl.Y or 2) * 0.5, 0)
end

local function finish(l: Lift)
	if l.done then
		return
	end
	l.done = true
	l.rune.stop()
	if l.ground then
		l.ground:stop()
	end
	if l.motes then
		l.motes.Enabled = false
	end
	Kit.fade(l.beams, 0.2)
	for _, p in ipairs({ l.claw, l.rim }) do
		if p then
			Kit.fade(p, 0.25, { thin = "XZ" })
		end
	end
	Common.cleanup(l.holder, 1)
end

function SkyLift.cast(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local point: Vector3 = data.point
	local warning: number = data.warning or 0.7
	local radius: number = data.radius or 5
	local height: number = data.height or 14
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local lod = budget.lod
	local runeAt = point + Vector3.new(0, height + ABOVE, 0)

	local ground = Arcane.sigil(point, Vector3.yAxis, radius * 2.2, { el = el, life = warning + 0.3, spin = 1.2 })
	local rune = TechniqueFx.skyRune(el, radius * 1.6, function()
		return runeAt
	end)
	local holder, topAtt = Common.anchor(CFrame.new(runeAt), warning + 6)
	local clawAtt = Instance.new("Attachment")
	clawAtt.Parent = holder
	local beams = Kit.beam(topAtt, clawAtt, { el = el, width = 0.12, halo = 4, parent = holder })
	local claw = Arcane.neon("LiftTalon", WHITE, 0.15)
	local rim = Arcane.neon("LiftTalon", el.Secondary, 0.6)
	local tpl = nil
	if claw then
		claw.Size *= CLAW
		tpl = claw.Size
	end
	-- faint motes streaming up out of the ground rune (the pull upward, before it comes)
	local motes = nil
	if lod >= 0.5 then
		local column = Common.anchor(CFrame.new(point + Vector3.new(0, 0.3, 0)), warning + 6)
		column.Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6)
		motes = Common.emitter(column, {
			Texture = Common.Tex.Square,
			Orientation = Enum.ParticleOrientation.VelocityParallel,
			Squash = Common.nseq({ { 0, 3 }, { 1, 2 } }),
			Color = Common.seq(WHITE, el.Secondary),
			LightEmission = 1,
			Size = Common.nseq({ { 0, 0.1 }, { 1, 0.03 } }),
			Shape = Enum.ParticleEmitterShape.Disc,
			EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(10, 18),
			Lifetime = NumberRange.new(0.4, 0.7),
			Rate = 40 * lod,
		})
	end
	local l: Lift = {
		claw = claw,
		rim = rim,
		tpl = tpl,
		pos = runeAt - Vector3.new(0, 4, 0),
		open = 1,
		spin = 0,
		rune = rune,
		runeAt = runeAt,
		ground = ground,
		holder = holder,
		topAtt = topAtt,
		clawAtt = clawAtt,
		beams = beams,
		motes = motes,
		done = false,
	}
	if char and data.seq then
		local list = lifts[char] or {}
		lifts[char] = list
		list[data.seq] = l
	end
	Kit.starFlash(runeAt - Vector3.new(0, 2, 0), el.Secondary, 6, 2, { pop = false })
	Common.sound("RainWarn", point)
	-- the claw lowers a little while it waits, swaying
	Kit.every(function(_dt, t)
		if l.done or l.open < 1 then
			return false
		end
		if t > warning + 1.5 then
			finish(l) -- the grab never came
			return false
		end
		local k = math.clamp(t / math.max(warning, 0.1), 0, 1)
		l.spin = t * 0.8
		l.pos = runeAt - Vector3.new(math.sin(t * 3) * 0.2, 4 + 3 * k, 0)
		place(l)
		return true
	end)
	place(l)
end

function SkyLift.grab(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local point: Vector3 = data.point
	local top: Vector3 = data.top
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local victims = data.victims or {}
	local function take(): Lift?
		local list = char and lifts[char]
		local found = list and data.seq and list[data.seq]
		if found then
			list[data.seq] = nil
		end
		return found
	end
	local l = take()
	if not l and char and data.seq then -- missed the warning message: make the claw now
		SkyLift.cast({
			caster = char,
			spell = data.spell,
			seq = data.seq,
			point = point,
			warning = 0.05,
			radius = 5,
			height = top.Y - point.Y,
		})
		l = take()
	end
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local lod = budget.lod
	local g = Ground.find(point + Vector3.yAxis, Vector3.yAxis, 5)
	local up = if g then g.normal else Vector3.yAxis
	if l and l.ground then
		l.ground:stop()
		l.ground = nil
	end
	if l and l.motes then
		l.motes.Enabled = false
	end

	-- the plunge: two frames down, then the talons snap shut
	local low = point + Vector3.new(0, 2.6, 0)
	local first: BasePart? = nil
	for _, v in ipairs(victims) do
		local vr = typeof(v) == "Instance" and Targets.root(v)
		if vr then
			first = vr
			break
		end
	end
	Kit.starFlash(point + up * 1.5, el.Secondary, 10, 3)
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light })
	Arcane.shockRings(point, up, data.radius or 6, el, 0.3)
	Kit.floorLight(point, el.Light, 12, 2, 0.6, { budget = budget })
	TechniqueFx.flashVictims(victims, el, { budget = budget, dir = Vector3.yAxis, size = 6 })
	if g then
		local dust = g.color:Lerp(Arcane.DUST, 0.6)
		Kit.flipBurst(point + up * 0.5, "DustBurst", 8, {
			Color = ColorSequence.new(dust),
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(60, 60),
			Speed = NumberRange.new(8, 16),
			Drag = 3,
			Acceleration = Vector3.new(0, 6, 0),
			Size = Common.nseq({ { 0, 2 }, { 1, 5 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.2),
		}, { budget = budget })
	end
	Common.sound("HookGrab", point)
	if not l then
		return
	end
	l.open = 0.99 -- (stops the waiting sway)
	local from = l.pos
	local nextRing, nextSpark = 0, 0
	local opened = false
	Kit.every(function(dt, t)
		if l.done then
			return false
		end
		if t < 0.035 then -- the plunge
			l.pos = from:Lerp(low, t / 0.035)
			place(l)
			return true
		end
		local tt = t - 0.035
		l.open = math.max(1 - tt / 0.06, 0)
		if tt < liftT + hold then
			-- hauled up: on whoever it caught (the server moves them), or up the column
			local k = math.clamp(tt / liftT, 0, 1)
			local want = low:Lerp(top + Vector3.new(0, 2.6, 0), 1 - (1 - k) ^ 2)
			if first and first.Parent then
				want = first.Position + Vector3.new(0, 2.4, 0)
			end
			l.pos = want
			l.spin += dt * (if tt < liftT then 2 else 4)
			place(l)
			nextRing -= dt
			if tt < liftT and nextRing <= 0 and lod >= 0.5 then
				nextRing = 0.08
				Arcane.ring(Mesh.up(l.pos - Vector3.new(0, 1.5, 0), Vector3.yAxis), 1.5, 3.2, 0.22, el.Secondary, {
					thick = 1.5,
					alpha = 0.3,
				})
			end
			nextSpark -= dt
			if nextSpark <= 0 then
				nextSpark = 0.1
				Kit.sparks(l.pos - Vector3.new(0, 1.2, 0), 4, {
					el = el,
					color = el.Secondary,
					dir = -Vector3.yAxis,
					spread = 30,
					speed = { 6, 14 },
					gravity = 50,
					lod = lod,
				})
			end
			return true
		end
		-- let go: the talons open under a star, the claw rises back into the rune and thins away
		if not opened then
			opened = true
			Kit.starFlash(l.pos, el.Secondary, 7, 3)
			Arcane.ring(Mesh.up(l.pos, Vector3.yAxis), 1, 5, 0.25, WHITE, { thick = 2 })
			Common.sound("WallBreak", l.pos)
		end
		local k = math.clamp((tt - liftT - hold) / 0.3, 0, 1)
		l.open = k
		l.pos = l.pos:Lerp(l.runeAt - Vector3.new(0, 3, 0), 0.08)
		place(l)
		if k >= 1 then
			finish(l)
			return false
		end
		return true
	end)
end

return SkyLift
