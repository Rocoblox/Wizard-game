-- Bolt option "Whiteout" (Epic wave 3: Blizzard Hook = Frost + Hook + Wind, "Grabs a target and pulls them to you,
-- made of Blizzard. Effect: Strong Slow."). Not a Form of its own: Forms/Bolt.luau hands a hook that really caught a
-- body here.
--
-- In plain words: Blizzard's own behaviour ("a snowstorm area that slows heavily", Wizard Combo Spells §4) carried
-- into the Hook: the caught body is wrapped in its own small snowstorm for Whiteout.Time seconds. The storm goes
-- where the body goes: it gives that body Strong Slow again every Whiteout.Every seconds, and anyone else who comes
-- within Whiteout.Radius studs of it (never the caster) is slowed too. No damage of its own. Downed or domed bodies
-- get nothing (StatusService.apply). Every screen draws the storm from the hook's BoltEnd (Fx/BlizzardHook.luau),
-- from the same Config numbers.
-- Config: Whiteout = { Time, Every, Radius }, all PLACEHOLDER.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local StatusService = require(script.Parent.Parent.StatusService)

local Whiteout = {}

function Whiteout.wrap(ctx, caught: Model)
	local w = ctx.spell.Whiteout
	local effect = ctx.spell.Effect
	local untilT = os.clock() + w.Time
	while os.clock() < untilT do
		task.wait(w.Every)
		local cRoot = Targets.root(caught)
		if not cRoot or not Targets.isAlive(caught) then
			return
		end
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if
				vRoot
				and Targets.isAlive(victim)
				and (victim == caught or (vRoot.Position - cRoot.Position).Magnitude <= w.Radius)
			then
				StatusService.apply(victim, effect, ctx.caster)
			end
		end
	end
end

return Whiteout
