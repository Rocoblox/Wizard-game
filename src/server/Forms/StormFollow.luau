-- Bolt option "Follow" (Epic wave 4: Storm Bolt = Bolt + Lightning + Wind, "Fast, dodgeable projectile, made of
-- Storm. Effect: Shock, Knockback."). Not a Form of its own: Forms/Bolt.luau hands a bolt that really struck a body
-- here.
--
-- In plain words: Storm's own behaviour ("a thundercloud that follows the target and strikes", Wizard Combo Spells §4
-- row 14, Forms/Storm.luau) carried into the Bolt's shape. Where the bolt strikes a body, a small thundercloud boils
-- up Follow.Height studs over that body and drifts after it for Follow.Duration seconds at Follow.FollowSpeed studs/s
-- (slower than running, so it can be outrun). Follow.FirstStrike seconds after the hit, then every Follow.StrikeEvery
-- seconds, lightning comes down out of it onto the ground under it: everyone within Follow.StrikeRadius of that spot
-- (never the caster; downed or domed bodies are shielded in HitService) takes Follow.Damage, a shove (Follow.Knock)
-- and the spell's effects (Knockback, Shock) through HitService. Every screen draws it from SpellStep steps "form",
-- "move", "strike" and "fade" (client Fx/<spell id>.luau), keyed by the cast number (id).
-- Config: Follow = { Height, Duration, FollowSpeed, FirstStrike, StrikeEvery, StrikeRadius, Damage, Knock }. All
-- PLACEHOLDER.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local RareHit = require(script.Parent.RareHit)

local StormFollow = {}

local function groundUnder(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else pos - Vector3.new(0, 3, 0)
end

function StormFollow.start(ctx, victim: Model)
	local f = ctx.spell.Follow
	local root = f and Targets.root(victim)
	if not root then
		return
	end
	local id = ctx.seq
	local ground = groundUnder(root.Position)
	local function send(step: string, data)
		data.spell = ctx.spellId
		data.fx = ctx.spellId
		data.step = step
		data.caster = ctx.caster
		data.id = id
		Remotes.SpellFx:FireAllClients("SpellStep", data)
	end
	send("form", {
		cloud = ground + Vector3.new(0, f.Height, 0),
		target = victim,
		duration = f.Duration,
		radius = f.StrikeRadius,
		first = f.FirstStrike,
		every = f.StrikeEvery,
	})

	local t0 = os.clock()
	local last = t0
	local nextStrike = f.FirstStrike
	local nextMove = 0
	while os.clock() - t0 < f.Duration do
		task.wait(0.05)
		local now = os.clock()
		local dt = now - last
		last = now
		-- drift after the body (flat), at most FollowSpeed studs/s
		local vRoot = Targets.isAlive(victim) and Targets.root(victim)
		if vRoot then
			local want = groundUnder(vRoot.Position)
			local off = Vector3.new(want.X - ground.X, 0, want.Z - ground.Z)
			if off.Magnitude > 0.05 then
				ground = Vector3.new(ground.X, want.Y, ground.Z)
					+ off.Unit * math.min(off.Magnitude, f.FollowSpeed * dt)
			end
		end
		if now - t0 >= nextStrike then
			nextStrike += f.StrikeEvery
			local hits = {}
			for _, v in ipairs(RareHit.inside(ctx, ground, f.StrikeRadius, 3, 9, Targets)) do
				local outcome = RareHit.hit(ctx, v.model, {
					from = ground,
					dir = if v.flat.Magnitude > 0.2 then v.flat else Vector3.xAxis,
					point = v.root.Position,
					damage = f.Damage,
					knock = f.Knock,
				})
				table.insert(hits, { victim = v.model, outcome = outcome })
			end
			send("strike", {
				point = ground,
				cloud = ground + Vector3.new(0, f.Height, 0),
				radius = f.StrikeRadius,
				hits = hits,
			})
		elseif now - t0 >= nextMove then
			nextMove = now - t0 + 0.2
			-- keep every screen's cloud where the server has it (5 times a second; drawn smoothed)
			send("move", { cloud = ground + Vector3.new(0, f.Height, 0) })
		end
	end
	send("fade", {})
end

return StormFollow
