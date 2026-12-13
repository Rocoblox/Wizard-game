-- Form "Punch" (W-054): Strike alone, on left click. After a very short wind-up the fist snaps forward; the
-- nearest body in front of the caster (within Range and the ConeAngle) is hit and knocked down (W-055).
-- Nobody there: the swing still shows, nothing is hit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local Punch = {}

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zero
end

function Punch.cast(ctx)
	local spell = ctx.spell
	if not CastCharge.wait(ctx) then
		return -- hit while drawing the fist back: cancelled (W-037)
	end
	local caster, root = ctx.caster, ctx.root
	if not root or not Targets.isAlive(caster) or caster:GetAttribute("Ragdolled") then
		return
	end
	local facing = flat(ctx.aim - root.Position)
	if facing == Vector3.zero then
		facing = flat(root.CFrame.LookVector)
	end
	local cosHalf = math.cos(math.rad(spell.ConeAngle / 2))

	local best, bestDist = nil, math.huge
	for _, victim in ipairs(Targets.all()) do
		if victim ~= caster then
			local vRoot = Targets.root(victim)
			local to = vRoot.Position - root.Position
			local d = to.Magnitude
			if d <= spell.Range and d < bestDist and math.abs(to.Y) < 5 and flat(to):Dot(facing) >= cosHalf then
				best, bestDist = victim, d
			end
		end
	end

	local point = root.Position + facing * 3
	local outcome
	if best then
		local vRoot = Targets.root(best)
		point = vRoot.Position - facing * 0.8
		outcome = HitService.hit(caster, best, ctx.spellId, { from = root.Position, dir = facing, point = point })
	end
	Remotes.SpellFx:FireAllClients("PunchHit", {
		caster = caster,
		spell = ctx.spellId,
		point = point,
		dir = facing,
		landed = outcome == "hit",
		outcome = outcome,
	})
end

return Punch
