-- Form "Storm" (Storm = Lightning + Wind, a Rare Reaction cast alone; Wizard Combo Spells §4 row 14):
-- "A thundercloud that follows the target and strikes". Effect: Shock, Knockback.
--
-- In plain words: after the charge, a thundercloud forms over the body nearest the aim (within SnapRadius of the
-- aim and Range of the caster). For Duration seconds it drifts after that body at FollowSpeed studs/s, and every
-- StrikeEvery seconds lightning comes down out of it onto the ground under it: everyone within StrikeRadius of
-- that spot takes Damage, is pushed away hard (Knockback) and Shocked. If nobody is near the aim, the cloud forms
-- over the aimed spot and stays there. Every screen draws the cloud and each strike (SpellFx "SpellStep",
-- client Fx/Storm.luau); the server decides every hit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local Pillar = require(script.Parent.Pillar)
local RareHit = require(script.Parent.RareHit)

local Storm = {}

local function groundUnder(pos: Vector3, ignore: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else pos - Vector3.new(0, 3, 0)
end

local function bodies(): { Instance }
	local list = {}
	for _, t in ipairs(Targets.all()) do
		table.insert(list, t)
	end
	return list
end

function Storm.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	local origin: Vector3 = ctx.origin
	-- the target: the body nearest the aim (like Zap), else the aimed spot
	local target: Model? = nil
	local bestDist = spell.SnapRadius
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and Targets.root(victim)
		if vRoot and (vRoot.Position - origin).Magnitude <= spell.Range + 2 then
			local d = (vRoot.Position - ctx.aim).Magnitude
			if d < bestDist then
				target, bestDist = victim, d
			end
		end
	end
	local ground = if target
		then groundUnder((Targets.root(target) :: BasePart).Position, bodies())
		else Pillar.spot(ctx)
	local cloud = ground + Vector3.new(0, spell.Height, 0)
	Remotes.SpellFx:FireAllClients("SpellStep", {
		spell = ctx.spellId,
		fx = ctx.spellId,
		step = "form",
		caster = ctx.caster,
		from = origin,
		cloud = cloud,
		target = target,
		duration = spell.Duration,
		followSpeed = spell.FollowSpeed,
		height = spell.Height,
		strikeRadius = spell.StrikeRadius,
	})

	local t0 = os.clock()
	local nextStrike = spell.FirstStrike
	local last = os.clock()
	local nextMove = 0
	while os.clock() - t0 < spell.Duration do
		task.wait(0.05)
		local now = os.clock()
		local dt = now - last
		last = now
		-- drift after the target (flat), at most FollowSpeed studs/s
		local tRoot = target and Targets.isAlive(target) and Targets.root(target)
		if tRoot then
			local want = groundUnder(tRoot.Position, bodies())
			local off = Vector3.new(want.X - ground.X, 0, want.Z - ground.Z)
			local step = math.min(off.Magnitude, spell.FollowSpeed * dt)
			if off.Magnitude > 0.05 then
				ground = Vector3.new(ground.X, want.Y, ground.Z) + off.Unit * step
			end
		end
		if now - t0 >= nextStrike then
			nextStrike += spell.StrikeEvery
			local hit = {}
			for _, v in ipairs(RareHit.inside(ctx, ground, spell.StrikeRadius, 3, 9, Targets)) do
				local outcome = RareHit.hit(ctx, v.model, {
					from = ground,
					dir = if v.flat.Magnitude > 0.2 then v.flat else (v.root.Position - origin),
					point = v.root.Position,
				})
				table.insert(hit, { victim = v.model, outcome = outcome })
			end
			Remotes.SpellFx:FireAllClients("SpellStep", {
				spell = ctx.spellId,
				fx = ctx.spellId,
				step = "strike",
				caster = ctx.caster,
				point = ground,
				cloud = ground + Vector3.new(0, spell.Height, 0),
				radius = spell.StrikeRadius,
				hits = hit,
			})
		elseif now - t0 >= nextMove then
			nextMove = now - t0 + 0.2
			-- keep every screen's cloud where the server has it (5 times a second; drawn smoothed)
			Remotes.SpellFx:FireAllClients("SpellStep", {
				spell = ctx.spellId,
				fx = ctx.spellId,
				step = "move",
				caster = ctx.caster,
				cloud = ground + Vector3.new(0, spell.Height, 0),
			})
		end
	end
	Remotes.SpellFx:FireAllClients(
		"SpellStep",
		{ spell = ctx.spellId, fx = ctx.spellId, step = "fade", caster = ctx.caster }
	)
end

return Storm
