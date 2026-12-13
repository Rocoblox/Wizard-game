-- Arcane Hook look (Arcane + Hook, Source "RightHand", pose "Hook"; Phase C 2026-12-10). Fighter reel section 3
-- (the lightning tether between fist and enemy): a claw of white-hot arcane light thrown from the open palm on a
-- chain of thin glowing links, which bites into whoever it catches and drags them in.
--
-- Charge: a small white-hot spark on the palm with two thin rings tightening round it (Arcane.palmCharge).
-- Throw: a star flash at the palm, a thin ring snapping out, streak sparks; the claw (HookHead, white Neon inside a
--   cyan rim copy) flies out spinning, trailing a chain of thin Neon links (alternate white / cyan, every other
--   one turned 90 degrees) over a needle-thin white core line and a faint blue glow line; small arcs crackle
--   along the chain.
-- Catch: a 3-frame star on the body, a thin binding ring snapping tight round the victim's waist, the victim
--   flashing cyan, an electric splash, streak sparks; the chain goes taut and hums while they are dragged in,
--   then whips back into the palm, folding the links up, with a small star as it vanishes into the hand.
-- Miss: a small star and sparks where it hit, then the chain whips back.
-- Interface (Fx/Bolt.luau Own, Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local ArcaneHook = {}

local WHITE = Arcane.WHITE
local MAX_LINKS = 28

type Rig = {
	head: MeshPart?,
	headRim: MeshPart?,
	headSize: Vector3,
	links: { MeshPart },
	linkSize: Vector3,
	beams: { Beam },
	a0: Attachment,
	a1: Attachment,
	holder: BasePart,
	el: any,
	spin: number,
	taut: boolean,
}
local rigs: { [Instance]: Rig } = setmetatable({}, { __mode = "k" }) :: any

-- ===== charge / throw =====

function ArcaneHook.charge(data, windUp: number)
	return Arcane.palmCharge(data, windUp, { size = 0.26, rings = 2, cage = 1.1, gold = false })
end

function ArcaneHook.muzzle(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	Kit.starFlash(origin, el.Secondary, 6, 2)
	Arcane.ring(Mesh.up(origin, dir), 0.3, 1.8, 0.14, WHITE, { thick = 2 })
	Kit.sparks(
		origin,
		10,
		{ el = el, color = el.Secondary, dir = dir, spread = 25, speed = { 30, 55 }, life = { 0.08, 0.18 }, lod = lod }
	)
	Common.sound("HookCast", origin)
end

-- ===== the claw and its chain =====

local function placeRig(rig: Rig, tip: Vector3, headPos: Vector3, facing: Vector3)
	local cf = CFrame.lookAt(headPos, headPos + facing) * CFrame.Angles(0, 0, rig.spin)
	-- the claw: its prongs sit at the mesh's -Y end, turned to face the way it flies
	local hcf = cf * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, 0.5, 0)
	if rig.head then
		rig.head.CFrame = hcf
	end
	if rig.headRim then
		rig.headRim.CFrame = hcf
	end
	rig.holder.CFrame = CFrame.new(tip)
	-- the links from the palm to the back of the claw
	local back = headPos - facing * 1.3
	local len = (back - tip).Magnitude
	local count = math.clamp(math.floor(len / 0.75), 0, MAX_LINKS)
	local spacing = if count > 0 then len / count else 1
	local sag = if rig.taut then 0 else math.min(len * 0.04, 1.2)
	local frames = if count > 0 then HookRig.links(tip, back, spacing, sag) else {}
	for i, link in ipairs(rig.links) do
		local f = frames[i]
		if f then
			local stretch = math.clamp(spacing / 0.75, 1, 2.4)
			link.Size = Vector3.new(rig.linkSize.X, rig.linkSize.Y, rig.linkSize.Z * stretch)
			link.CFrame = f * CFrame.Angles(0, 0, if i % 2 == 0 then math.pi / 2 else 0)
			link.Transparency = link:GetAttribute("Alpha") or 0
		else
			link.Transparency = 1
		end
	end
end

function ArcaneHook.make(origin: Vector3, dir: Vector3, el, data)
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster, nil))
	-- an invisible carrier part (Bolt keeps it as entry.core); everything hangs off it
	local core =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	local head = Arcane.neon("HookHead", WHITE, 0)
	local headRim = Arcane.neon("HookHead", el.Secondary, 0.4)
	local headSize = Vector3.one
	if head then
		head.Size *= 1.8 -- big enough to read at ~25 studs (showcase camera)
		headSize = head.Size
		head.Parent = core
	end
	if headRim then
		headRim.Size = headSize * 1.22
		headRim.Parent = core
	end
	if not head then -- no kit: a small white-hot ball
		core.Transparency = 0
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.one * 0.8
		core.Color = el.Core
	end
	-- the chain links (white and cyan alternating)
	local links = {}
	local linkSize = Vector3.new(0.3, 0.06, 0.55)
	local nLinks = if lod >= 1 then MAX_LINKS elseif lod >= 0.5 then 18 else 10
	for i = 1, nLinks do
		local l = Arcane.neon("ChainLink", if i % 2 == 0 then el.Secondary else WHITE, 1)
		if not l then
			break
		end
		linkSize = Vector3.new(0.5, 0.12, 0.8)
		l.Size = linkSize
		l:SetAttribute("Alpha", if i % 2 == 0 then 0.15 else 0)
		l.Parent = core
		table.insert(links, l)
	end
	-- a needle-thin white core line and a faint blue glow line along the chain
	local holder =
		Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(origin), Parent = core })
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = core
	local beams = {}
	for _, spec in ipairs({ { 0.14, WHITE, 0 }, { 1.2, el.Primary, 0.55 } }) do
		local b = Instance.new("Beam")
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0, b.Width1 = spec[1], spec[1]
		b.FaceCamera = true
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Segments = 1
		b.Color = ColorSequence.new(spec[2])
		b.Transparency = NumberSequence.new(spec[3])
		b.Parent = core
		table.insert(beams, b)
	end
	-- glow and a few sparks round the claw
	local att = Instance.new("Attachment")
	att.Parent = core
	Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(5),
		Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	Common.emitter(att, {
		Texture = Common.Tex.Square,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = Common.nseq({ { 0, 2.6 }, { 1, 1.6 } }),
		Rate = 30 * lod,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		Size = Common.nseq({ { 0, 0.1 }, { 1, 0 } }),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 4,
		Lifetime = NumberRange.new(0.12, 0.25),
	})
	if lod > 0.3 then
		Common.light(core, el.Light, 10, 1.5)
	end
	-- a white-to-cyan trail behind the claw, so its path reads from afar
	local t0a = Instance.new("Attachment")
	t0a.Position = Vector3.new(0.6, 0, 0)
	t0a.Parent = core
	local t1a = Instance.new("Attachment")
	t1a.Position = Vector3.new(-0.6, 0, 0)
	t1a.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = t0a, t1a
	trail.FaceCamera = true
	trail.LightEmission = 1
	trail.Lifetime = 0.16
	trail.Color = Common.seq(WHITE, el.Secondary)
	trail.Transparency = Common.nseq({ { 0, 0.1 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
	trail.Parent = core
	rigs[core] = {
		head = head,
		headRim = headRim,
		headSize = headSize,
		links = links,
		linkSize = linkSize,
		beams = beams,
		a0 = a0,
		a1 = a1,
		holder = holder,
		el = el,
		spin = 0,
		taut = false,
	}
	return core
end

function ArcaneHook.step(entry, pos: Vector3, dir: Vector3, dt: number)
	local rig = rigs[entry.core]
	entry.origin = entry.origin or pos
	entry.core.CFrame = CFrame.lookAt(pos, pos + dir)
	if not rig then
		return
	end
	rig.spin += dt * 14
	placeRig(rig, HookRig.tip(entry), pos, dir)
	entry.nextArc = (entry.nextArc or 0) - dt
	if entry.nextArc <= 0 then -- small arcs crackling along the chain
		entry.nextArc = 0.07
		local tip = HookRig.tip(entry)
		local p = tip:Lerp(pos, 0.15 + math.random() * 0.7)
		Common.arc(p, p + Arcane.randomUnit() * 1.2, entry.el.Core, 0.04, 0.05, nil, 3)
	end
end

-- The claw stops: holds whoever it caught while they are dragged in (the chain taut and humming), then whips
-- back into the palm (the links fold up as the chain shortens) and vanishes under a small star.
function ArcaneHook.stop(entry, data)
	local core = entry.core
	local rig = rigs[core]
	if not rig then
		core:Destroy()
		return
	end
	rig.taut = data.victim ~= nil or entry.victim ~= nil
	local hum = 0
	HookRig.stop(entry, data, function(pos: Vector3, facing: Vector3)
		rig.spin += 0.02
		placeRig(rig, HookRig.tip(entry), pos, facing)
		hum += 1
		if rig.taut and hum % 4 == 0 then -- the taut chain hums: a flicker running along it
			for i, l in ipairs(rig.links) do
				if l.Transparency < 1 and (i + hum) % 5 == 0 then
					l.Transparency = 0
				end
			end
			local tip = HookRig.tip(entry)
			local p = tip:Lerp(pos, math.random())
			Common.arc(p, p + Arcane.randomUnit() * 0.9, WHITE, 0.035, 0.05, nil, 3)
		end
	end, function()
		local tip = HookRig.tip(entry)
		Kit.starFlash(tip, rig.el.Secondary, 3.5, 2, { pop = false, streak = false })
		for _, b in ipairs(rig.beams) do
			b.Enabled = false
		end
		if rig.head then
			rig.head.Transparency = 1
		end
		if rig.headRim then
			rig.headRim.Transparency = 1
		end
		for _, c in ipairs(core:GetDescendants()) do
			if c:IsA("ParticleEmitter") or c:IsA("PointLight") then
				c.Enabled = false
			end
		end
		core:Destroy()
	end)
end

function ArcaneHook.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, Common.element(data.spell).Secondary)
	end
end

-- ===== the bite =====

function ArcaneHook.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local _, att = Common.anchor(CFrame.lookAt(point, point + normal), 1.5)
	Kit.starFlash(point, el.Secondary, if data.victim then 9 else 5, if data.victim then 3 else 2)
	if data.victim then
		if entry and not entry.overlaid then
			entry.overlaid = true
			Kit.hitOverlay(data.victim, el.Secondary)
		elseif not entry then
			Kit.hitOverlay(data.victim, el.Secondary)
		end
		-- a thin binding ring snapping tight round the waist
		local root = data.victim:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local ring = Arcane.neon("RingThin", WHITE, 0)
			local rim = Arcane.neon("RingThin", el.Secondary, 0.3)
			if ring and rim then
				local tpl = ring.Size
				local hold = Common.Config.Spells.List[data.spell].Knockback.PushTime
				Kit.every(function(_dt, t)
					local life = hold + 0.15
					if t >= life or not root.Parent then
						ring:Destroy()
						rim:Destroy()
						return false
					end
					local k = math.clamp(t / 0.08, 0, 1)
					local rad = 2.6 - 1.4 * (1 - (1 - k) ^ 3)
					local fade = math.clamp((t - hold) / 0.15, 0, 1)
					local s = rad / (tpl.X / 2)
					ring.Size = Vector3.new(tpl.X * s, tpl.Y * 3 * (1 - fade * 0.9), tpl.Z * s)
					rim.Size = ring.Size * Vector3.new(1.08, 2, 1.08)
					local cf = CFrame.new(root.Position) * CFrame.Angles(0, t * 4, 0)
					ring.CFrame, rim.CFrame = cf, cf
					ring.Transparency = fade
					rim.Transparency = 0.3 + 0.7 * fade
					return true
				end)
			end
		end
		task.delay(0.035, function()
			Kit.flipBurst(att, "ElectricSplash", 2, {
				Color = Common.seq(WHITE, el.Secondary),
				Size = Common.nseq({ { 0, 4 }, { 1, 6 } }),
				Lifetime = NumberRange.new(0.1, 0.13),
				Speed = NumberRange.new(0),
				Brightness = 3,
				ZOffset = 1,
			}, { budget = budget })
		end)
		Kit.floorLight(point, el.Light, 10, 1.8, 0.35, { budget = budget })
	end
	task.delay(0.06, function()
		Kit.sparks(att, if data.victim then 22 else 12, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 70,
			speed = { 25, 50 },
			life = { 0.12, 0.28 },
			gravity = 30,
			budget = budget,
		})
	end)
	Kit.flipBurst(
		att,
		"SmokeRoll",
		2,
		Arcane.smoke(el.Dark, {
			Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
			Speed = NumberRange.new(1, 3),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.5, 0.7),
		}),
		{ budget = budget }
	)
	if data.victim then
		Common.sound("HookGrab", point)
	end
end

return ArcaneHook
