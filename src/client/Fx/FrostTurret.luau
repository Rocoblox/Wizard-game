-- Ice Tower look (Epic batch 5, Frost + Turret = Frost + Strike + Wall; Source "Ground", pose "Turret"). "Raise a
-- tower of ice that shoots icicles at nearby enemies, then shatters, hitting anyone close." Server: Forms/Turret +
-- option Collapse. Look: the Turret in frost colours, its dark column sheathed in a tall ice crystal, frost on the
-- ground round its foot and mist sinking off the eye; the shots are spinning icicles (FrostEpic.shotMaker); at the
-- end the crystal shatters in an ice burst.

local Common = require(script.Parent.Common)
local Frost = require(script.Parent.Frost)
local FrostEpic = require(script.Parent.FrostEpic)
local Kit = require(script.Parent.Kit)
local TechniqueFx = require(script.Parent.TechniqueFx)
local Turret = require(script.Parent.Turret)

local FrostTurret = {}
FrostTurret.OwnSteps = true

local towers: { [string]: () -> () } = {}
local function key(data): string
	return tostring(data.caster) .. ":" .. tostring(data.seq)
end

FrostTurret.charge = Turret.charge

function FrostTurret.up(data)
	Turret.up(data)
	local el, spell = Common.element(data.spell)
	local base: Vector3 = data.base
	local normal: Vector3 = data.normal or Vector3.yAxis
	local life = (data.duration or spell.Duration) + 0.5
	local h = spell.Turret.Height
	local budget = Kit.budget.new(base, Kit.isMine(data.caster))
	FrostEpic.patch(base, el, { Radius = 3.5, Duration = life })
	local c = Frost.crystal("CrystalSpireB", CFrame.lookAt(base, base + Vector3.new(1, 0, 0), normal), h + 0.6, 1.9)
	if c then
		Frost.grow(c)
	end
	local eye = Common.part({ Size = Vector3.one * 0.4, Transparency = 1, CFrame = CFrame.new(base + normal * h) })
	local mist = Common.emitter(
		eye,
		Frost.mist({
			Rate = 10 * budget.lod + 3,
			Speed = NumberRange.new(0.3, 1),
			Acceleration = Vector3.new(0, -2, 0),
			Size = Common.nseq({ { 0, 0.8 }, { 1, 2.2 } }),
			Lifetime = NumberRange.new(0.6, 0.9),
		})
	)
	local done = false
	towers[key(data)] = function()
		if done then
			return
		end
		done = true
		mist.Enabled = false
		Common.cleanup(eye, 1)
		if c then
			Frost.popInOrder({ c }, 0, el, budget)
		end
	end
	task.delay(life + 1, function()
		local stop = towers[key(data)]
		if stop then
			towers[key(data)] = nil
			stop()
		end
	end)
end

function FrostTurret.down(data)
	Turret.down(data)
	local stop = towers[key(data)]
	towers[key(data)] = nil
	if stop then
		stop()
	end
	local el = Common.element(data.spell)
	local base: Vector3? = data.base
	if base then
		FrostEpic.burst(base, Vector3.yAxis, el, 1.1, Kit.budget.new(base, Kit.isMine(data.caster)))
	end
	FrostEpic.flash(data.victims, el)
end

function FrostTurret.shots(data)
	local el, spell = Common.element(data.spell)
	local t = spell.Turret
	if type(data.list) == "table" and data.list[1] then
		Kit.starFlash(data.list[1].from, Frost.EDGE, 2.5, 2, { pop = false })
	end
	TechniqueFx.flyShots(
		data,
		{ speed = t.Speed, range = t.Range + 6, radius = 0.45, make = FrostEpic.shotMaker(el, 0.5) }
	)
end

function FrostTurret.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Primary)
end

FrostTurret.hit = FrostEpic.hit

return FrostTurret
