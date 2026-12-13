-- Ice Chain look (Frost + Hook, Source RightHand; VFX overhaul phase C, frost reel look:
-- Docs/VfxReference/frost_breakdown.md). No wand: a barbed ice head forms on the right palm and is flung out on
-- a chain of solid ice links that freezes link by link behind it (CastPose "IceChain").
--
-- In plain words, phase by phase:
--   charge   motes pulled into the palm, a cold breath, then a barbed crystal head (one long shard, two barbs
--            swept back) pops onto the palm under a small star flash and grows.
--   release  a star flash, a razor ring, lavender streaks along the throw and a puff of mist.
--   flight   the head (solid crystals with baked bright edges, white flash cooling to cyan) races out with a
--            lavender streak on its point; behind it the chain freezes link by link: every new link appears
--            white-hot for 2 frames, then turns to solid ice (IceChainLink, falls back to the ChainLink mesh in
--            frosted ice); glints run along it and frost mist drifts off the head.
--   bite     on a body: a star flash, splinters popping off, lavender streaks, mist, the body flashes frost blue
--            while it is dragged in. On a surface: a few small crystals crack out and frost marks the spot.
--   return   the chain whips back to the hand (HookRig); at the end the links left and the head pop one by one
--            back toward the hand under small puffs (Kit.removeInOrder).
--
-- Interface (Fx/Bolt.luau Own + Fx/Charge.luau OWN): charge / muzzle / make / step / stop / impact / late.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local HookRig = require(script.Parent.HookRig)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local IceChain = {}

local WHITE, ICE, EDGE = Frost.WHITE, Frost.ICE, Frost.EDGE
local MAX = 54 -- links (enough for the hook's full range, 60 studs)
local SPACING = 1.15
local LINK_SCALE = 1.6 -- links drawn bigger than the mesh, so the chain reads at the ~25-stud showcase distance
local LINK_GLOW = 3.2 -- emissive on the solid links (the bright facet edges glow)

-- the head's crystals, in the head's frame (Y = forward): one long point and two barbs swept back
local HEAD = {
	{
		name = "CrystalShardC",
		rel = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -0.45, 0),
		length = 3.2,
		wide = 2.4,
	},
	{
		name = "CrystalShardC",
		rel = CFrame.Angles(math.rad(-140), 0, math.rad(32)) * CFrame.new(0, -0.15, 0),
		length = 1.7,
		wide = 2,
	},
	{
		name = "CrystalShardC",
		rel = CFrame.Angles(math.rad(-140), 0, math.rad(-32)) * CFrame.new(0, -0.15, 0),
		length = 1.7,
		wide = 2,
	},
}

type Link = {
	part: BasePart,
	look: SurfaceAppearance?,
	shown: number,
	visible: boolean,
	solid: Enum.Material,
	color: Color3,
}
type Chain = { links: { Link }, head: { Frost.Crystal }, glow: { Beam }, a0: BasePart, a1: BasePart }
local chains: { [BasePart]: Chain } = setmetatable({}, { __mode = "k" }) :: any

local lookFolder: Instance? = nil
local function linkLook(name: string): SurfaceAppearance?
	if not lookFolder then
		local assets = game:GetService("ReplicatedStorage"):FindFirstChild("Assets")
		lookFolder = assets and assets:FindFirstChild("VfxMeshes")
	end
	local t = lookFolder and lookFolder:FindFirstChild(name .. "_Look")
	return if t and t:IsA("SurfaceAppearance") then t else nil
end

