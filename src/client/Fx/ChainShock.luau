-- Chain Shock look (Rare, Lightning + Water: "lightning that jumps between nearby players", Wizard Combo Spells §4
-- row 16; Shock, chains). Server: Forms/Chain.luau (SpellFx "SpellStep" fx "ChainShock": strike, then one "jump"
-- per link). Phase C/E look rules; Chain Shock's colours: Config Elements.ChainShock (aqua current, pale spray,
-- white core, deep-water dark). The fighter reel's two-colour language, with water instead of gold: white-hot
-- channel, aqua rim, the spray of water every bolt drags along.
--
-- In plain words, phase by phase:
--   charge   (pose "ChainShock": the right palm held up and back, fingers spread, the left arm out for balance) a
--            ball of charged water forms on the palm: droplets are drawn in and orbit it, current crawls up the arm
--            and snaps off the fingers (Shock.palm), aqua highlights.
--   strike   instant: an aqua-rimmed forked channel from the palm to the first body (or the ground), re-striking
--            and thinning; a star at the palm and at the body; the water bursts off the body (splash flipbook,
--            droplet meshes), the body flashes aqua with current over it. On the ground: a burn and a puddle.
--   jump     each jump (server, ~0.12 s apart): the same channel, a little thinner each time, from the last body
--            to the next, with a spray of droplets along it and a splash on the new body. You can follow the
--            lightning hopping body to body.
--
-- The chaining Shock is reusable: ChainShock.link(a, b, el, opts) draws one link for any spell (a later
-- Thunderstorm, or Soaked's "next Lightning hit chains") and ChainShock.body(victim, el, opts) the struck body.
--
-- Interface: ChainShock.charge(data, windUp) (Fx/Charge.luau OWN), ChainShock.strike / jump (SpellStep).

local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Shock = require(script.Parent.Shock)
local Water = require(script.Parent.Water)

local ChainShock = {}

local function randomUnit(): Vector3
	return Shock.randomUnit()
end

-- ===== charge: a ball of charged water on the palm =====

function ChainShock.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local h = Shock.palm(char, data.spell, windUp, { scale = 0.9 })
	if not h then
		return nil
	end
	local t0 = os.clock()
	local done = false
	local nextDrop = 0
	Kit.every(function(_dt, t)
		if done or not char.Parent then
			return false
		end
		local p = Common.castPoint(char, data.spell)
		if not p then
			return true
		end
		local k = math.clamp((os.clock() - t0) / math.max(windUp, 0.05), 0, 1)
		if t >= nextDrop then
			nextDrop = t + 0.045
			-- droplets drawn in to the palm, aqua-white
			local out = randomUnit()
			Mesh.water("Blob", {
				cf = CFrame.new(p + out * (1.4 - k * 0.5)),
				scale = 0.06 + math.random() * 0.05,
				vel = -out * 7,
				time = 0.18,
				hold = 0.6,
				alpha = { 0.15, 1 },
			}, el)
		end
		return true
	end)
	local inner = h.stop
	function h.stop(cancelled: boolean)
		if done then
			return
		end
		done = true
		inner(cancelled)
		if cancelled then
			local p = Common.castPoint(char, data.spell)
			if p then
				Water.drops(p, 8, el, { Speed = NumberRange.new(2, 6) })
			end
		end
	end
	return h
end

-- ===== the reusable pieces: one link, one struck body =====

-- One link of chained lightning from a to b: white-hot channel with an aqua rim (thinner for later links),
-- droplets sprayed along it, a star at b. opts: width (fork width, default 0.8), time (0.24), budget.
function ChainShock.link(a: Vector3, b: Vector3, el, opts: any?)
	local o = opts or {}
	local w = o.width or 0.8
	local pts = Shock.channel(a, b, {
		width = w,
		time = o.time or 0.24,
		every = 0.055,
		sheath = 1.2 * w / 0.8,
		afterglow = 0.25,
		rim = el.Primary,
		seg = 4,
		jit = 0.18,
	})
	Kit.starFlash(b, el.Primary, 4 * w / 0.8 + 1, 2, { pop = false })
	Shock.spark(b, 1.8 * w / 0.8, 2, el.Primary)
	-- spray: droplets flung off the channel's corners
	local lod = if o.budget then o.budget.lod else Kit.budget.lod(b)
	if lod >= 0.5 then
		for i = 2, #pts - 1 do
			Water.dropMeshes(pts[i], 1, el, (pts[i] - a).Unit, 10, 0.16)
		end
	end
	Kit.sparks(b, 12, {
		el = el,
		dir = (b - a).Unit,
		spread = 50,
		speed = { 20, 45 },
		life = { 0.1, 0.22 },
		budget = o.budget,
		lod = lod,
	})
	return pts
end

-- A body struck by the chain: aqua overlay (once), current over it, the water bursting off it.
function ChainShock.body(victim: Model?, el, opts: any?)
	if not victim then
		return
	end
	local o = opts or {}
	Shock.hit(victim, el, { color = el.Primary, star = false })
	local torso = Shock.torsoOf(victim)
	if not torso then
		return
	end
	local c = torso.Position
	Water.splash(c - Vector3.new(0, 1, 0), 2, el, { Size = Common.nseq({ { 0, 2.2 }, { 1, 3.2 } }) }, o.budget)
	Water.drops(c, 10, el, { Speed = NumberRange.new(6, 14) }, o.budget)
	Water.dropMeshes(c, if (o.budget and o.budget.lod or 1) >= 0.5 then 4 else 2, el, Vector3.yAxis, 18)
end

-- ===== strike: palm to the first body (or the ground) =====

function ChainShock.strike(data)
	local caster: Model = data.caster
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local from: Vector3 = Common.castPoint(caster, data.spell) or data.from
	local budget = Kit.budget.new(point, Kit.isMine(caster, data.victim))
	Kit.starFlash(from, el.Primary, 4, 2)
	Common.sound("ZapStrike", from)
	local victimHit = data.victim and data.outcome == "hit"
	local to = point
	if victimHit then
		local torso = Shock.torsoOf(data.victim)
		if torso then
			to = torso.Position
		end
	end
	ChainShock.link(from, to, el, { width = 0.9, time = 0.28, budget = budget })
	Kit.floorLight(to, el.Light, 12, 1.6, 0.35, { budget = budget })
	if victimHit then
		ChainShock.body(data.victim, el, { budget = budget })
		Common.sound("HitBody", to)
	elseif not data.victim then
		-- the ground: a burn, a splash and a puddle left steaming
		task.delay(0.035, function()
			Shock.splash(point + normal * 0.6, 4, budget)
		end)
		Water.splash(point + normal * 0.8, 3, el, nil, budget)
		Water.puddle(point, normal, 3.5, el, 2.5)
		Shock.burn(point, normal, 3, el)
		Shock.ring(point, normal, 0.4, 4, 0.25, { rim = el.Primary, dark = el.Dark })
	end
end

-- ===== jump: one body to the next =====

function ChainShock.jump(data)
	local el = Common.element(data.spell)
	local n: number = data.n or 1
	local a: Vector3 = data.from
	local b: Vector3 = data.to
	local fromTorso = data.fromBody and Shock.torsoOf(data.fromBody)
	if fromTorso then
		a = fromTorso.Position
	end
	local toTorso = data.victim and Shock.torsoOf(data.victim)
	if toTorso then
		b = toTorso.Position
	end
	if not a or not b then
		return
	end
	local budget = Kit.budget.new(b, Kit.isMine(data.caster, data.victim))
	ChainShock.link(a, b, el, { width = math.max(0.8 - 0.12 * n, 0.4), time = 0.22, budget = budget })
	Common.sound("ZapStrike", b)
	if data.outcome == "hit" then
		ChainShock.body(data.victim, el, { budget = budget })
	end
end

return ChainShock
