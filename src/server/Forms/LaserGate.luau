-- Laser Gate (Rare Technique Beam + Wall, cast in Arcane; Wizard Combo Spells §5: "a gate of beams that hurts anyone
-- walking through"). A Wall (Forms/Wall.luau) with Solid = false and the option Gate = { Damage, Every, Depth,
-- Push, Up }: Wall.cast hands the standing gate to LaserGate.run. Like every wall it advances first (W-039) and
-- crashes at the end (W-040: its beams snap forward); this file adds the beams' bite while it stands:
-- anyone inside the gate (its width and height, Depth studs either side of its plane) is hit for Gate.Damage, at most
-- once every Gate.Every seconds, and pushed back out of it to the side they are on. Spells fly through it.
-- Every screen draws each bite from "SpellStep" (client Fx/LaserGate.luau, step "zap"); the gate itself is drawn from
-- "WallUp" / "WallCrash" (client Fx/Wall.luau Own -> Fx/LaserGate.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)

local LaserGate = {}

function LaserGate.run(ctx, part: BasePart, size: Vector3)
	local g = ctx.spell.Gate
	local knock = { Push = g.Push, Up = g.Up, Ragdoll = 0, Tumble = "Blast", PushTime = 0.15 }
	local last: { [Model]: number } = {}
	task.spawn(function()
		while part.Parent do
			local cf = part.CFrame
			for _, victim in ipairs(Targets.all()) do
				local vRoot = victim ~= ctx.caster and Targets.root(victim)
				if vRoot and os.clock() - (last[victim] or -99) >= g.Every then
					local p = cf:PointToObjectSpace(vRoot.Position)
					if
						math.abs(p.X) <= size.X / 2 + 0.5
						and math.abs(p.Y) <= size.Y / 2 + 2.5
						and math.abs(p.Z) <= size.Z / 2 + g.Depth
					then
						last[victim] = os.clock()
						-- (the gate faces -Z: in front of it is p.Z < 0) pushed back out to their own side
						local away = cf.LookVector * (if p.Z < 0 then 1 else -1)
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = vRoot.Position - away * 3,
							dir = away,
							damage = g.Damage,
							knock = knock,
							point = vRoot.Position,
						})
						if outcome == "hit" then
							Remotes.SpellFx:FireAllClients("SpellStep", {
								fx = "LaserGate",
								step = "zap",
								caster = ctx.caster,
								spell = ctx.spellId,
								seq = ctx.seq,
								victim = victim,
								point = vRoot.Position,
								gate = cf,
								size = size,
							})
						end
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

return LaserGate
