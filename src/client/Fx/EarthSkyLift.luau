-- Rising Rock look (Epic batch 8, Earth + Sky Lift = Earth + Hook + Rain; Source "RightHand", pose "SkyLift"). "A
-- huge rock bursts up under your target and carries them high into the air." Server: Forms/SkyLift. Look: the Sky
-- Lift's warning and haul in Earth colours; on the grab a rock burst, a cluster of big stone spikes punching up
-- under the victim and a boulder rising with them; it all sinks back when they drop.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)
local SkyLift = require(script.Parent.SkyLift)

local EarthSkyLift = {}
EarthSkyLift.OwnSteps = true

EarthSkyLift.charge = SkyLift.charge
EarthSkyLift.cast = SkyLift.cast

function EarthSkyLift.grab(data)
	SkyLift.grab(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local top: Vector3 = data.top or (point + Vector3.new(0, 14, 0))
	local liftT: number = data.lift or 0.45
	local hold: number = data.hold or 0.5
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	local g = Earth.ground(point + Vector3.new(0, 2, 0), 10)
	local feet: Vector3 = if g then g.position else point
	EarthEpic.burst(feet, Vector3.yAxis, el, 1.1, budget)
	EarthEpic.spikes(feet, Vector3.yAxis, Vector3.zAxis, 5, 1.5, el, budget, liftT + hold)
	-- the rock that carries them: rises under the body to just below where it is held
	local size = 5
	local mat, col = Earth.rockLook(g)
	local rock = Mesh.clone("Boulder", { Size = Vector3.one * size, Material = mat, Color = col })
		or Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Material = mat, Color = col })
	rock.CastShadow = true
	local spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	rock.CFrame = CFrame.new(feet - Vector3.new(0, size * 0.5, 0)) * spin
	Common.tween(rock, liftT, { CFrame = CFrame.new(top - Vector3.new(0, 3 + size * 0.5, 0)) * spin })
	task.delay(liftT + hold, function()
		Common.tween(rock, 0.35, { Transparency = 1 })
		Earth.debris(rock.Position, Vector3.yAxis, 5, { budget = budget })
		Common.cleanup(rock, 0.5)
	end)
	for _, v in ipairs(data.victims or {}) do
		EarthEpic.onBody(v, liftT + hold + 0.3, el, 1)
	end
end

EarthSkyLift.hit = EarthEpic.hit

return EarthSkyLift
