-- Mortar look (Rare Technique, Bolt + Slam, cast in Arcane, Source "BothHands", pose "Mortar"; Phase E wave 2).
-- "A lobbed shot that pounds the ground where it lands" (Wizard Combo Spells §5 row 1). Server: Forms/Lob (one
-- heavy shell on a fixed arc; it pounds everyone within Radius of where it really lands).
--
-- Charge (Charge.luau OWN -> Mortar.charge): both hands cupped low at the belly, then heaved up: between the palms a
--   heavy faceted crystal shell (Blender MortarShell) condenses out of the arcane charge, see-through first and
--   solid by the throw, a white-hot heart glowing through its seams, two thin rings and sparks drawn in.
-- Throw (SpellStep "lob"): a star and a thin ring burst off the hands, a navy puff; the shell rises in a high arc,
--   nose turning along its path, spinning slowly on its axis, a white and a blue trail, navy smoke streaming
--   behind, a little gyroscope of rings round it. The landing spot is marked at once: a rune sigil and a thin
--   ring closing in on it as the shell comes down (so it can be dodged).
-- Landing (SpellStep "land"): a 0.12 s world dim; the shell bursts into crystal splinters; a white column of
--   light punches up out of the impact for two frames; the heavy arcane slam (star, ground flash, shock rings,
--   gold force ring, crater, cracks cooling to navy, dark rocks, dust, crescents); bodies the server hit flash blue.
--   A shell stopped by a deflect wave just bursts in the air.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Mortar = {}

local WHITE = Arcane.WHITE
local SHELL_LEN = 2.6 -- studs: the shell's length in flight

local shells: { [string]: any } = {}
local function key(data, i): string
	return tostring(data.caster) .. ":" .. tostring(data.seq) .. ":" .. tostring(i)
end

-- The point between both palms (Source BothHands), `out` studs in front of them.
local function between(char: Model, spellId: string): Vector3?
	local r = char:FindFirstChild("RightHand") :: BasePart?
	local l = char:FindFirstChild("LeftHand") :: BasePart?
	if r and l and r:IsA("BasePart") and l:IsA("BasePart") then
		return (r.Position + l.Position) / 2 + Vector3.new(0, 0.2, 0)
	end
	return Common.castPoint(char, spellId)
end

-- The shell: a crystal MortarShell (white-hot heart inside) or, without the kit, a small white-hot ball.
local function makeShell(at: Vector3, el, scale: number)
	local heart = Common.part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 0.7 * scale,
		CFrame = CFrame.new(at),
		Color = el.Core,
	})
	local body = Mesh.clone("MortarShell", {
		Material = Enum.Material.Glass,
		Color = el.Dark:Lerp(el.Primary, 0.35),
		Transparency = 0.15,
		Reflectance = 0.15,
		CFrame = CFrame.new(at),
	})
	local rim = Arcane.neon("MortarShell", el.Secondary, 0.65)
	local tpl = body and body.Size
	local h = { heart = heart, body = body, rim = rim, tpl = tpl, scale = scale }
	function h.place(cf: CFrame)
		heart.CFrame = cf
		heart.Size = Vector3.one * 0.7 * h.scale
		if body and tpl then
			body.Size = tpl * (SHELL_LEN * h.scale / tpl.Z)
			body.CFrame = cf
		end
		if rim and tpl then
			rim.Size = tpl * (SHELL_LEN * h.scale / tpl.Z) * 1.06
			rim.CFrame = cf
		end
	end
	function h.destroy()
		heart:Destroy()
		if body then
			body:Destroy()
		end
		if rim then
			rim:Destroy()
		end
	end
	return h
end

-- ===== charge: the shell condenses between the palms =====

