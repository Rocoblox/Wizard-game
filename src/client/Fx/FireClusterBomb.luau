-- Cluster Fireball look (Epic batch 3, Fire + Cluster Bomb = Fire + Orb + Strike; Source "RightHand", pose
-- "ClusterBomb"). "Throw a big fireball that bursts into a ring of small fireballs flying outward." Server:
-- Forms/Bolt with Explode + Cluster. Effect: Burn. Shape word: BURST.
-- The big fireball is the approved Fireball (charge, flight, blast); the small ones it bursts into (SpellStep
-- "shots") are little fireballs with flame tails (FireEpic.shotMaker), each popping in a small fire burst
-- ("shotEnd").

local Common = require(script.Parent.Common)
local FireEpic = require(script.Parent.FireEpic)
local Fireball = require(script.Parent.Fireball)
local TechniqueFx = require(script.Parent.TechniqueFx)

local FireClusterBomb = {}
FireClusterBomb.OwnSteps = true

FireClusterBomb.charge = Fireball.charge
FireClusterBomb.muzzle = Fireball.muzzle
FireClusterBomb.make = Fireball.make
FireClusterBomb.step = Fireball.step
FireClusterBomb.stop = Fireball.stop
FireClusterBomb.late = Fireball.late
FireClusterBomb.impact = Fireball.impact

function FireClusterBomb.shots(data)
	local el, spell = Common.element(data.spell)
	local c = spell.Cluster
	TechniqueFx.flyShots(data, { speed = c.Speed, range = c.Range, radius = 0.45, make = FireEpic.shotMaker(el, 0.5) })
end

function FireClusterBomb.shotEnd(data)
	local el = Common.element(data.spell)
	TechniqueFx.endShot(data, el.Primary:Lerp(el.Secondary, 0.25))
end

FireClusterBomb.hit = FireEpic.hit

return FireClusterBomb
