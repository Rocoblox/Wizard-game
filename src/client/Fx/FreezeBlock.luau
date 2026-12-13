-- Freeze look (Rare reaction Frost + Water, Wizard Combo Spells §4 row 11: "the target is frozen solid in a block of
-- ice"; effect Freeze). The spell's id is "Freeze" (SpellBook), but Fx/Freeze.luau is the Freeze STATUS look, so this
-- module is FreezeBlock (routed by Fx/Zap.luau ZapOwn and Charge.luau OWN; pose "FreezeBlock"). The ice on the
-- frozen body itself is the status look (Fx/Freeze.luau, W-041: natural jagged ice, never a cube), which the server's
-- Status message draws; this module adds the spell around it. Source "BothHands". Server: the Zap Form.
-- Colours: Elements.Freeze (freezing water blue, pale ice, deep water).
--
--   charge  a ball of water gathers between both palms (Water.orb: glass skin, white churning heart, spray sucked
--           in); in the last half of the charge frost needles crystallise round it and it stiffens.
--   release frame one: a white star between the hands and a burst of spray; a lash of freezing water cracks from
--           the hands to the target at full length (white core, blue rim, drops flung off it) and, right behind it,
--           the water freezes into a line of ice shards along the path, from the hands out.
--   hit     the water crashes over the body (splash crown, spray) and flash-freezes: a 3-frame white star, frost
--           mist, a ring of ice spires leaning in round the feet and a shell of tall crystals closing round the
--           body (Blender IceShell) for as long as the freeze lasts, frost on the ground; the body flashes deep
--           ice blue. When the freeze ends the shell and spires heat up and pop one by one.
--   miss    the water splashes on the ground and freezes into a small cluster of shards on a frosted puddle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local Water = require(script.Parent.Water)
local Targets = require(ReplicatedStorage:WaitForChild("Shared").Modules.Targets)

local FreezeBlock = {}

local WHITE = Color3.new(1, 1, 1)
-- the hit overlay: a deep saturated ice blue (a pale fill reads as a white ghost: review 2026-12-10)
local OVERLAY = Color3.fromRGB(55, 140, 255)

local function hands(char: Model, spellId: string): Vector3?
	local rh = char:FindFirstChild("RightHand") :: BasePart?
	local lh = char:FindFirstChild("LeftHand") :: BasePart?
	if rh and lh and rh:IsA("BasePart") and lh:IsA("BasePart") then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local fwd = if root then root.CFrame.LookVector else Vector3.zero
		return rh.Position:Lerp(lh.Position, 0.5) + fwd * 0.7
	end
	return Common.castPoint(char, spellId)
end

-- ===== charge =====

function FreezeBlock.charge(data, windUp: number)
	local char: Model = data.caster
	local el = Common.element(data.spell)
	local orb = Water.orb(data, windUp, {
		point = function(ch: Model): Vector3?
			return hands(ch, data.spell)
		end,
		r0 = 0.25,
		r1 = 1.25,
		wet = 0,
		leap = false,
	})
	if not orb then
		return nil
	end
	-- frost needles crystallising round the ball in the second half
	local needles = {}
	local t0 = os.clock()
	local done = false
	local formed = false
	Kit.every(function(_dt, t)
		if done or Common.cancelledSince(char, t0) then
			return false
		end
		local p = hands(char, data.spell)
		if not p then
			return true
		end
		if not formed and t >= windUp * 0.5 then
			formed = true
			Kit.starFlash(p, el.Secondary, 1.6, 2, { pop = false, streak = false })
			for i = 1, 6 do
				local out = Frost.outDir(Vector3.new(0.2, 1, 0.1).Unit, i / 6 * math.pi * 2)
				out = (out + Vector3.new(0, (i % 2) * 0.5 - 0.25, 0)).Unit
				local c = Frost.crystal("CrystalShardC", Mesh.along(p + out * 0.45, out, i), 0.75, 0.9)
				if c then
					Frost.grow(c, { settle = 0.8 })
					table.insert(needles, { c = c, out = out })
				end
			end
			Common.sound("ShardCast", p)
		end
		for _, n in ipairs(needles) do
			if n.c.part.Parent then
				n.c.setBase(Mesh.along(p + n.out * 0.45, n.out, 0))
			end
		end
		return true
	end)
	return {
		stop = function(cancelled: boolean)
			if done then
				return
			end
			done = true
			orb.stop(cancelled)
			local parts = {}
			for _, n in ipairs(needles) do
				table.insert(parts, n.c.part)
			end
			if cancelled then
				Kit.removeInOrder(parts, 0.03, "ice", { el = el, color = Frost.ICE, core = Frost.EDGE })
			else
				for _, p in ipairs(parts) do
					p:Destroy()
				end
			end
		end,
	}
end

-- ===== the lash =====

-- the freezing water lash from a to b: full length on frame one, a white core in a blue rim, then it thins out
local function lash(a: Vector3, b: Vector3, el)
	local holder = Common.part({ Size = Vector3.one * 0.2, Transparency = 1, CFrame = CFrame.new(a) })
	Common.cleanup(holder, 0.6)
	local a0 = Instance.new("Attachment")
	a0.Parent = holder
	local a1 = Instance.new("Attachment")
	a1.Parent = holder
	a1.WorldPosition = b
	local beams = Kit.beam(a0, a1, {
		el = el,
		core = WHITE,
		color = el.Primary,
		width = 0.45,
		halo = 3,
		alpha = 0.05,
		segments = 12,
		curve0 = (math.random() - 0.5) * 2,
		curve1 = (math.random() - 0.5) * 2,
	})
	task.delay(0.08, function()
		Kit.fade(beams, 0.22)
	end)
	-- drops flung off along it
	local d = b - a
	local n = math.clamp(math.floor(d.Magnitude / 5), 2, 7)
	for i = 1, n do
		local p = a:Lerp(b, i / (n + 1))
		Water.drops(p, 3, el, { Speed = NumberRange.new(6, 12), SpreadAngle = Vector2.new(70, 70) })
	end
end

-- the ice that freezes along the path right behind the lash, from the hands out: shards alternating sides
local function iceTrail(a: Vector3, b: Vector3, el, budget)
	local d = b - a
	local len = d.Magnitude
	if len < 3 then
		return
	end
	local dir = d / len
	local side = dir:Cross(Vector3.yAxis)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
	local up = side:Cross(dir).Unit
	local n = math.clamp(math.floor(len / 2.4), 3, 14)
	local made = {}
	local race = 0.12
	for i = 1, n do
		task.delay(race * (i - 1) / n, function()
			local p = a + dir * (len * (i - 0.5) / n)
			local a2 = (i % 4) / 4 * math.pi * 2 + math.random() * 0.6
			local out = (side * math.cos(a2) + up * math.sin(a2)).Unit
			local c = Frost.crystal(
				"CrystalShardC",
				Mesh.along(p - out * 0.2, (out + dir * 0.5).Unit, i),
				0.9 + math.random() * 0.5,
				1.1
			)
			if c then
				Frost.grow(c)
				table.insert(made, c)
			end
		end)
	end
	task.delay(race + 0.35, function()
		Frost.popInOrder(made, 0.02, el, budget, 0.1)
	end)
end

-- ===== strike =====

-- data: caster, spell, from, point, normal, victim, outcome
function FreezeBlock.strike(data)
	local el = Common.element(data.spell)
	local caster: Model? = data.caster
	local from: Vector3 = (caster and hands(caster, data.spell)) or data.from
	local point: Vector3 = data.point
	local normal: Vector3 = data.normal or Vector3.yAxis
	local victim: Model? = data.victim
	local hit = victim ~= nil and data.outcome == "hit"
	local mine = Kit.isMine(caster, victim)
	local budget = Kit.budget.new(point, mine)
	local aim = point - from
	aim = if aim.Magnitude > 1e-3 then aim.Unit else Vector3.zAxis

	-- the release at the hands
	Kit.starFlash(from, el.Primary, 4.5, 2, { pop = false })
	Water.splash(
		from,
		2,
		el,
		{ Size = Common.nseq({ { 0, 1.2 }, { 1, 2 } }), EmissionDirection = Enum.NormalId.Front },
		budget
	)
	Common.sound("SplashCast", from)

	-- the lash, and the ice freezing along it
	lash(from, point, el)
	iceTrail(from + aim * 1.2, point - aim * 1.5, el, budget)

	task.delay(0.05, function()
		if hit and victim then
			FreezeBlock.encase(victim, el, mine)
		else
			-- a miss (or a blocked / shielded hit): the water splashes on what it struck and freezes there
			local g = Kit.findGround(point + normal * 0.5, Vector3.yAxis, 6)
			local gp = if g then g.position else point
			local gn = if g then g.normal else Vector3.yAxis
			Kit.starFlash(point, el.Secondary, 6, 2)
			Water.crown(gp, gn, 3.5, el, { time = 0.4 })
			Water.splash(gp + gn * 1, 3, el, nil, budget)
			Kit.groundMark("frost", gp, gn, 5, { el = el, life = 2.2 })
			local shards = {}
			for i = 1, 5 do
				local out = Frost.outDir(gn, i / 5 * math.pi * 2 + math.random() * 0.4)
				local c = Frost.crystal(
					if i == 1 then "CrystalSpireB" else "CrystalShardC",
					Mesh.along(gp + out * (if i == 1 then 0 else 0.9) - gn * 0.2, (gn * 1.4 + out).Unit, i),
					if i == 1 then 2.2 else 1.4 + math.random() * 0.4,
					1.1
				)
				if c then
					Frost.grow(c)
					table.insert(shards, c)
				end
			end
			Common.sound("ShardImpact", gp)
			task.delay(1.3, function()
				Frost.popInOrder(shards, 0.03, el, Kit.budget.new(gp, mine))
			end)
		end
	end)
end

-- The body flash-freezes: the water crashes over it, then a shell of crystals and a ring of spires close round it
-- for the freeze's time (Config Effects.Freeze.Time), then pop.
function FreezeBlock.encase(victim: Model, el, mine: boolean)
	local vr = Targets.root(victim)
	if not vr then
		return
	end
	local budget = Kit.budget.new(vr.Position, mine)
	local feet, gn = Frost.groundUnder(vr.Position, victim, 8)
	local time: number = (Common.Config.Spells.Effects.Freeze and Common.Config.Spells.Effects.Freeze.Time) or 1.5

	-- the water crashes over the body
	Kit.hitOverlay(victim, OVERLAY, 0.5)
	Kit.starFlash(vr.Position, WHITE, 8, 3)
	Water.crown(feet, gn, 5, el, { time = 0.35, tall = 1.3 })
	Water.splash(vr.Position, 3, el, { Size = Common.nseq({ { 0, 3 }, { 1, 5 } }) }, budget)
	Kit.floorLight(feet, el.Light, 12, 1.8, 0.5, { budget = budget })
	Common.sound("ShardImpact", vr.Position)
	Common.shake(0.25, 0.2, vr.Position, 35)

	-- 2 frames later it flash-freezes: mist, frost on the ground, the spires and the shell
	Kit.afterFrames(2, function()
		Frost.groundFlash(feet, gn, 6)
		Frost.puff(vr.Position, 4, 2, budget)
		Kit.groundMark("frost", feet, gn, 8, { el = el, life = time + 1.5 })
		local pieces = {}
		local shell = Frost.crystal("IceShell", Mesh.up(feet - gn * 0.3, gn, math.random() * 6.28), 6, 1.05)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2 + math.random() * 0.3
			local out = Frost.outDir(gn, a)
			local base = feet + out * (2 + math.random() * 0.6) - gn * 0.3
			local dir = (gn * 1.6 - out * 0.6).Unit -- leaning in toward the body
			local c = Frost.crystal(
				if i % 2 == 0 then "CrystalSpireB" else "CrystalShardC",
				Mesh.along(base, dir, a),
				2.2 + math.random() * 1.4,
				if i % 2 == 0 then 0.8 else 1.4
			)
			if c then
				Frost.grow(c)
				table.insert(pieces, c)
			end
		end
		if shell then
			Frost.grow(shell, { lavender = false })
			table.insert(pieces, shell) -- the shell pops last
		end
		local _, att = Common.anchor(Mesh.up(feet + gn * 1.2, gn), 2)
		Frost.chips(att, budget:take("particles", 16), {
			EmissionDirection = Enum.NormalId.Top,
			SpreadAngle = Vector2.new(80, 80),
		})
		Frost.streaks(vr.Position, 10, { spread = 180, budget = budget })
		-- the end of the freeze: heat up and pop one by one
		task.delay(math.max(time - 0.15, 0.2), function()
			Frost.popInOrder(pieces, 0.03, el, Kit.budget.new(feet, mine))
			Common.sound("WallBreak", feet)
		end)
		task.delay(time + 3, function()
			for _, c in ipairs(pieces) do
				if c.part.Parent then
					c.part:Destroy()
				end
			end
		end)
	end)
end

return FreezeBlock
