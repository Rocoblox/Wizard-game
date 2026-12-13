-- Flame Cage look (Epic batch 4, Fire + Cage = Fire + Rain + Wall; Source "RightHand", pose "Cage"). "Walls of fire
-- drop from the sky around your target and trap them. Anyone inside keeps burning." Server: Forms/Cage + option
-- Chill (Burn again every second inside). Look: the Cage in fire colours; when the walls land each one bursts into
-- a sheet of rolling flame for as long as it stands, the floor inside burns, and the crash throws up a fire burst.

local Cage = require(script.Parent.Cage)
local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)

local FireCage = {}
FireCage.OwnSteps = true

local cages: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FireCage.charge = Cage.charge

function FireCage.cast(data)
	Cage.cast(data)
	local el = Common.element(data.spell)
	local base: CFrame = data.base
	local half: number = data.half
	local h: number = data.height
	local landAt = (data.warning or 0.8) + (data.fall or 0.3)
	local duration: number = data.duration or 3
	local lod = Kit.budget.lod(base.Position, Kit.isMine(data.caster))
	local holders: { BasePart } = {}
	local fx: { ParticleEmitter } = {}
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		for _, p in ipairs(holders) do
			Common.cleanup(p, 1)
		end
	end
	cages[key(data)] = stop
	task.delay(landAt, function()
		if done then
			return
		end
		for k = 0, 3 do
			local turn = base * CFrame.Angles(0, k * math.pi / 2, 0)
			local cf = turn * CFrame.new(0, 0.3, -half)
			local p = Common.part({ Size = Vector3.new(half * 2, 0.4, 1.2), CFrame = cf, Transparency = 1 })
			table.insert(holders, p)
			table.insert(
				fx,
				Common.emitter(
					p,
					Flame.fire({
						Color = Common.seq(el.Core, el.Secondary, el.Primary),
						Shape = Enum.ParticleEmitterShape.Box,
						Rate = 30 * lod + 10,
						EmissionDirection = Enum.NormalId.Top,
						Speed = NumberRange.new(h * 1.1, h * 1.5),
						Drag = 1.5,
						Size = Common.nseq({ { 0, 2.6 }, { 0.6, 2.2 }, { 1, 0.6 } }),
						Lifetime = NumberRange.new(0.45, 0.65),
						LightEmission = 0.5,
					})
				)
			)
			table.insert(fx, Common.emitter(p, FR.embers(el, { Rate = 6 * lod, Speed = NumberRange.new(4, 9) })))
		end
		FireEpic.patch(base.Position, el, { Radius = half, Duration = duration })
		Common.sound("FlameCast", base.Position)
		task.delay(duration + 0.5, stop)
	end)
end

function FireCage.crash(data)
	Cage.crash(data)
	local stop = cages[key(data)]
	cages[key(data)] = nil
	if stop then
		stop()
	end
	local el = Common.element(data.spell)
	local at: Vector3? = data.base and data.base.Position or data.point
	if at then
		task.delay(data.fall or 0.3, function()
			Kit.flipBurst(at + Vector3.new(0, 2, 0), "FireBurstHD", 3, FR.burst({}), {})
			Kit.starFlash(at + Vector3.new(0, 2, 0), el.Secondary, 7, 3)
		end)
	end
end

FireCage.hit = FireEpic.hit

return FireCage
