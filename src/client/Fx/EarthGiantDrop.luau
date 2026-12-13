-- Falling Boulder look (Epic batch 7, Earth + Giant Drop = Earth + Orb + Rain; Source "BothHands", pose
-- "GiantDrop"). "Drop a giant boulder from the sky. It smashes where it lands and throws everyone near into the
-- air." Server: Forms/GiantDrop. Look: the Giant Drop's warning and fall in Earth colours; the landing is the
-- Giant Drop blast plus a huge boulder half-buried where it smashed (sinks after a moment), a big rock burst, a
-- ring of stone spikes and a hard shake.

local Common = require(script.Parent.Common)
local Earth = require(script.Parent.Earth)
local EarthEpic = require(script.Parent.EarthEpic)
local GiantDrop = require(script.Parent.GiantDrop)
local Kit = require(script.Parent.Kit)
local Mesh = require(script.Parent.Mesh)

local EarthGiantDrop = {}
EarthGiantDrop.OwnSteps = true

EarthGiantDrop.charge = GiantDrop.charge
EarthGiantDrop.warn = GiantDrop.warn

function EarthGiantDrop.impact(data)
	GiantDrop.impact(data)
	local el = Common.element(data.spell)
	local point: Vector3 = data.point
	local up: Vector3 = data.normal or Vector3.yAxis
	local radius: number = data.radius or 14
	local budget = Kit.budget.new(point, Kit.isMine(data.caster))
	EarthEpic.burst(point, up, el, radius / 7, budget)
	EarthEpic.spikes(point, up, Vector3.zAxis, 8, 1.6, el, budget, 1.4)
	local size = radius * 0.55
	local mat, col = Earth.rockLook(nil)
	local rock = Mesh.clone("Boulder", { Size = Vector3.one * size, Material = mat, Color = col })
		or Common.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Material = mat, Color = col })
	rock.CastShadow = true
	local rest = CFrame.new(point + up * size * 0.25) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	rock.CFrame = rest + up * size * 1.6
	Common.tween(rock, 0.06, { CFrame = rest })
	Earth.sink(rock, 1.6, 0.8, size)
	Common.shake(0.9, 0.5, point, 80)
	EarthEpic.flash(data.victims, el)
end

EarthGiantDrop.hit = EarthEpic.hit

return EarthGiantDrop
