-- Form "Zap" (Lightning alone): after a split-second wind-up, lightning strikes instantly from the raised hand.
-- It hits whoever stands nearest the aim point (within SnapRadius of it, within Range of the caster, with
-- a clear line), or the ground/wall at the aim point if nobody is there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Zap = {}

local function params(ignore: { Instance }): RaycastParams
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = ignore
	return p
end

function Zap.cast(ctx)
	local spell = ctx.spell
	Remotes.SpellFx:FireAllClients("ZapCharge", { caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq })
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	if not Targets.isAlive(ctx.caster) or ctx.caster:GetAttribute("Ragdolled") then
		return
	end
	local origin: Vector3 = ctx.origin
	-- the aim, no further than Range
	local aim: Vector3 = ctx.aim
	if (aim - origin).Magnitude > spell.Range then
		aim = origin + (aim - origin).Unit * spell.Range
	end

	-- the target nearest the aim point
	local best, bestDist = nil, math.huge
	for _, victim in ipairs(Targets.all()) do
		if victim ~= ctx.caster then
			local vRoot = Targets.root(victim)
			local d = (vRoot.Position - aim).Magnitude
			if
				d <= spell.SnapRadius
				and d < bestDist
				and (vRoot.Position - origin).Magnitude <= spell.Range + 2
				and not workspace:Raycast(origin, vRoot.Position - origin, params({ ctx.caster, victim }))
			then
				best, bestDist = victim, d
			end
		end
	end

	local point, normal
	local outcome
	if best then
		local vRoot = Targets.root(best)
		point = vRoot.Position
		normal = (origin - point).Unit
		outcome = HitService.hit(ctx.caster, best, ctx.spellId, {
			from = origin,
			dir = point - origin,
			point = point,
		})
	else
		-- nobody there: strike whatever is on the line to the aim (the ground, a wall)
		local dir = aim - origin
		local hit = workspace:Raycast(origin, dir.Unit * (dir.Magnitude + 3), params({ ctx.caster }))
		point = if hit then hit.Position else aim
		normal = if hit then hit.Normal else Vector3.yAxis
		local hitBody = hit and Targets.fromPart(hit.Instance)
		if hitBody then
			best = hitBody
			outcome = HitService.hit(ctx.caster, hitBody, ctx.spellId, { from = origin, dir = dir, point = point })
		end
	end
	Remotes.SpellFx:FireAllClients("ZapStrike", {
		caster = ctx.caster,
		spell = ctx.spellId,
		from = origin,
		point = point,
		normal = normal,
		victim = best,
		outcome = outcome,
	})
end

return Zap
