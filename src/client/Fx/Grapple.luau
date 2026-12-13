-- Grapple look (Rare Technique, Hook + Dash, cast in Arcane, Source "RightHand", pose "Grapple"; Phase E wave 2).
-- "Pull yourself to the spot you aim at" (Wizard Combo Spells §5 row 28). Server: Forms/Grapple (the claw flies to
-- the first solid thing on the aim line, bites in, and the caster is pulled along the line to it; anyone the body
-- rushes past is hit once and shoved aside).
--
-- Charge (Charge.luau OWN -> Grapple.charge): the right arm draws back, palm open; a small white-hot knot on the
--   palm (Arcane charge) and the grappling claw (Blender "GrappleClaw": ring eye, four barbed prongs) forms on it,
--   growing and turning.
-- Throw (SpellStep "cast"): a star and a thin ring at the palm, sparks; the claw (white core in a cyan rim copy)
--   flies out spinning, trailing a tether of light from the palm (white core, cyan rim, soft halo, sagging a
--   little while it flies).
-- Bite: a star, the claw buried prongs-first in the surface, thin glowing cracks spidering out from it, a thin
--   ring, sparks and a puff of dust. Pull: the tether snaps taut and hums (small arcs running along it), the body
--   is reeled in: pale after-images, speed lines, anyone rushed past flashes blue (look only; the server decides).
-- Arrive (SpellStep "arrive"): the claw breaks loose into splinters under a small star, the tether thins away, a
--   ring and dust kick out under the feet. Release (SpellStep "release", knocked down mid-throw): the tether snaps
--   and fades, the claw drops.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Grapple = {}

local WHITE = Arcane.WHITE
local CLAW = 1.4 -- the claw's scale (GrappleClaw is ~1.8 studs long)

type Rig = {
	claw: MeshPart?,
	rim: MeshPart?,
	holder: BasePart,
	handAtt: Attachment,
	clawAtt: Attachment,
	beams: { Beam },
	el: any,
	done: boolean,
	pulling: boolean,
}
local rigs: { [Instance]: Rig } = setmetatable({}, { __mode = "k" }) :: any

local function hand(char: Model): BasePart?
	local h = char:FindFirstChild("RightHand") :: BasePart?
	if h and h:IsA("BasePart") then
		return h
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function makeClaw(el, scale: number): (MeshPart?, MeshPart?)
	local claw = Arcane.neon("GrappleClaw", WHITE, 0.05)
	local rim = Arcane.neon("GrappleClaw", el.Secondary, 0.45)
	if claw then
		claw.Size *= scale
	end
	if rim and claw then
		rim.Size = claw.Size * 1.18
	end
	return claw, rim
end

-- the claw's frame: prongs (its -Y end) pointing along `facing`, turned by `spin`
local function clawCf(pos: Vector3, facing: Vector3, spin: number): CFrame
	return Mesh.along(pos, -facing, spin)
end

function Grapple.charge(data, windUp: number)
	local char: Model = data.caster
	local base = Arcane.palmCharge(data, windUp, { size = 0.26, rings = 2, cage = 1.1, gold = false })
	if not base then
		return nil
	end
	local el = Common.element(data.spell)
	local claw, rim = makeClaw(el, 0.3)
	local tpl = claw and claw.Size
	local done = false
	Kit.every(function(_dt, t)
		if done or not claw or not rim or not tpl then
			if claw then
				claw:Destroy()
			end
			if rim then
				rim:Destroy()
			end
			return false
		end
		local p = Arcane.palm(char, data.spell, 0.7)
		if not p or t > windUp + 1.5 then
			done = true
			return true
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local s = 1 + 2.4 * (1 - (1 - k) ^ 2)
		claw.Size = tpl * s
		rim.Size = tpl * s * 1.18
		local cf = Mesh.along(p, Vector3.yAxis, t * 5)
		claw.CFrame = cf
		rim.CFrame = cf
		claw.Transparency = 0.6 - 0.5 * k
		rim.Transparency = 0.8 - 0.35 * k
		return true
	end)
	return {
		position = base.position,
		stop = function(cancelled: boolean)
			done = true
			base.stop(cancelled)
		end,
	}
end