-- One link: the IceChainLink mesh (solid ice with baked bright edges) if the kit has it, else the ChainLink loop
-- in frosted ice, else a thin box loop. Starts hidden.
local function newLink(roll: number): Link
	local name = if Mesh.has("IceChainLink") then "IceChainLink" else "ChainLink"
	local p = Mesh.clone(name, { Material = Enum.Material.SmoothPlastic, Color = ICE, Transparency = 1 })
	local look: SurfaceAppearance? = nil
	local solid = Enum.Material.SmoothPlastic
	local color = ICE
	if p then
		local tpl = linkLook(name)
		if tpl then
			local l = tpl:Clone()
			pcall(function()
				local a = l :: any
				a.EmissiveMaskContent = Content.fromUri(a.ColorMap)
				a.EmissiveStrength = LINK_GLOW
				a.EmissiveTint = Color3.fromRGB(90, 195, 240)
			end)
			look = l
		else
			solid = Enum.Material.Ice
			color = ICE:Lerp(EDGE, 0.45)
		end
	else
		p = Common.part({
			Size = Vector3.new(0.5, 0.12, 0.85),
			Material = Enum.Material.Ice,
			Color = color,
			Transparency = 1,
		}) :: any
		solid = Enum.Material.Ice
	end
	local part = p :: BasePart
	part.Size *= LINK_SCALE
	part:SetAttribute("Roll", roll)
	return { part = part, look = look, shown = 0, visible = false, solid = solid, color = color }
end

local function solidify(l: Link)
	local p = l.part
	p.Transparency = 0
	p.Material = l.solid
	p.Color = l.color
	if l.look then
		l.look.Parent = p
	end
end

local function placeLink(l: Link, cf: CFrame?)
	local p = l.part
	if not cf then
		if l.visible then
			l.visible = false
			p.Transparency = 1
			if l.look then
				l.look.Parent = nil
			end
		end
		return
	end
	p.CFrame = cf * CFrame.Angles(0, 0, p:GetAttribute("Roll") :: number)
	l.shown += 1
	if l.shown == 1 then -- frozen this frame: white-hot for 2 frames, then solid ice
		l.visible = true
		p.Transparency = 0
		p.Material = Enum.Material.Neon
		p.Color = WHITE
	elseif l.shown == 3 or (l.shown > 3 and not l.visible) then
		l.visible = true
		solidify(l)
	end
end

-- ===== charge: the barbed head forms on the palm =====

function IceChain.charge(data, windUp: number)
	local pieces = {}
	for _, h in ipairs(HEAD) do
		-- the palm frame's Y is forward; the head's table is in a frame whose -Z is forward
		table.insert(pieces, {
			name = h.name,
			rel = CFrame.Angles(math.pi / 2, 0, 0) * h.rel,
			length = h.length * 0.8,
			wide = h.wide,
		})
	end
	return Frost.palmCharge(data, windUp, {
		pieces = pieces,
		alongAim = true,
		formAt = 0.3,
		grow = function(k)
			return 0.6 + 0.4 * k
		end,
	})
end

-- ===== release =====

function IceChain.muzzle(origin: Vector3, dir: Vector3, el, data)
	local budget = Kit.budget.new(origin, Kit.isMine(data and data.caster))
	Kit.starFlash(origin, el.Primary, 6, 2)
	Mesh.play("RingThin", {
		cf = Mesh.up(origin, dir),
		scale = Vector3.new(0.5, 3, 0.5),
		grow = Vector3.new(3.4, 0.2, 3.4),
		time = 0.14,
		hold = 0,
		color = EDGE,
		alpha = { 0, 1 },
	})
	Frost.streaks(origin, 12, { dir = dir, spread = 18, speed = { 45, 80 }, budget = budget })
	Frost.puff(origin, 3, 0.8, budget, { Speed = NumberRange.new(2, 5), Lifetime = NumberRange.new(0.5, 0.7) })
	Common.sound("HookCast", origin)
	Common.sound("ShardCast", origin)
end

-- ===== flight =====

