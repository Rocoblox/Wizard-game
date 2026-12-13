-- Fireball Dash look (Epic batch 15: an old Legendary recipe slot, now an ordinary Epic, W-062; Fire + Comet). "Fly
-- forward as a blazing fireball and explode where you land." Server: Forms/Dash Comet (copied from Earth Comet).
-- Look: the Comet in Fire colours with flames clinging to you (FireEpic.onBody); at the end a hot star, a splash of
-- molten fire (MoltenKit.splash) and burning bodies.

local Comet = require(script.Parent.Comet)
local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Kit = require(script.Parent.Kit)
local MoltenKit = require(script.Parent.MoltenKit)

local FireComet = {}
FireComet.OwnSteps = true

FireComet.charge = Comet.charge

function FireComet.cast(data)
	Comet.cast(data)
	local el, spell = Common.element(data.spell)
	FireEpic.onBody(data.caster, (spell.DashTime or 0.4) + 0.15, el, 1.3)
end

function FireComet.blast(data)
	Comet.blast(data)
	local el = Common.element(data.spell)
	local at: Vector3 = data.ground or data.point
	local n: Vector3 = data.normal or Vector3.yAxis
	local budget = Kit.budget.new(at, Kit.isMine(data.caster))
	Kit.starFlash(at + n, el.Primary, 7, 3, { core = el.Core })
	MoltenKit.splash(at, n, 1.4, el, budget)
	FireEpic.flash(data.victims, el)
	Common.shake(0.4, 0.3, at, 50)
end

FireComet.hit = FireEpic.hit

return FireComet