local function endRig(rig: Rig, snap: boolean)
	if rig.done then
		return
	end
	rig.done = true
	local at = if rig.claw then rig.claw.Position else rig.holder.Position
	if snap then
		-- the tether snaps: it thins away fast, the claw drops and fades
		Kit.fade(rig.beams, 0.1)
		for _, p in ipairs({ rig.claw, rig.rim }) do
			if p then
				Mesh.play("GrappleClaw", {
					cf = p.CFrame,
					scale = p.Size.Y / 1.8033,
					vel = Vector3.new(0, -4, 0),
					gravity = 60,
					spin = Arcane.randomUnit() * 6,
					time = 0.5,
					hold = 0.2,
					color = p.Color,
					colorTo = rig.el.Primary,
					alpha = { p.Transparency, 1 },
				})
				p:Destroy()
			end
		end
	else
		Kit.starFlash(at, rig.el.Secondary, 5, 2)
		Arcane.shatter(at, 4, rig.el, { dir = Vector3.yAxis, spread = 1.2, speed = { 8, 18 }, scale = 0.6 })
		Kit.fade(rig.beams, 0.18)
		for _, p in ipairs({ rig.claw, rig.rim }) do
			if p then
				p:Destroy()
			end
		end
	end
	task.delay(0.3, function()
		rig.handAtt:Destroy()
		rig.holder:Destroy()
	end)
end

