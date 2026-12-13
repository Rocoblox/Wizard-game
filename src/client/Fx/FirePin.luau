-- Fire Wall Slam look (Epic batch 4, Fire + Pin = Fire + Hook + Wall; Source "RightHand", pose "Pin"). "Hook your
-- target with fire and slam them into a wall of flames. The ground there keeps burning." Server: the Hook bolt with
-- Pull + option Pin (Forms/Pin) + option Crater (a burning patch where they crumple). Look: the Pin in fire colours
-- (the hook on its chain, the slab), the slab wrapped in a sheet of rolling flame while it stands; the slam bursts in
-- fire and leaves a burning patch at the wall's foot.

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Flame = require(script.Parent.Flame)
local FR = require(script.Parent.FireReactions)
local Kit = require(script.Parent.Kit)
local Pin = require(script.Parent.Pin)

local FirePin = {}
FirePin.OwnSteps = true

local walls: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FirePin.charge = Pin.charge

function FirePin.wall(data)
	Pin.wall(data)
	local el = Common.element(data.spell)
	local cf: CFrame = data.cframe
	local size: Vector3 = data.size
	local lod = Kit.budget.lod(cf.Position, Kit.isMine(data.caster))
	local foot = Common.part({
		Size = Vector3.new(size.X, 0.4, size.Z + 0.6),
		CFrame = cf * CFrame.new(0, -size.Y / 2 + 0.3, 0),
		Transparency = 1,
	})
	local fx = {
		Common.emitter(
			foot,
			Flame.fire({
				Color = Common.seq(el.Core, el.Secondary, el.Primary),
				Shape = Enum.ParticleEmitterShape.Box,
				Rate = 30 * lod + 10,
				EmissionDirection = Enum.NormalId.Top,
				Speed = NumberRange.new(size.Y * 1.1, size.Y * 1.4),
				Drag = 1.5,
				Size = Common.nseq({ { 0, 2.4 }, { 0.6, 2 }, { 1, 0.5 } }),
				Lifetime = NumberRange.new(0.4, 0.6),
				LightEmission = 0.5,
			})
		),
		Common.emitter(foot, FR.embers(el, { Rate = 6 * lod, Speed = NumberRange.new(4, 9) })),
	}
	local done = false
	local function stop()
		if done then
			return
		end
		done = true
		for _, e in ipairs(fx) do
			e.Enabled = false
		end
		Common.cleanup(foot, 1)
	end
	walls[key(data)] = stop
	task.delay((data.life or 1.6) + 0.3, stop)
	Common.sound("FlameCast", cf.Position)
end

function FirePin.slam(data)
	Pin.slam(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	Kit.flipBurst(point, "FireBurstHD", 2, FR.burst({}), {})
	if data.outcome == "hit" then
		FR.overlay(data.victim, el.Primary:Lerp(el.Secondary, 0.25))
	end
	local cf: CFrame? = data.cframe
	if cf and spell and spell.Crater then
		FireEpic.patch(cf.Position + cf.LookVector * 2, el, spell.Crater)
	end
end

function FirePin.shatter(data)
	Pin.shatter(data)
	local stop = walls[key(data)]
	walls[key(data)] = nil
	if stop then
		stop()
	end
end

FirePin.hit = FireEpic.hit

return FirePin
