-- Bounce Bomb look (Rare Technique, Slam + Orb, cast in Arcane, Source "RightHand", pose "BounceBomb"; Phase E
-- wave 2). "An orb that bounces and slams the ground each bounce" (Wizard Combo Spells §5 row 9). Server:
-- Forms/BounceBomb (works out every landing at the release and slams each one).
--
-- Charge (Charge.luau OWN -> BounceBomb.charge): the arm swings back low for an underhand bowl; in the open palm a
--   heavy rune bomb forms: a white-hot heart, a dark cracked stone shell (Blender MagmaShell, navy basalt) closing
--   round it plate by plate with the light leaking out of the seams, two thin rings spinning round it, sparks
--   pulled in, a star glint just before the throw.
-- Throw (SpellStep "throw"): a star at the palm; the bomb flies in a low arc, spinning, seams glowing, a thin
--   blue trail and a navy smoke wisp behind it, a cage of rings round it.
-- Each bounce (SpellStep "bounce"): the shell squashes flat for a frame; a rune is stamped into the ground; a slam
--   in miniature: star, white ground flash, thin shock rings, cracks cooling to navy, rocks and grit, a gold ring,
--   bodies the server hit flash blue. Each bounce is a little bigger than the last.
-- Last bounce: the bomb detonates: the world dims for a beat, the shell bursts into faceted crystal splinters and
--   stone plates, a hex dome of force flattens out to the edge, a big slam, smoke and embers.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Ground = require(script.Parent.Ground)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local BounceBomb = {}

local WHITE = Arcane.WHITE
local GOLD = Arcane.GOLD
local SHELL = Color3.fromRGB(26, 30, 46) -- the bomb's stone: a dark navy basalt
local R_BOMB = 1.0 -- studs: the bomb's radius in flight

local bombs: { [string]: any } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

-- The bomb itself: heart + shell + halo (+ a trail and rings while it flies). Returns a handle.
local function makeBomb(at: Vector3, el, scale: number, lod: number)
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R_BOMB * 1.5 * scale,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local inner = Common.part({ -- the blue light filling the seams, just under the shell
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * R_BOMB * 1.85 * scale,
		CFrame = CFrame.new(at),
		Color = el.Primary,
		Transparency = 0.1,
	})
	local shell = Mesh.clone("MagmaShell", {
		Material = Enum.Material.Basalt,
		Color = SHELL,
		CFrame = CFrame.new(at),
	})
	local shellTpl = shell and shell.Size
	if shell and shellTpl then
		shell.Size = shellTpl * (R_BOMB * 2 * scale / shellTpl.X)
	end
	local att = Instance.new("Attachment")
	att.Parent = heart
	local halo = Common.emitter(att, {
		Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
		LockedToPart = true,
		Rate = 20,
		Color = Common.seq(el.Secondary, el.Primary),
		Size = NumberSequence.new(R_BOMB * 4.5 * scale),
		Transparency = Common.nseq({ { 0, 0.7 }, { 1, 1 } }),
		Lifetime = NumberRange.new(0.1, 0.14),
	})
	local h = {
		heart = heart,
		inner = inner,
		shell = shell,
		shellTpl = shellTpl,
		att = att,
		halo = halo,
		scale = scale,
		spin = CFrame.identity,
		squash = 1,
	}
	function h.place(pos: Vector3)
		local cf = CFrame.new(pos) * h.spin
		local s = h.scale
		local sq = Vector3.new(1 / math.sqrt(h.squash), h.squash, 1 / math.sqrt(h.squash))
		heart.CFrame = CFrame.new(pos)
		heart.Size = Vector3.one * R_BOMB * 1.5 * s * sq
		inner.CFrame = CFrame.new(pos)
		inner.Size = Vector3.one * R_BOMB * 1.85 * s * sq
		if shell and shellTpl then
			shell.CFrame = cf
			shell.Size = shellTpl * (R_BOMB * 2 * s / shellTpl.X) * sq
		end
	end
	function h.destroy()
		heart:Destroy()
		inner:Destroy()
		if shell then
			shell:Destroy()
		end
	end
	local _ = lod
	return h
end

-- ===== charge: the bomb forms in the palm =====

function BounceBomb.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local lod = Kit.budget.lod(char:GetPivot().Position, Kit.isMine(char, nil))
	local base = Arcane.palmCharge(data, windUp, { size = 0.5, rings = 2, cage = 2 })
	if not base then
		return nil
	end
	local p0 = Arcane.palm(char, data.spell, 0.6) or base.position()
	local bomb = makeBomb(p0, el, 0.25, lod)
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = Arcane.palm(char, data.spell, 0.4 + 0.5 * k)
		if not p or not char.Parent then
			return true
		end
		bomb.scale = 0.25 + 0.5 * (1 - (1 - k) ^ 2)
		bomb.spin = CFrame.Angles(t * 2, t * 3, 0)
		bomb.place(p)
		-- the shell closes plate by plate: it starts see-through and goes solid
		if bomb.shell then
			bomb.shell.Transparency = math.max(0, 0.7 - k * 1.1)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			local at = bomb.heart.Position
			bomb.destroy()
			base.stop(cancelled)
			if cancelled then
				Arcane.shatter(at, 4, el, { speed = { 6, 12 }, scale = 0.4 })
			end
		end,
	}
end

-- ===== the throw: the bomb flies from landing to landing =====

