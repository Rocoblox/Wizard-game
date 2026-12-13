-- Volley look (Rare Technique, Bolt + Rain, cast in Arcane, Source "RightHand", pose "Volley"; Phase E wave 2).
-- "A fan of bolts arcing down on the aimed area" (Wizard Combo Spells §5 row 5). Server: Forms/Lob with Volley
-- (Count bolts thrown one after another, landing in a fan across the aimed spot; each pounds a small area).
--
-- Charge (Charge.luau OWN -> Volley.charge): the right arm drawn back and up like a javelin thrower; in the palm a
--   small arcane charge, and fanned out behind the hand a row of thin white-hot darts appears one by one (the
--   loaded volley), each in a faint cyan glow, quivering, sparks drawn in.
-- Throw (SpellStep "lob"): the darts leave the hand one after another, each with a small star and a thin ring;
--   a small rune is stamped where each one will land (the fan of marks shows the area, so it can be dodged).
--   Each dart flies a high arc, nose along its path: a needle of white light inside a cyan rim, a thin white
--   trail and a wider blue one, a navy wisp.
-- Each landing (SpellStep "land"): a 2-frame star, a spike crown, a thin shock ring with a dark twin, a small
--   gouge with cracks cooling to navy, a crescent, grit and sparks; the bodies the server hit flash blue. The
--   last dart's landing ends with a low arcane shimmer over the whole fan.

local Arcane = require(script.Parent.Arcane)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local TechniqueFx = require(script.Parent.TechniqueFx)

local Volley = {}

local WHITE = Arcane.WHITE
local DART = 2.4 -- studs: a dart's length

local darts: { [string]: any } = {}
local function key(data, i): string
	return tostring(data.caster) .. ":" .. tostring(data.seq) .. ":" .. tostring(i)
end

-- A dart: a white Neon needle inside a cyan rim copy (Needle mesh), or a thin white part without the kit.
local function makeDart(at: Vector3, dir: Vector3, el, scale: number)
	local core = Arcane.neon("Needle", WHITE, 0)
	local rim = Arcane.neon("Needle", el.Secondary, 0.55)
	local fallback: BasePart? = nil
	if not core then
		fallback = Common.part({ Size = Vector3.new(0.15, 0.15, DART), Color = el.Core })
	end
	local h = { core = core, rim = rim, fallback = fallback, scale = scale }
	function h.place(pos: Vector3, d: Vector3)
		local len = DART * h.scale
		local cf = Mesh.along(pos - d * len * 0.5, d)
		if core then
			core.Size = Vector3.new(0.16, len, 0.16)
			core.CFrame = cf
		end
		if rim then
			rim.Size = Vector3.new(0.5, len * 1.05, 0.5)
			rim.CFrame = cf
		end
		if fallback then
			fallback.CFrame = CFrame.lookAt(pos - d * len * 0.5, pos)
		end
	end
	function h.destroy()
		for _, p in ipairs({ core, rim, fallback }) do
			if p then
				p:Destroy()
			end
		end
	end
	h.place(at, dir)
	return h
end

-- ===== charge: the volley loads behind the hand =====

function Volley.charge(data, windUp: number)
	local char: Model = data.caster
	local el, spell = Common.element(data.spell)
	local base = Arcane.palmCharge(data, windUp, { size = 0.28, rings = 2, cage = 1.2, gold = false })
	if not base then
		return nil
	end
	local count = math.min(spell.Volley and spell.Volley.Count or 5, 9)
	local list = {}
	local done = false
	Kit.every(function(_dt, t)
		if done then
			return false
		end
		local k = math.clamp(t / math.max(windUp, 0.05), 0, 1)
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local p = base.position()
		if not root then
			return true
		end
		-- a new dart every few frames until the volley is loaded
		local want = math.floor(k * count + 0.5)
		while #list < want do
			local d = makeDart(p, root.CFrame.LookVector, el, 0.6)
			table.insert(list, d)
			Kit.starFlash(p, el.Secondary, 1.2, 2, { pop = false, streak = false })
		end
		-- fanned out behind the hand, pointing up-forward, quivering
		local cf = root.CFrame
		for i, d in ipairs(list) do
			local a = ((i - 1) / math.max(count - 1, 1) - 0.5) * 1.6
			local out = (cf.RightVector * math.sin(a) + cf.UpVector * math.cos(a)).Unit
			local pos = p + out * 0.9 - cf.LookVector * 0.3
			local aim = (cf.LookVector + cf.UpVector * 0.9 + out * 0.3).Unit
			local q = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 0.04
			d.place(pos + aim * DART * 0.3 + q, aim)
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			done = true
			for _, d in ipairs(list) do
				d.destroy()
			end
			base.stop(cancelled)
		end,
		position = base.position,
	}