function Mortar.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, {
		size = 0.5,
		rings = 2,
		cage = 2,
		point = function(c: Model, _r: number)
			return between(c, data.spell)
		end,
	})
	if not base then
		return nil
	end
	local shell = makeShell(base.position(), el, 0.3)
	if shell.body then
		shell.body.Transparency = 0.85
	end
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local p = between(char, data.spell)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not p or not root then
			return true
		end
		shell.scale = 0.3 + 0.55 * (1 - (1 - k) ^ 2)
		local fwd = root.CFrame.LookVector
		shell.place(CFrame.lookAt(p, p + fwd + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, t * 2))
		if shell.body then -- it condenses: see-through first, solid crystal by the throw
			shell.body.Transparency = math.max(0.15, 0.85 - k * 0.9)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			local at = shell.heart.Position
			shell.destroy()
			base.stop(cancelled)
			if cancelled then
				Arcane.shatter(at, 4, el, { speed = { 6, 12 }, scale = 0.5 })
			end
		end,
		position = base.position,
	}
end

-- ===== the throw: every shell on its arc, every landing marked =====

function Mortar.lob(data)
	local el, spell = Common.element(data.spell)
	if type(data.shots) ~= "table" then
		return
	end
	local flight: number = spell.FlightTime
	for _, s in ipairs(data.shots) do
		local budget = Kit.budget.new(s.from, Kit.isMine(data.caster))
		local lod = budget.lod
		-- the telegraph: a rune where it will land, and a thin ring closing in on it as it falls
		local mark = Arcane.sigil(s.to, s.normal, spell.Radius * 1.6, {
			el = el,
			color = el.Secondary,
			life = s.delay + flight + 0.3,
			spin = 0.8,
			alpha = 0.35,
		})
		Arcane.ring(
			Mesh.up(s.to + (s.normal or Vector3.yAxis) * 0.1, s.normal or Vector3.yAxis),
			spell.Radius * 1.1,
			spell.Radius * 0.15,
			s.delay + flight,
			el.Secondary,
			{ thick = 2.5, alpha = 0.2 }
		)
		-- the heave: star, a ring off the hands, sparks up the arc, a navy puff
		local up = (TechniqueFx.lobAt(s.from, s.to, s.apex, 0.05) - s.from).Unit
		Kit.starFlash(s.from, el.Secondary, 7, 3)
		Arcane.ring(Mesh.up(s.from, up), 0.4, 3, 0.18, WHITE, { thick = 2 })
		Kit.sparks(
			s.from,
			16,
			{ el = el, color = el.Secondary, dir = up, spread = 30, speed = { 30, 60 }, budget = budget }
		)
		Kit.flipBurst(
			s.from,
			"SmokeRoll",
			3,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 0.4 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			}),
			{ budget = budget }
		)
		Common.sound("OrbCast", s.from)

		local shell = makeShell(s.from, el, 1)
		-- two trails (white thin, blue wide) and a navy smoke stream off the tail
		local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
			local a0 = Instance.new("Attachment")
			a0.Position = Vector3.new(0, width / 2, 0)
			a0.Parent = shell.heart
			local a1 = Instance.new("Attachment")
			a1.Position = Vector3.new(0, -width / 2, 0)
			a1.Parent = shell.heart
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = life
			tr.FaceCamera = true
			tr.LightEmission = 1
			tr.Color = color
			tr.Transparency = alpha
			tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
			tr.Parent = shell.heart
		end
		trail(0.35, 0.25, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
		trail(1.4, 0.35, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.5 }, { 1, 1 } }))
		local att = Instance.new("Attachment")
		att.Parent = shell.heart
		Common.emitter(att, {
			Texture = Common.Tex.GlowSoft or Common.Tex.Glow,
			LockedToPart = true,
			Rate = 20,
			Color = Common.seq(el.Secondary, el.Primary),
			Size = NumberSequence.new(4),
			Transparency = Common.nseq({ { 0, 0.55 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.1, 0.14),
		})
		if lod > 0.3 then
			Common.emitter(
				att,
				Arcane.smoke(el.Dark, {
					Rate = 26,
					Speed = NumberRange.new(0.3, 1),
					Size = Common.nseq({ { 0, 0.9 }, { 1, 3 } }),
					Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.45 }, { 1, 1 } }),
					Lifetime = NumberRange.new(0.5, 0.8),
				})
			)
		end
		local cage = if lod >= 0.5
			then Arcane.gyro({
				count = 2,
				colors = { WHITE, el.Secondary },
				radius = 1.6,
				alpha = 0.3,
				spin = 7,
				centre = function()
					return if shell.heart.Parent then shell.heart.Position else nil
				end,
			})
			else nil
		local entry = { shell = shell, cage = cage, mark = mark, gone = false }
		shells[key(data, s.i)] = entry
		local t0 = -(s.delay or 0)
		local prev = s.from
		Kit.every(function(dt, _t)
			if entry.gone then
				return false
			end
			t0 += dt
			if t0 < 0 then
				return true
			end
			local k = math.clamp(t0 / flight, 0, 1)
			local pos = TechniqueFx.lobAt(s.from, s.to, s.apex, k)
			local vel = pos - prev
			prev = pos
			if vel.Magnitude > 1e-3 then
				shell.place(CFrame.lookAt(pos, pos + vel) * CFrame.Angles(0, 0, t0 * 5))
			end
			if t0 > flight + 1 then -- the landing never came (lag, caster left): just fade it
				Mortar.finish(entry)
				return false
			end
			return true
		end)
	end