function BounceBomb.throw(data)
	local el = Common.element(data.spell)
	local landings: { Vector3 } = data.landings
	local hopTime: number = data.hopTime
	local height: number = data.height
	if not landings or #landings == 0 then
		return
	end
	local from: Vector3 = data.from
	local budget = Kit.budget.new(from, Kit.isMine(data.caster))
	local lod = budget.lod
	Kit.starFlash(from, el.Secondary, 6, 3)
	Kit.sparks(from, 14, { el = el, dir = (landings[1] - from).Unit, spread = 30, speed = { 25, 50 }, budget = budget })
	Common.sound("OrbCast", from)

	local bomb = makeBomb(from, el, 0.75, lod)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.45, 0)
	a0.Parent = bomb.heart
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.45, 0)
	a1.Parent = bomb.heart
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.25
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Color = Common.seq(el.Core, el.Secondary, el.Primary)
	trail.Transparency = Common.nseq({ { 0, 0.2 }, { 1, 1 } })
	trail.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0.1 } })
	trail.Parent = bomb.heart
	local wisp = Common.emitter(
		bomb.att,
		Arcane.smoke(el.Dark, {
			Rate = if lod >= 0.5 then 16 else 6,
			Speed = NumberRange.new(0.5, 1.5),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.4 } }),
			Transparency = Common.nseq({ { 0, 0.5 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.4, 0.6),
		})
	)
	local cage = Arcane.gyro({
		count = 2,
		colors = { WHITE, el.Secondary },
		radius = 1.4,
		alpha = 0.35,
		spin = 8,
		centre = function()
			return if bomb.heart.Parent then bomb.heart.Position else nil
		end,
	})
	local entry = { bomb = bomb, cage = cage, wisp = wisp, gone = false }
	bombs[key(data)] = entry

	local total = hopTime * #landings
	local spinAxis = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	Kit.every(function(_dt, t)
		if entry.gone or not bomb.heart.Parent then
			return false
		end
		if t > total + 0.6 then -- the last bounce step never came (lag, caster left): fizzle out
			if bombs[key(data)] == entry then
				bombs[key(data)] = nil
			end
			BounceBomb.finish(entry, el)
			return false
		end
		local i = math.min(math.floor(t / hopTime) + 1, #landings)
		local k = math.clamp((t - (i - 1) * hopTime) / hopTime, 0, 1)
		local a = if i == 1 then from else landings[i - 1]
		local b = landings[i]
		local rise = if i == 1 then height * 0.6 else height * (1 - 0.15 * (i - 2))
		local lift = R_BOMB * 0.75
		local pos = a:Lerp(b, k) + Vector3.new(0, 4 * rise * k * (1 - k) + lift * (if i == 1 then k else 1), 0)
		-- squash for a few frames on each landing, stretch a little in the air
		local sinceLand = (t - (i - 1) * hopTime)
		local sq = if i > 1 and sinceLand < 0.06 then 0.6 + sinceLand / 0.06 * 0.4 else 1 + 0.12 * math.sin(k * math.pi)
		bomb.squash = sq
		bomb.spin = CFrame.fromAxisAngle(spinAxis.Magnitude > 1e-3 and spinAxis.Unit or Vector3.xAxis, t * 9)
		bomb.place(pos)
		return true
	end)
end

-- the bomb is gone: everything it carried stops
function BounceBomb.finish(entry, el)
	if entry.gone then
		return
	end
	entry.gone = true
	local at = entry.bomb.heart.Position
	entry.cage.stop()
	entry.wisp.Enabled = false
	entry.bomb.halo.Enabled = false
	entry.bomb.destroy()
	local _ = el
	return at
end

-- ===== each bounce =====

function BounceBomb.bounce(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local r: number = data.radius
	local index: number = data.index or 1
	local entry = bombs[key(data)]
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	local grow = 0.7 + 0.12 * index

	-- the rune stamped into the ground where it lands
	Arcane.sigil(at, normal, r * 0.9, { el = el, color = el.Secondary, life = 0.5, spin = 0 })

	if not data.last then
		TechniqueFx.slam(at, normal, r, el, {
			budget = budget,
			scale = 0.6 * grow,
			front = false,
			slashes = 2,
			rocks = if budget.lod >= 1 then 4 else 2,
			shards = 3,
			crackle = 0.6,
			shake = 0.35,
			victims = data.victims,
		})
		Common.sound("OrbImpact", at)
		return
	end

	-- the last bounce: it detonates
	bombs[key(data)] = nil
	if entry then
		BounceBomb.finish(entry, el)
	end
	Kit.stage({ from = at, hold = 0.15, worldOnly = true, tint = el.Light })
	local center = at + normal * R_BOMB
	Kit.starFlash(center, WHITE, 14, 3)
	-- the shell bursts: stone plates and faceted crystal splinters
	Arcane.shatter(center, if budget.lod >= 1 then 10 else 5, el, { dir = normal, spread = 1.2, speed = { 20, 40 } })
	local look = Ground.find(at, normal, 6)
	if look then
		local shellLook = table.clone(look)
		shellLook.color = SHELL
		shellLook.material = Enum.Material.Basalt
		Mesh.throwRocks(at, normal, 2, shellLook, if budget.lod >= 1 then 6 else 3, 1.2)
	end
	TechniqueFx.slam(at, normal, r * 1.15, el, {
		budget = budget,
		scale = 1.1,
		dome = true,
		victims = data.victims,
		shake = 0.7,
	})
	Arcane.ring(Mesh.up(at + normal * 0.15, normal), 1, r * 1.3, 0.5, GOLD, { thick = 1.4, alpha = 0.2 })
	Common.sound("OrbImpact", at)
end

return BounceBomb