end

-- ===== the throw =====

function Volley.lob(data)
	local el, spell = Common.element(data.spell)
	if type(data.shots) ~= "table" or #data.shots == 0 then
		return
	end
	local flight: number = spell.FlightTime
	local budget = Kit.budget.new(data.shots[1].from, Kit.isMine(data.caster))
	local lod = budget.lod
	local total = #data.shots
	for idx, s in ipairs(data.shots) do
		-- the fan of landing marks, all at once
		Arcane.sigil(s.to, s.normal, spell.Radius * 1.5, {
			el = el,
			color = el.Secondary,
			life = s.delay + flight + 0.15,
			spin = 1.4,
			alpha = 0.45,
		})
		task.delay(s.delay or 0, function()
			local up = (TechniqueFx.lobAt(s.from, s.to, s.apex, 0.05) - s.from).Unit
			Kit.starFlash(s.from, el.Secondary, 3.5, 2)
			Arcane.ring(Mesh.up(s.from, up), 0.3, 1.6, 0.12, WHITE, { thick = 1.5 })
			if idx == 1 or idx == total or lod >= 1 then
				Kit.sparks(
					s.from,
					8,
					{ el = el, color = el.Secondary, dir = up, spread = 25, speed = { 25, 45 }, budget = budget }
				)
			end
			if idx == 1 then
				Common.sound("BoltCast", s.from)
			end
			local dart = makeDart(s.from, up, el, 1)
			local carrier = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(s.from) })
			local function trail(width: number, life: number, color: ColorSequence, alpha: NumberSequence)
				local a0 = Instance.new("Attachment")
				a0.Position = Vector3.new(0, width / 2, 0)
				a0.Parent = carrier
				local a1 = Instance.new("Attachment")
				a1.Position = Vector3.new(0, -width / 2, 0)
				a1.Parent = carrier
				local tr = Instance.new("Trail")
				tr.Attachment0, tr.Attachment1 = a0, a1
				tr.Lifetime = life
				tr.FaceCamera = true
				tr.LightEmission = 1
				tr.Color = color
				tr.Transparency = alpha
				tr.WidthScale = Common.nseq({ { 0, 1 }, { 1, 0 } })
				tr.Parent = carrier
			end
			trail(0.25, 0.22, Common.seq(el.Core, el.Secondary), Common.nseq({ { 0, 0 }, { 1, 1 } }))
			if lod >= 0.5 then
				trail(0.9, 0.3, Common.seq(el.Secondary, el.Primary), Common.nseq({ { 0, 0.55 }, { 1, 1 } }))
			end
			local att = Instance.new("Attachment")
			att.Parent = carrier
			if lod >= 0.5 then
				Common.emitter(
					att,
					Arcane.smoke(el.Dark, {
						Rate = 12,
						Speed = NumberRange.new(0.2, 0.6),
						Size = Common.nseq({ { 0, 0.5 }, { 1, 1.6 } }),
						Transparency = Common.nseq({ { 0, 1 }, { 0.15, 0.55 }, { 1, 1 } }),
						Lifetime = NumberRange.new(0.35, 0.5),
					})
				)
			end
			local entry = { dart = dart, carrier = carrier, gone = false }
			darts[key(data, s.i)] = entry
			local prev = s.from
			Kit.every(function(_dt, t)
				if entry.gone then
					return false
				end
				local k = math.clamp(t / flight, 0, 1)
				local pos = TechniqueFx.lobAt(s.from, s.to, s.apex, k)
				local d = pos - prev
				prev = pos
				carrier.CFrame = CFrame.new(pos)
				if d.Magnitude > 1e-3 then
					dart.place(pos, d.Unit)
				end
				if t > flight + 1 then
					Volley.finish(entry)
					return false
				end
				return true
			end)
		end)
	end