end

function Mortar.finish(entry)
	if entry.gone then
		return
	end
	entry.gone = true
	if entry.cage then
		entry.cage.stop()
	end
	if entry.mark then
		entry.mark:stop()
	end
	for _, d in ipairs(entry.shell.heart:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	local heart = entry.shell.heart
	heart.Transparency = 1
	if entry.shell.body then
		entry.shell.body:Destroy()
	end
	if entry.shell.rim then
		entry.shell.rim:Destroy()
	end
	Common.cleanup(heart, 0.8)
end

-- ===== the landing =====

function Mortar.land(data)
	local el = Common.element(data.spell)
	local entry = shells[key(data, data.i)]
	shells[key(data, data.i)] = nil
	if entry then
		Mortar.finish(entry)
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	if normal.Magnitude < 1e-3 then
		normal = Vector3.yAxis
	end
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	if data.outcome == "blocked" then -- a deflect wave caught it: it bursts in the air
		Kit.starFlash(point, el.Secondary, 7, 3)
		Arcane.shatter(point, 6, el, { dir = normal, spread = 1.2, speed = { 14, 28 } })
		Kit.sparks(point, 20, { el = el, color = el.Secondary, speed = { 20, 45 }, budget = budget })
		Common.sound("OrbImpact", point)
		return
	end
	local r: number = data.radius or 10
	Kit.stage({ from = point, hold = 0.12, worldOnly = true, tint = el.Light })
	-- the shell bursts: crystal splinters thrown up and out
	Arcane.shatter(
		point + normal,
		if budget.lod >= 1 then 9 else 5,
		el,
		{ dir = normal, spread = 1, speed = { 22, 44 } }
	)
	-- a white column of light punching up out of the impact for two frames, a thin blue one a beat longer
	Mesh.play("Needle", {
		cf = Mesh.along(point + normal * 5, normal),
		scale = Vector3.new(7, 5, 7), -- (the Needle mesh is 0.1 x 2 x 0.1)
		time = 0.05,
		cut = true,
		color = WHITE,
	})
	Mesh.play("Needle", {
		cf = Mesh.along(point + normal * 4, normal),
		scale = Vector3.new(16, 4, 16),
		grow = Vector3.new(0.1, 1.3, 0.1),
		time = 0.18,
		hold = 0,
		color = el.Secondary,
		alpha = { 0.3, 1 },
	})
	TechniqueFx.slam(point, normal, r, el, {
		budget = budget,
		scale = 1.15,
		victims = data.victims,
		shake = 0.7,
		crackle = 1.4,
		sound = "SlamImpact",
	})
	Common.sound("OrbImpact", point)
end

return Mortar
