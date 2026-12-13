-- Form "ChoirBlades": Legendary A6 Choir of Blades (Angel, a ring of feather-swords, multi-target lock-on). Vault:
-- Wizard Legendary Abilities.md "Batch 2", W-070. The server decides every hit; clients draw (client
-- Fx/ChoirOfBlades.luau).
--
-- Timeline after G (numbers in Config, PLACEHOLDER):
--   charge   WindUp s: the caster rises (Rise studs, drawn on their own computer); feather-swords form in a ring
--            behind them
--   mark     MarkTime s: up to MaxTargets bodies within Reach that the caster can see (nearest first) get a blade
--            mark over the head on every screen
--   launch   one blade flies at each marked body (FlightTime s, curving after them). A body out of sight at the
--            launch (behind a wall) or out of Reach + SLACK: the blade strikes where the sight line ends instead.
--   strike   each blade that flew at a body hits it: Damage, knocked back (Knockback).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local HitService = require(script.Parent.Parent.HitService)
local Kit = require(script.Parent.TechniqueKit)

local ChoirBlades = {}

local SLACK = 10 -- studs past Reach a marked body may have run and still be chased

local function sight(from: Vector3, to: Vector3, params: RaycastParams): RaycastResult?
	return workspace:Raycast(from, to - from, params)
end

function ChoirBlades.cast(ctx)
	local s = ctx.spell
	if not CastCharge.wait(ctx) then
		return
	end
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local root: BasePart = ctx.root
	local params = Kit.params()
	local eye = function()
		return root.Position + Vector3.new(0, 1.5, 0)
	end

	-- the marks: nearest first
	local found = {}
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local d = (vRoot.Position - root.Position).Magnitude
			if d <= s.Reach and not sight(eye(), vRoot.Position, params) then
				table.insert(found, { victim = victim, d = d })
			end
		end
	end
	table.sort(found, function(x, y)
		return x.d < y.d
	end)
	local marked: { Model } = {}
	for i = 1, math.min(#found, s.MaxTargets) do
		table.insert(marked, found[i].victim)
	end
	Kit.send("ChoirOfBlades", "mark", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (not a hit: ArenaBreak skips it)
		targets = marked,
		count = #marked,
		markTime = s.MarkTime,
		reach = s.Reach,
		startAt = workspace:GetServerTimeNow(),
	})
	task.wait(s.MarkTime)
	if not root.Parent or not Targets.isAlive(ctx.caster) then
		return
	end

	-- the launch: a blade at each marked body still in sight; the others strike what blocks the way
	local blades = {}
	for i, victim in ipairs(marked) do
		local vRoot = Targets.isAlive(victim) and Targets.root(victim)
		local blade = { index = i, victim = victim }
		if vRoot then
			local from = eye()
			local blocked = sight(from, vRoot.Position, params)
			if blocked then
				blade.wall = blocked.Position
			elseif (vRoot.Position - root.Position).Magnitude > s.Reach + SLACK then
				blade.wall = vRoot.Position -- (out of reach: the blade falls where they stood)
			else
				blade.to = vRoot.Position
			end
		else
			blade.wall = root.Position + Kit.flat(root.CFrame.LookVector) * 12
		end
		table.insert(blades, blade)
	end
	Kit.send("ChoirOfBlades", "launch", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true,
		start = eye(),
		blades = blades,
		flight = s.FlightTime,
	})
	task.wait(s.FlightTime)

	-- the strikes (the blades are already flying: they land even if the caster fell)
	local hits = {}
	for _, blade in ipairs(blades) do
		if blade.to then
			local victim = blade.victim
			local vRoot = Targets.isAlive(victim) and Targets.root(victim)
			if vRoot then
				local dir = Kit.flat(vRoot.Position - root.Position)
				local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = vRoot.Position - (if dir == Vector3.zero then Vector3.zAxis else dir) * 2,
					dir = dir,
					point = vRoot.Position,
				})
				if outcome == "hit" then
					table.insert(hits, victim)
				end
			end
		end
	end
	Kit.send("ChoirOfBlades", "strike", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		warning = true, -- (single bodies: nothing to break)
		victims = hits,
	})
end

return ChoirBlades