end

function Volley.finish(entry)
	if entry.gone then
		return
	end
	entry.gone = true
	entry.dart.destroy()
	for _, d in ipairs(entry.carrier:GetDescendants()) do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
	Common.cleanup(entry.carrier, 0.8)
end

-- ===== each landing =====

function Volley.land(data)
	local el, spell = Common.element(data.spell)
	local entry = darts[key(data, data.i)]
	darts[key(data, data.i)] = nil
	if entry then
		Volley.finish(entry)
	end
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	if normal.Magnitude < 1e-3 then
		normal = Vector3.yAxis
	end
	local budget = Kit.budget.new(point, Kit.isMine(data.caster, data.victim))
	local lod = budget.lod
	if data.outcome == "blocked" then
		Kit.starFlash(point, el.Secondary, 3, 2)
		Kit.sparks(point, 10, { el = el, color = el.Secondary, speed = { 15, 30 }, budget = budget })
		return
	end
	local r: number = data.radius or spell.Radius
	local center = point + normal * 0.4
	Kit.starFlash(center, el.Secondary, 5, 2)
	Mesh.energy("SpikeBurst", { cf = Mesh.up(center, normal), scale = 1.1, time = 0.05, cut = true, dark = false }, el)
	Kit.floorLight(point, el.Light, 9, 1.6, 0.3, { budget = budget })
	local cf = Mesh.up(point + normal * 0.08, normal)
	Arcane.ring(cf, 0.3, r, 0.22, el.Secondary, { thick = 1.5 })
	Arcane.ring(cf, 0.35, r * 1.05, 0.22, el.Dark, { thick = 1.5, alpha = 0.4, material = Enum.Material.SmoothPlastic })
	if normal.Y > 0.6 then
		Kit.groundMark("gouge", point, normal, r * 0.8, { el = el, budget = budget, coolTime = 1.2 })
	end
	task.delay(0.035, function()
		Kit.sparks(center, 14, {
			el = el,
			color = el.Secondary,
			dir = normal,
			spread = 60,
			speed = { 25, 50 },
			life = { 0.12, 0.3 },
			gravity = 40,
			budget = budget,
		})
		if lod >= 0.5 then
			Arcane.risingSlashes(point, el, 1, { el.Secondary, WHITE }, 1)
		end
	end)
	task.delay(0.08, function()
		local look = Kit.findGround(point, normal, 4)
		if look and lod >= 0.5 then
			Kit.flipBurst(center, "DustBurst", 4, {
				Color = ColorSequence.new(look.color:Lerp(Arcane.DUST, 0.6)),
				Speed = NumberRange.new(4, 9),
				Drag = 3,
				Size = Common.nseq({ { 0, 1 }, { 1, 3 } }),
				Transparency = Common.nseq({ { 0, 1 }, { 0.12, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.6, 0.9),
			}, { budget = budget })
		end
		Kit.flipBurst(
			center,
			"SmokeRoll",
			2,
			Arcane.smoke(el.Dark, {
				Speed = NumberRange.new(1, 3),
				Size = Common.nseq({ { 0, 1 }, { 1, 2.5 } }),
				Transparency = Common.nseq({ { 0, 0.45 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.5, 0.7),
			}),
			{ budget = budget }
		)
	end)
	TechniqueFx.flashVictims(data.victims, el, { budget = budget, dir = normal, size = 3, minGap = 0.25 })
	Common.sound("RainDrop", point)
	if data.i == (spell.Volley and spell.Volley.Count) then -- the last dart: a low shimmer over the whole fan
		task.delay(0.1, function()
			Arcane.ring(Mesh.up(point + normal * 0.1, normal), 1, r * 2.5, 0.4, el.Primary, { thick = 1, alpha = 0.3 })
		end)
		Common.shake(0.3, 0.2, point, 40)
	end
end

return Volley
