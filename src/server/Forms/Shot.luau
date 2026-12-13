-- A small server-flown bolt with its own numbers (Phase E, Rare Techniques). Not a Form on its own: the Turret
-- (Forms/Turret.luau) and Cluster Bomb's burst (Forms/Cluster.luau) fire these. The server flies it and decides
-- what it hits (a fat ray every frame, like Forms/Bolt); every screen draws it from the start message its caller
-- sends ("SpellStep" step "shots": tag, from, dir) and ends it on "shotEnd" (sent here).
--
-- o: Speed, Range, HitRadius (studs), Damage, Knock (a Knockback table), hits (optional table victim -> count,
--    shared by every shot of one cast) and MaxHitsEach (with hits: most shots of the cast that can hit one body).
--    onHit (optional function(victim)): called after a real hit (Epic Lightning Cluster Bomb chains from it).

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)

local Shot = {}

function Shot.fly(ctx, from: Vector3, dir: Vector3, o, tag: number)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.caster }
	local pos = from
	local traveled = 0
	local conn
	local function finish(point: Vector3, normal: Vector3, victim: Model?, outcome: string?)
		conn:Disconnect()
		Remotes.SpellFx:FireAllClients("SpellStep", {
			fx = ctx.spellId,
			step = "shotEnd",
			caster = ctx.caster,
			spell = ctx.spellId,
			seq = ctx.seq,
			tag = tag,
			point = point,
			normal = normal,
			victim = victim,
			outcome = outcome,
		})
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(o.Speed * dt, o.Range - traveled)
		local blocker, at = DeflectService.catch(ctx.caster, pos, pos + dir * step)
		if blocker and at then
			DeflectService.deflected(blocker, at, from, ctx.spellId)
			finish(at, -dir, blocker, "blocked")
			return
		end
		local result = workspace:Spherecast(pos, o.HitRadius, dir * step, params)
		if result then
			local victim = Targets.fromPart(result.Instance)
			local outcome
			if victim then
				local count = o.hits and (o.hits[victim] or 0) or 0
				if not o.hits or count < (o.MaxHitsEach or math.huge) then
					outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
						from = pos,
						dir = dir,
						point = result.Position,
						damage = o.Damage,
						knock = o.Knock,
					})
					if outcome == "hit" and o.hits then
						o.hits[victim] = count + 1
					end
					if outcome == "hit" and o.onHit then
						task.spawn(o.onHit, victim) -- (Epic Lightning Cluster Bomb: the bolt's lightning jumps on)
					end
				end
			end
			finish(result.Position, result.Normal, victim, outcome)
			return
		end
		pos += dir * step
		traveled += step
		if traveled >= o.Range - 1e-3 then
			finish(pos, -dir, nil, "fizzle")
		end
	end)
end

return Shot
