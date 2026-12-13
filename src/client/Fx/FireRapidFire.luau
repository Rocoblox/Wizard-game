-- Fireball Barrage look (Epic batch 2, Fire + Rapid Fire = Beam + Fire + Strike; Source "BothHands", pose
-- "RapidFire"). "Fire a quick stream of small fireballs from both hands, then one big fireball." Server: Forms/Bolt
-- with Burst + Burst.Finisher (the last bolt is big: BoltFire carries big = true). Effect: Burn. Shape word: STREAM.
-- Each small bolt is the approved Fireball (Fx/Fireball.luau) flying, with a light fire pop where it lands; the big
-- last one is drawn half again as large and lands with the full Fireball blast.

local Fireball = require(script.Parent.Fireball)
local Kit = require(script.Parent.Kit)

local FireRapidFire = {}
FireRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

FireRapidFire.charge = Fireball.charge
FireRapidFire.muzzle = Fireball.muzzle
FireRapidFire.step = Fireball.step
FireRapidFire.stop = Fireball.stop
FireRapidFire.late = Fireball.late

function FireRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	local core = Fireball.make(origin, dir, el, data)
	if data and data.big then
		core:SetAttribute("Big", true)
		for _, p in ipairs(core:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Size *= 1.6
			end
		end
		core.Size *= 1.6
	end
	return core
end

function FireRapidFire.impact(data, el, entry)
	local big = entry and entry.core and entry.core:GetAttribute("Big")
	if big or data.fizzle then
		Fireball.impact(data, el, entry)
		return
	end
	Kit.impact(data.point, {
		el = el,
		normal = data.normal,
		size = 0.45,
		sparks = 10,
		embers = 4,
		smoke = false,
		ring = false,
		victim = data.victim,
		sound = "BoltImpact",
	})
end

return FireRapidFire
