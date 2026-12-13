-- Bolt option "Splatter" (Epic pilot: Mud Hook = Earth + Hook + Water). Mud's own behaviour ("a sticky mud splash
-- that slows heavily", Wizard Combo Spells §4) carried into the Hook: when the mud claw catches someone it bursts in a
-- splash of mud. Everyone else within Splatter.Radius studs of the caught body (never the caster) is splattered:
-- Splatter.Damage, a small shove away from the caught body, and the spell's effects (Slow, Soaked) through
-- HitService. Only the caught body is pulled (Bolt Pull). The client draws the splash from the hook's BoltEnd
-- (Fx/MudHook.luau).
-- Config: Splatter = { Radius, Damage, Push, Up }

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local HitService = require(script.Parent.Parent.HitService)

local Splatter = {}

function Splatter.burst(ctx, caught: Model, point: Vector3)
	local s = ctx.spell.Splatter
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	for _, victim in ipairs(Targets.all()) do
		local vRoot = victim ~= ctx.caster and victim ~= caught and Targets.root(victim)
		if vRoot then
			local offset = vRoot.Position - point
			if offset.Magnitude <= s.Radius and not workspace:Raycast(point, offset, params) then
				local dir = Vector3.new(offset.X, 0, offset.Z)
				HitService.hit(ctx.caster, victim, ctx.spellId, {
					from = point,
					dir = if dir.Magnitude > 0.1 then dir else Vector3.xAxis,
					point = vRoot.Position,
					damage = s.Damage,
					knock = { Push = s.Push, Up = s.Up, Ragdoll = 0, Tumble = "Blast", PushTime = 0.12 },
				})
			end
		end
	end
end

return Splatter
