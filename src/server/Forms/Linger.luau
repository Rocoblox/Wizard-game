-- Bolt option "Linger" (Epic pilot: Steam Orb = Fire + Frost + Orb). Steam's own behaviour ("a hot cloud that hides
-- players inside and burns a little", Wizard Combo Spells §4) carried into the Orb: where the orb bursts, a cloud of
-- scalding steam stays for Linger.Duration seconds. Everyone inside it (never the caster, never a knocked-down
-- body) gets Linger.Effect again every Linger.Every seconds. No damage of its own: the burst did that. The client
-- draws the cloud from the same Config numbers when it sees the burst (Fx/SteamOrb.luau, the white fog for whoever
-- stands inside comes from Fx/Steam.luau).
-- Config: Linger = { Radius, Height, Duration, Every, Effect }

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local StatusService = require(script.Parent.Parent.StatusService)

local Linger = {}

local function inside(point: Vector3, radius: number, height: number, pos: Vector3): boolean
	local o = pos - point
	return Vector3.new(o.X, 0, o.Z).Magnitude <= radius and o.Y > -3 and o.Y < height
end

-- point: where the orb burst (the cloud sits on the ground under it)
function Linger.start(ctx, point: Vector3)
	local l = ctx.spell.Linger
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = Targets.all()
	local ground = workspace:Raycast(point + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), params)
	local base = if ground then ground.Position else point
	local untilT = os.clock() + l.Duration
	while os.clock() < untilT do
		task.wait(l.Every)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if
				vRoot
				and Targets.isAlive(victim)
				and not victim:GetAttribute("Ragdolled")
				and inside(base, l.Radius, l.Height, vRoot.Position)
			then
				StatusService.apply(victim, l.Effect, ctx.caster)
			end
		end
	end
end

return Linger
