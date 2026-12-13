-- The Heal look (Light's effect, Phase E 2026-12-10; server StatusService.heal, SpellFx "Status" "Heal"): the
-- wizard who just got a few HP back is touched by soft warm light. Small heals only (W-034), so the look is soft
-- and short, never a big burst:
--   a thin spoked halo (Blender "HaloRing") rising from the feet up the body and closing in as it fades,
--   a soft gold glow round the chest, golden motes rising up the body, two or three tiny glints.
-- Several heals in a row (a Sunray's ticks, Light Barrier's shelter) don't stack: a new one inside 0.35 s only
-- keeps the motes going a little longer.
-- ElementFx.status hands "Heal" here.

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Radiance = require(script.Parent.Radiance)

local Heal = {}

type Entry = { t: number, until_: number, motes: ParticleEmitter? }
local recent: { [Model]: Entry } = setmetatable({}, { __mode = "k" }) :: any

function Heal.apply(char: Model, time: number)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local torso = (char:FindFirstChild("UpperTorso") or root) :: BasePart?
	if not root or not torso then
		return
	end
	local el = Common.Config.Spells.Elements.Light
	local life = math.max(time or 0.8, 0.4)
	local now = os.clock()
	local r = recent[char]
	if r and now - r.t < 0.35 then
		r.until_ = now + life -- the same glow keeps going a little longer
		return
	end
	local lod = Kit.budget.lod(root.Position, Kit.isMine(char))
	local entry: Entry = { t = now, until_ = now + life, motes = nil }
	recent[char] = entry

	-- golden motes rising up the body
	entry.motes = Common.emitter(root, {
		Texture = Common.Tex.Specs,
		Color = Common.seq(el.Core, el.Secondary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Common.nseq({ { 0, 0 }, { 0.15, 0.14 }, { 1, 0 } }),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(1.5, 3),
		Acceleration = Vector3.new(0, 3, 0),
		Drag = 1,
		Lifetime = NumberRange.new(0.6, 1),
		Rate = 30 * lod,
	})
	-- a soft warm glow round the chest (no PointLight: bodies must not wash out)
	local att = Instance.new("Attachment")
	att.Parent = torso
	local glow = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		Color = Common.seq(el.Secondary, el.Primary),
		LightEmission = 1,
		LightInfluence = 0,
		Size = NumberSequence.new(4.5),
		Transparency = Common.nseq({ { 0, 0.78 }, { 0.5, 0.72 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.25, 0.3),
		Speed = NumberRange.new(0),
		Rate = 14,
		LockedToPart = true,
	})
	-- a thin spoked halo rising from the feet up the body, closing in as it goes
	local halo = Radiance.neon("HaloRing", el.Secondary, 0.15) or Radiance.neon("RingThin", el.Secondary, 0.15)
	local tpl = if halo then halo.Size else Vector3.one
	local half = if halo and halo.Name == "HaloRing" then tpl.X / 2.44 else tpl.X / 2
	Kit.starFlash(torso.Position, el.Secondary, 2.2, 2, { pop = false, streak = false })
	Radiance.glints(torso.Position, 3, el, { speed = { 1, 3 }, size = 0.6, lod = lod })
	Kit.every(function(_dt, t)
		local alive = char.Parent ~= nil and root.Parent ~= nil
		local k = math.clamp(t / 0.7, 0, 1)
		if halo then
			if not alive or k >= 1 then
				halo:Destroy()
				halo = nil
			else
				local e = 1 - (1 - k) ^ 2
				local rad = 1.9 - 1.1 * e
				local base = root.Position - Vector3.new(0, 2.8, 0)
				halo.Size = Vector3.new(tpl.X * rad / half, tpl.Y * 2 * (1 - k * 0.7), tpl.Z * rad / half)
				halo.CFrame = CFrame.new(base + Vector3.new(0, 0.1 + 4.2 * e, 0)) * CFrame.Angles(0, t * 2.5, 0)
				halo.Transparency = 0.15 + 0.85 * k ^ 1.5
			end
		end
		if not alive or os.clock() >= entry.until_ then
			if entry.motes then
				entry.motes.Enabled = false
				Common.cleanup(entry.motes, 1.2)
			end
			glow.Enabled = false
			Common.cleanup(att, 0.4)
			if recent[char] == entry then
				recent[char] = nil
			end
			if halo then
				halo:Destroy()
			end
			return false
		end
		return true
	end)
end

return Heal