function IceChain.make(origin: Vector3, dir: Vector3, el, data)
	local head =
		Common.part({ Size = Vector3.one * 0.4, CFrame = CFrame.lookAt(origin, origin + dir), Transparency = 1 })
	-- a soft frost glow line running along the chain (hand -> head), so it reads as one bright line from afar
	local p0 = Common.part({ Size = Vector3.one * 0.2, CFrame = head.CFrame, Transparency = 1, Parent = head })
	local p1 = Common.part({ Size = Vector3.one * 0.2, CFrame = head.CFrame, Transparency = 1, Parent = head })
	local a0 = Instance.new("Attachment")
	a0.Parent = p0
	local a1 = Instance.new("Attachment")
	a1.Parent = p1
	local glow = Kit.beam(a0, a1, { el = el, core = WHITE, color = EDGE, width = 0.18, halo = 4, alpha = 0.45 })
	local ch: Chain = { links = {}, head = {}, glow = glow, a0 = p0, a1 = p1 }
	-- the head's glow sheath
	Frost.sheath(head, 3, 0.4, el, 0.1)
	for _, h in ipairs(HEAD) do
		local c = Frost.crystal(h.name, head.CFrame * h.rel, h.length, h.wide)
		if c then
			Frost.flashIn(c)
			table.insert(ch.head, c)
		end
	end
	local tip = Common.part({ Size = Vector3.one * 0.2, CFrame = head.CFrame, Transparency = 1, Parent = head })
	tip.Name = "Tip"
	local tr = Frost.trail(tip, 0.7, 0.25, 0)
	tr.Brightness = 3
	local lod = Kit.budget.lod(origin, Kit.isMine(data and data.caster))
	local att = Instance.new("Attachment")
	att.Parent = head
	Common.emitter(
		att,
		Frost.mist({
			Rate = math.floor(18 * lod + 0.5),
			LightEmission = 0.3,
			Size = Common.nseq({ { 0, 1 }, { 1, 2.6 } }),
			Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
			Speed = NumberRange.new(0.2, 1),
			Acceleration = Vector3.new(0, -2, 0),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	for i = 1, MAX do
		table.insert(ch.links, newLink(if i % 2 == 0 then math.pi / 2 else 0))
	end
	chains[head] = ch
	return head
end

local function draw(entry, pos: Vector3, facing: Vector3)
	local head = entry.core
	local cf = CFrame.lookAt(pos, pos + facing)
	head.CFrame = cf
	local ch = chains[head]
	if not ch then
		return
	end
	for i, c in ipairs(ch.head) do
		if c.part.Parent then
			c.setBase(cf * HEAD[i].rel)
		end
	end
	local tip = head:FindFirstChild("Tip") :: BasePart?
	if tip then
		tip.CFrame = cf * CFrame.new(0, 0, -2.4)
	end
	local hand = HookRig.tip(entry)
	ch.a0.CFrame = CFrame.new(hand)
	ch.a1.CFrame = CFrame.new(pos - facing * 0.6)
	local frames = HookRig.links(hand, pos - facing * 0.6, SPACING, 0.25)
	for i, l in ipairs(ch.links) do
		placeLink(l, frames[i])
	end
	entry.nextGlint = (entry.nextGlint or 0) - 1
	if entry.nextGlint <= 0 and #frames > 2 then -- glints running along the chain
		entry.nextGlint = 4
		local _, a = Common.anchor(frames[math.random(1, #frames)], 0.6)
		Common.burst(
			a,
			1,
			Frost.glitterProps({
				Speed = NumberRange.new(0),
				Size = Common.nseq({ { 0, 0 }, { 0.4, 1.1 }, { 1, 0 } }),
				Lifetime = NumberRange.new(0.25, 0.3),
			})
		)
	end
end

function IceChain.step(entry, pos: Vector3, dir: Vector3, _dt: number)
	draw(entry, pos, dir)
end

function IceChain.stop(entry, data)
	HookRig.stop(entry, data, function(pos, facing)
		draw(entry, pos, facing)
	end, function()
		local head = entry.core
		local ch = chains[head]
		chains[head] = nil
		if not ch then
			head:Destroy()
			return
		end
		-- the head and the links still showing pop one by one, from the head back toward the hand
		local list: { Instance } = {}
		for _, c in ipairs(ch.head) do
			table.insert(list, c.part)
		end
		for i = #ch.links, 1, -1 do
			local l = ch.links[i]
			if l.part.Transparency < 1 then
				table.insert(list, l.part)
			else
				l.part:Destroy()
			end
		end
		local el = entry.el or Common.element(data.spell)
		local at = head.Position
		if #ch.glow > 0 then
			Kit.fade(ch.glow, 0.12)
		end
		-- a bright shatter: the head bursts into chunks, and every few links a chunk flies off as it breaks
		Kit.starFlash(at, el.Primary, 6, 2, { pop = false })
		Frost.shatter(at, Vector3.yAxis, 5, 0.8, 16)
		local nth = 0
		for _, inst in ipairs(list) do
			nth += 1
			if nth % 5 == 0 and inst:IsA("BasePart") then
				local p = (inst :: BasePart).Position
				task.delay(nth * 0.012, function()
					Frost.shatter(p, Vector3.yAxis, 1, 0.5, 10)
				end)
			end
		end
		Common.sound("ShardImpact", at)
		Kit.removeInOrder(list, 0.012, "ice", {
			el = el,
			color = ICE,
			core = EDGE,
			budget = Kit.budget.new(at, Kit.isMine(entry.caster)),
		})
		head:Destroy()
	end)
end

function IceChain.late(entry, data)
	HookRig.late(entry, data)
	if data.victim and not entry.overlaid then
		entry.overlaid = true
		Kit.hitOverlay(data.victim, Common.element(data.spell).Primary)
	end
end

-- ===== the bite =====

function IceChain.impact(data, el, entry)
	if data.fizzle then
		return
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local dir: Vector3 = (entry and entry.dir) or -normal
	local mine = Kit.isMine(data.caster, data.victim)
	local budget = Kit.budget.new(point, mine)
	local out = (normal - dir * 0.3).Unit
	Kit.starFlash(point + out * 0.3, el.Primary, 9, 3)
	Mesh.play("RingThin", {
		cf = Mesh.up(point + out * 0.3, out),
		scale = Vector3.new(0.8, 3, 0.8),
		grow = Vector3.new(5, 0.3, 5),
		time = 0.2,
		hold = 0,
		color = WHITE,
		colorTo = EDGE,
		alpha = { 0, 1 },
	})
	Frost.shatter(point + out * 0.3, out, 4, 0.7, 16)
	Common.sound("HookGrab", point)
	Common.sound("ShardImpact", point)
	Common.shake(0.2, 0.15, point, 30)
	Frost.afterFrames(1, function()
		Frost.streaks(point, 20, { dir = out, spread = 65, speed = { 40, 75 }, budget = budget })
		local _, att = Common.anchor(CFrame.lookAt(point, point + out), 1.5)
		Frost.chips(att, budget:take("particles", 14), { SpreadAngle = Vector2.new(70, 70) })
		Frost.puff(point, 4, 1.6, budget)
	end)
	local crystals: { Frost.Crystal } = {}
	if data.victim then
		if entry then
			entry.overlaid = true
		end
		Kit.hitOverlay(data.victim, el.Primary)
		for i = 1, 5 do
			local d = (out + Frost.outDir(out, i * 1.26) * 1).Unit
			local c = Frost.crystal("CrystalShardC", Mesh.along(point - d * 0.1, d, math.random() * 6), 1.6, 1.6)
			if c then
				Frost.grow(c)
				table.insert(crystals, c)
			end
		end
		task.delay(0.3, function()
			Frost.popInOrder(crystals, 0.03, el, Kit.budget.new(point, mine), 0.08)
		end)
		return
	end
	for i = 1, 4 do
		local a = i * 1.57 + math.random() * 0.5
		local d = (normal + Frost.outDir(normal, a) * (0.7 + math.random() * 0.4)).Unit
		local c = Frost.crystal(
			"CrystalShardC",
			Mesh.along(point - normal * 0.1, d, math.random() * 6),
			1.1 + math.random() * 0.7,
			1.6
		)
		if c then
			Frost.grow(c)
			table.insert(crystals, c)
		end
	end
	if normal.Y > 0.6 then
		Kit.groundMark("frost", point, normal, 5, { el = el, budget = budget, life = 2.4 })
	end
	task.delay(0.8, function()
		Frost.popInOrder(crystals, 0.04, el, Kit.budget.new(point, mine))
	end)
end

return IceChain
