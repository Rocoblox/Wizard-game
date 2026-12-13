-- A burning crater left where a lobbed shell lands (Epic pilot 2026-12-10: Fire Mortar = Fire + Mortar). Not a Form
-- on its own: Forms/Lob calls Crater.start when the spell has a `Crater` option and the shell really landed (not
-- caught by a deflect wave). For Crater.Duration seconds, every Crater.TickEvery seconds anyone standing in it
-- (within Crater.Radius, feet in it; never the caster, never a knocked-down body) gets Crater.TickEffect again, so
-- walking through the crater keeps you burning (like Lava's pool, Forms/Pool.luau). The crater is only drawn
-- (client Fx/<spell id>.luau draws it from the "land" message); it isn't solid. Numbers: Config, PLACEHOLDER.
-- `point` may also be a function returning the centre each tick (nil = stop): a burning patch that moves with
-- something (Epic Fire Dome: the dome round the caster).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local StatusService = require(script.Parent.Parent.StatusService)

local Crater = {}

local function inside(point: Vector3, radius: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -2 and o.Y < 5.5
end

function Crater.start(ctx, point: Vector3 | () -> Vector3?)
	local c = ctx.spell.Crater
	task.spawn(function()
		local untilT = os.clock() + c.Duration
		while os.clock() < untilT do
			task.wait(c.TickEvery)
			local at: Vector3? = if typeof(point) == "function" then point() else point :: Vector3
			if not at then
				return
			end
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if
					vRoot
					and Targets.isAlive(victim)
					and not victim:GetAttribute("Burrowed")
					and not victim:GetAttribute("Ragdolled")
					and inside(at :: Vector3, c.Radius, vRoot.Position)
				then
					StatusService.apply(victim, c.TickEffect, ctx.caster)
				end
			end
		end
	end)
end

return Crater