function Grapple.cast(data)
	local el, spell = Common.element(data.spell)
	local char: Model = data.caster
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = hand(char)
	if not root or not h then
		return
	end
	local old = rigs[char]
	if old then
		endRig(old, true)
	end
	local origin: Vector3 = data.origin
	local anchor: Vector3 = data.anchor
	local normal: Vector3 = data.normal or Vector3.yAxis
	local fly: number = math.max(data.fly or 0.2, 0.03)
	local pull: number = data.pull or 0.3
	local budget = Kit.budget.new(origin, Kit.isMine(char))
	local lod = budget.lod
	local toward = anchor - origin
	local dir = if toward.Magnitude > 1e-3 then toward.Unit else root.CFrame.LookVector

	-- the throw
	Kit.starFlash(origin, el.Secondary, 6, 2)
	Arcane.ring(Mesh.up(origin, dir), 0.3, 2, 0.15, WHITE, { thick = 2 })
	Kit.sparks(
		origin,
		12,
		{ el = el, color = el.Secondary, dir = dir, spread = 25, speed = { 30, 60 }, budget = budget }
	)
	Common.sound("HookCast", origin)

	local claw, rim = makeClaw(el, CLAW)
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin) })
	local clawAtt = Instance.new("Attachment")
	clawAtt.Parent = holder
	local handAtt = Instance.new("Attachment")
	handAtt.Name = "GrappleTether"
	handAtt.Parent = h
	local beams = Kit.beam(handAtt, clawAtt, {
		el = el,
		width = 0.13,
		halo = 4,
		segments = 12,
		parent = holder,
	})
	local rig: Rig = {
		claw = claw,
		rim = rim,
		holder = holder,
		handAtt = handAtt,
		clawAtt = clawAtt,
		beams = beams,
		el = el,
		done = false,
		pulling = false,
	}
	rigs[char] = rig
	local trailAtt0 = Instance.new("Attachment")
	trailAtt0.Position = Vector3.new(0.35, 0, 0)
	trailAtt0.Parent = holder
	local trailAtt1 = Instance.new("Attachment")
	trailAtt1.Position = Vector3.new(-0.35, 0, 0)
	trailAtt1.Parent = holder
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = trailAtt0, trailAtt1
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Lifetime = 0.12
	trail.Color = Common.seq(WHITE, el.Secondary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	trail.Parent = holder

	local bitten = false
	local passed: { [Instance]: boolean } = {}
	local prev = root.Position
	local nextGhost, nextArc = 0, 0
	Kit.every(function(dt, t)
		if rig.done then
			return false
		end
		if not root.Parent or t > fly + pull + 2 then
			endRig(rig, true)
			return false
		end
		if t < fly then
			-- flying: spinning, the tether sagging a little
			local k = t / fly
			local pos = origin:Lerp(anchor, k)
			holder.CFrame = CFrame.new(pos)
			local cf = clawCf(pos, dir, t * 16)
			if claw then
				claw.CFrame = cf
			end
			if rim then
				rim.CFrame = cf
			end
			local sag = math.min((pos - origin).Magnitude * 0.06, 1.5)
			for _, b in ipairs(beams) do
				b.CurveSize0 = -sag
				b.CurveSize1 = sag * 0.5
			end
			return true
		end
		if not bitten then
			bitten = true
			holder.CFrame = CFrame.new(anchor)
			trail.Enabled = false
			-- buried prongs-first
			local cf = clawCf(anchor + normal * 0.4, -normal, 0.3)
			if claw then
				claw.CFrame = cf
			end
			if rim then
				rim.CFrame = cf
			end
			for _, b in ipairs(beams) do
				b.CurveSize0 = 0
				b.CurveSize1 = 0
			end
			Kit.starFlash(anchor + normal * 0.6, el.Secondary, 7, 3)
			Arcane.ring(
				Mesh.up(anchor + normal * 0.08, normal),
				0.4,
				3.2,
				0.25,
				el.Secondary,
				{ thick = 2, alpha = 0.1 }
			)
			local a = math.random() * math.pi * 2
			local tangent = (if math.abs(normal.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis):Cross(normal).Unit
			local bit = normal:Cross(tangent).Unit
			for i = 1, (if lod >= 1 then 6 else 3) do
				local ang = a + i * (math.pi * 2 / 6) + (math.random() - 0.5) * 0.5
				local out = tangent * math.cos(ang) + bit * math.sin(ang)
				local len = 1.2 + math.random() * 1.6
				TechniqueFx.crackLine(anchor, anchor + out * len, normal, el, { width = 0.1, life = 1.2 })
			end
			Kit.sparks(anchor + normal * 0.3, 18, {
				el = el,
				color = el.Secondary,
				dir = normal,
				spread = 70,
				speed = { 20, 45 },
				gravity = 40,
				budget = budget,
			})
			if data.solid then
				local g = Ground.find(anchor + normal, -normal, 3)
				local dust = if g then g.color:Lerp(Arcane.DUST, 0.6) else Arcane.DUST
				Kit.flipBurst(anchor + normal * 0.6, "DustBurst", 4, {
					Color = ColorSequence.new(dust),
					Speed = NumberRange.new(3, 7),
					Drag = 3,
					Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.6, 0.9),
				}, { budget = budget })
			end
			Common.sound("HookGrab", anchor)
			rig.pulling = true
		end
		-- the pull: the tether taut and humming, the body reeled in
		local now = root.Position
		nextArc -= dt
		if nextArc <= 0 then
			nextArc = 0.05
			local p = h.Position:Lerp(anchor, math.random())
			Common.arc(p, p + Arcane.randomUnit() * 1.1, WHITE, 0.04, 0.05, nil, 3)
			for _, b in ipairs(beams) do -- a flicker running along it
				b.Brightness = 1 + math.random() * 0.6
			end
		end
		nextGhost -= dt
		if nextGhost <= 0 and lod >= 0.5 and t < fly + pull then
			nextGhost = if lod >= 1 then 0.06 else 0.1
			TechniqueFx.ghost(char, el, 0.2)
		end
		if t < fly + pull + 0.1 then
			TechniqueFx.pathFlash(char, prev, now, spell.HitRadius, passed, el, dir, budget)
		end
		prev = now
		return true
	end)
end

function Grapple.release(data)
	local rig = data.caster and rigs[data.caster]
	if rig then
		rigs[data.caster] = nil
		endRig(rig, true)
	end
end

function Grapple.arrive(data)
	local el = Common.element(data.spell)
	local char: Model? = data.caster
	local rig = char and rigs[char]
	if rig then
		rigs[char :: Model] = nil
		endRig(rig, false)
	end
	local point: Vector3 = data.point
	local budget = Kit.budget.new(point, Kit.isMine(char))
	local g = Ground.find(point, Vector3.yAxis, 6)
	if g then
		Arcane.ring(
			Mesh.up(g.position + g.normal * 0.08, g.normal),
			0.6,
			5,
			0.28,
			WHITE,
			{ name = "RingBand", thick = 0.4 }
		)
		Kit.flipBurst(g.position + g.normal * 0.5, "DustBurst", 6, {
			Color = ColorSequence.new(g.color:Lerp(Arcane.DUST, 0.6)),
			Speed = NumberRange.new(6, 12),
			Drag = 3,
			Size = Common.nseq({ { 0, 1.2 }, { 1, 4 } }),
			Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.6, 1),
		}, { budget = budget })
		Common.sound("BodyLand", g.position)
	end
	Kit.sparks(point, 10, { el = el, color = el.Secondary, speed = { 12, 26 }, gravity = 40, budget = budget })
end

return Grapple
