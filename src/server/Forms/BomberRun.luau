-- Bomber Run (Rare Technique, Rain + Dash, cast in Arcane; Wizard Combo Spells section 5 row 27: "Dash forward
-- while bolts rain down behind you"). The dash is the Dash Form (Forms/Dash.luau moves the body exactly like
-- Arcane Dash: the player's own computer for players, the server for dummies); its Config option `Bombs` hands the
-- rest to BomberRun.run instead of the dash's own path hits (the body itself doesn't hit, the bolts do):
-- every Bombs.Every seconds while it dashes, a bolt is called down Bombs.Behind studs behind the caster (left and
-- right of the path in turn, up to Bombs.Spread studs out) and lands Bombs.Fall seconds later, hitting everyone
-- within Bombs.Radius of where it lands (Damage each; one body is hit by at most Bombs.MaxHitsEach bolts).
-- Every screen draws each bolt from "SpellStep" (fx "BomberRun", step "drop"). Numbers: Config Spells.List.BomberRun.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Crater = require(script.Parent.Crater)
local BomberRun = {}

local function groundAt(p: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local r = workspace:Raycast(p + Vector3.new(0, 6, 0), Vector3.new(0, -40, 0), params)
	return r and r.Position
end

function BomberRun.run(ctx, dir: Vector3)
	local spell = ctx.spell
	local b = spell.Bombs
	local root: BasePart = ctx.root
	local side = Vector3.new(0, 1, 0):Cross(dir).Unit
	local rng = Random.new()
	local hits: { [Model]: number } = {}
	local t0 = os.clock()
	for i = 1, b.Drops do
		local gap = (i - 1) * b.Every + b.Delay - (os.clock() - t0)
		if gap > 0 then
			task.wait(gap)
		end
		if not root.Parent or not Targets.isAlive(ctx.caster) then
			return
		end
		local sway = (if i % 2 == 0 then 1 else -1) * rng:NextNumber(0.25, 1) * b.Spread
		local above = root.Position - dir * b.Behind + side * sway
		local at = groundAt(above) or (above - Vector3.new(0, 3, 0))
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = "BomberRun",
			step = "drop",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			i = i,
			count = b.Drops,
			point = at,
			dir = dir,
			fall = b.Fall,
		})
		task.delay(b.Fall, function()
			if spell.Crater then -- (Epic Firebomb Run: each bomb leaves a small fire)
				Crater.start(ctx, at)
			end
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and (hits[victim] or 0) < b.MaxHitsEach then
					local o = vRoot.Position - at
					if Vector3.new(o.X, 0, o.Z).Magnitude <= b.Radius and o.Y > -2 and o.Y < 7 then
						hits[victim] = (hits[victim] or 0) + 1
						HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = at + Vector3.new(0, 10, 0) - dir * 4,
							dir = Vector3.new(o.X, 0, o.Z) + dir * 2,
							point = vRoot.Position,
						})
					end
				end
			end
		end)
	end
end

return BomberRun
