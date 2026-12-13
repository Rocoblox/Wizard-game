-- Wall crash option "Spill" (Epic pilot 2026-12-10: Lava Wall = Earth + Fire + Wall, "Wall that stops spells and
-- players, made of Lava. Effect: Strong Burn."). Not a Form of its own: Forms/Wall.luau's crash hands a wall with
-- Crash.Spill here.
--
-- In plain words: Lava's own behaviour (a lava pool that burns anyone standing in it) carried into the Wall's shape.
-- When the wall crashes forward (W-040 / W-046: the instant it stops sliding), the molten rock it was made of
-- splashes over the strip of ground it fell on (the crash zone: the wall's width, Crash.Reach studs out in front)
-- and lies there as a lava spill for Spill.Time seconds. Anyone standing in it (never the caster, never a downed
-- body) gets Spill.Effect (Strong Burn) again every Spill.Every seconds, like Lava's pool. No extra damage of its
-- own: the burn is the damage. Every screen draws it from the wall's "WallCrash" (client Fx/LavaWall.luau).
-- Numbers: Config Spells (Crash.Spill = { Time, Every, Effect }), all PLACEHOLDER.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local StatusService = require(script.Parent.Parent.StatusService)

local MoltenSpill = {}

-- cf / size: the wall's last frame and size (as Wall.crash has them). Waits for the fall itself.
function MoltenSpill.run(ctx, cf: CFrame, size: Vector3)
	local c = ctx.spell.Crash
	local s = c.Spill
	local reach = c.Reach or size.Y
	task.wait(c.Fall or 0.35)
	-- the strip it fell on: centre on the ground in front of where it stood (same as client WallMove.zone)
	local zone = cf * CFrame.new(0, -size.Y / 2, -(size.Z / 2 + reach / 2))
	local halfW, halfL = size.X / 2 + 0.5, reach / 2 + 0.5
	local last: { [Model]: number } = {}
	local t0 = os.clock()
	while os.clock() - t0 < s.Time do
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and not victim:GetAttribute("Ragdolled") and os.clock() - (last[victim] or -99) >= s.Every then
				local p = zone:PointToObjectSpace(vRoot.Position)
				if math.abs(p.X) <= halfW and math.abs(p.Z) <= halfL and p.Y > -2 and p.Y < 7 then
					last[victim] = os.clock()
					StatusService.apply(victim, s.Effect, ctx.caster)
				end
			end
		end
		task.wait(0.2)
	end
end

return MoltenSpill
