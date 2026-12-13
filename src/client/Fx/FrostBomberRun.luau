-- Ice Bomb Run look (Epic batch 6, Frost + Bomber Run = Dash + Frost + Rain; Source "Feet", pose "BomberRun").
-- "Dash forward while ice bombs fall behind you. Each one smashes and leaves a small patch of ice that slows."
-- Server: Forms/Dash + Bombs + option Crater. Look: the Bomber Run in frost colours with frost mist streaming off
-- the body; each bomb lands in a small ice burst and leaves a frozen patch.

local Common = require(script.Parent.Common)
local BomberRun = require(script.Parent.BomberRun)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)

local FrostBomberRun = {}
FrostBomberRun.OwnSteps = true -- Fx/Dash routes cast here; the bombs come by SpellStep "drop"

FrostBomberRun.charge = BomberRun.charge

function FrostBomberRun.cast(data)
	BomberRun.cast(data)
	local el, spell = Common.element(data.spell)
	FrostEpic.onBody(data.caster, (spell.DashTime or 0.5) + 0.15, el, 1)
end

function FrostBomberRun.drop(data)
	BomberRun.drop(data)
	local el, spell = Common.element(data.spell)
	local point: Vector3 = data.point
	task.delay(data.fall or 0.35, function()
		FrostEpic.burst(point, Vector3.yAxis, el, 0.6, Kit.budget.new(point, Kit.isMine(data.caster)))
		if spell.Crater then
			FrostEpic.patch(point, el, spell.Crater)
		end
		FrostEpic.flash(data.victims, el)
	end)
end

FrostBomberRun.hit = FrostEpic.hit

return FrostBomberRun
