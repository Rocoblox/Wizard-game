-- Form "Vortex" (Rare Technique Orb + Hook, cast in Arcane; Wizard Combo Spells §5: "an orb that pulls nearby
-- players into it"). After the charge a slow orb flies toward the aim (Speed, at most Range studs; it stops early on
-- a wall or a body). Where it stops it hangs for Duration seconds and pulls everyone within PullRadius toward its
-- middle (the Pull effect, StatusService.pull, at PullSpeed studs/s with a little Swirl); anyone inside CoreRadius takes Damage
-- every DamageEvery seconds. It ends quietly: the burst at the end belongs to Black Hole (Shadow + Light + Orb),
-- not to Vortex. A Block wave or a Dome in its way stops the orb (no pull); a Dome's owner is not pulled.
-- Every screen draws it from "SpellStep" (client Fx/Vortex.luau): "fire", "hold" (where it stopped), "end".
-- Option Carry (Epic Wind Vortex): anyone hit in the core is swept up and whirled round the orb ("carry" step).
-- Carry.ThrowEffect (Epic Void Vortex = Shadow Vortex): the effect given again when the carried body is thrown out
-- (Blind: swallowed by the void, then spat out still blinded).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Targets = require(Shared.Modules.Targets)
local CastPoint = require(Shared.Modules.CastPoint)
local CastCharge = require(script.Parent.Parent.CastCharge)
local Remotes = require(script.Parent.Parent.Remotes)
local HitService = require(script.Parent.Parent.HitService)
local DeflectService = require(script.Parent.Parent.DeflectService)
local StatusService = require(script.Parent.Parent.StatusService)
local WindCarry = require(script.Parent.WindCarry) -- option Carry (Epic Wind Vortex)
local Crater = require(script.Parent.Crater) -- option Crater (Epic Inferno Vortex: a pool of fire where it ends)
local Config = require(Shared.Config)

local Vortex = {}

local function hold(ctx, center: Vector3, send)
	local spell = ctx.spell
	send("hold", { point = center, time = spell.Duration, radius = spell.PullRadius, core = spell.CoreRadius })
	local t0 = os.clock()
	local nextDamage = 0
	local pulled: { [Model]: boolean } = {}
	while os.clock() - t0 < spell.Duration do
		task.wait(0.15)
		nextDamage -= 0.15
		local doDamage = nextDamage <= 0
		if doDamage then
			nextDamage = spell.DamageEvery
		end
		local left = spell.Duration - (os.clock() - t0)
		for _, victim in ipairs(Targets.all()) do
			local vRoot = victim ~= ctx.caster and Targets.root(victim)
			if vRoot and not victim:GetAttribute("Ragdolled") and not DeflectService.domeBlocks(victim, center) then
				local off = center - vRoot.Position
				local flatOff = Vector3.new(off.X, 0, off.Z)
				if flatOff.Magnitude <= spell.PullRadius and math.abs(off.Y) <= spell.PullRadius * 0.6 then
					-- the Pull effect (StatusService.pull, Wizard Combo Spells §2) toward the orb for the rest of its
					-- life, given once when they come into reach; it swirls a little round the orb (a whirlpool)
					if not pulled[victim] and left > 0.2 then
						pulled[victim] = true
						StatusService.pull(victim, center, {
							Time = left,
							Speed = spell.PullSpeed,
							StopAt = spell.CoreRadius * 0.5,
							Swirl = spell.Swirl,
						})
					end
					if doDamage and flatOff.Magnitude <= spell.CoreRadius then
						local outcome = HitService.hit(ctx.caster, victim, ctx.spellId, {
							from = center,
							dir = -flatOff,
							point = vRoot.Position,
							noKnock = true,
						})
						-- option Carry (Epic Wind Vortex; owner 2026-12-10: wind spells really carry people): caught in the core,
						-- they are swept up limp and whirled round the orb for the rest of its life, then thrown out
						-- (Forms/WindCarry.luau); the Knockback effect makes that throw harder (Effects.Knockback)
						if outcome == "hit" and spell.Carry and left > 0.4 then
							local c = table.clone(spell.Carry)
							c.Time = left
							if spell.Effect == "Knockback" then
								c.Throw *= Config.Spells.Effects.Knockback.Scale
								c.ThrowUp *= Config.Spells.Effects.Knockback.UpScale
							end
							if WindCarry.carry(victim, center, c) then
								send("carry", { victim = victim, point = center, time = left })
								if c.ThrowEffect then
									task.delay(left, function()
										if victim.Parent then
											StatusService.apply(victim, c.ThrowEffect, ctx.caster, nil, true)
										end
									end)
								end
							end
						end
					end
				end
			end
		end
	end
	send("end", { point = center })
	if spell.Crater then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = Targets.all()
		local g = workspace:Raycast(center, Vector3.new(0, -30, 0), params)
		Crater.start(ctx, if g then g.Position else center - Vector3.new(0, 3, 0))
	end
end

function Vortex.cast(ctx)
	if not CastCharge.wait(ctx) then
		return -- hit while charging: cancelled (W-037)
	end
	local spell = ctx.spell
	if not Targets.isAlive(ctx.caster) then
		return
	end
	local origin = CastPoint.origin(ctx.root, ctx.aim, ctx.spellId)
	local toAim = ctx.aim - origin
	local dir = if toAim.Magnitude > 1 then toAim.Unit else ctx.root.CFrame.LookVector
	local dist = math.min(math.max(toAim.Magnitude, 4), spell.Range)
	local function send(phase: string, extra)
		local data = { fx = "Vortex", step = phase, caster = ctx.caster, spell = ctx.spellId, seq = ctx.seq }
		for k, v in pairs(extra) do
			data[k] = v
		end
		Remotes.SpellFx:FireAllClients("SpellStep", data)
	end
	send("fire", { origin = origin, dir = dir, speed = spell.Speed, dist = dist })

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.caster }
	local pos = origin
	local traveled = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(spell.Speed * dt, dist - traveled)
		local blocker, at = DeflectService.catch(ctx.caster, pos, pos + dir * step)
		if blocker and at then
			conn:Disconnect()
			DeflectService.deflected(blocker, at, origin, ctx.spellId)
			send("end", { point = at, blocked = true })
			return
		end
		local result = workspace:Spherecast(pos, spell.HitRadius, dir * step, params)
		if result then
			conn:Disconnect()
			task.spawn(hold, ctx, result.Position + result.Normal * spell.HitRadius, send)
			return
		end
		pos += dir * step
		traveled += step
		if traveled >= dist - 1e-3 then
			conn:Disconnect()
			task.spawn(hold, ctx, pos, send)
		end
	end)
end

return Vortex
