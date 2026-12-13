-- Icicle Barrage look (Epic batch 4, Frost + Rapid Fire = Beam + Frost + Strike; Source "BothHands", pose
-- "RapidFire"). "Fire a quick stream of icicles from both hands, then one big icicle." Server: Forms/Bolt with
-- Burst + Burst.Finisher (the last bolt carries big = true). Look: each small icicle is the approved Ice Shards shard
-- (Fx/IceShards.luau); the big last one is the approved Ice Spear (Fx/IceSpear.luau) with its full impact.

local IceShards = require(script.Parent.IceShards)
local IceSpear = require(script.Parent.IceSpear)

local FrostRapidFire = {}
FrostRapidFire.OwnSteps = true -- Fx/init, Fx/Bolt and Fx/Charge route this spell here

FrostRapidFire.charge = IceShards.charge
FrostRapidFire.muzzle = IceShards.muzzle

local function big(entry): boolean
	return entry and entry.core and entry.core:GetAttribute("Big") == true
end

function FrostRapidFire.make(origin: Vector3, dir: Vector3, el, data)
	if data and data.big then
		local core = IceSpear.make(origin, dir, el, data)
		core:SetAttribute("Big", true)
		return core
	end
	return IceShards.make(origin, dir, el, data)
end

function FrostRapidFire.step(entry, pos: Vector3, dir: Vector3, dt: number)
	return (if big(entry) then IceSpear else IceShards).step(entry, pos, dir, dt)
end

function FrostRapidFire.stop(entry, data)
	return (if big(entry) then IceSpear else IceShards).stop(entry, data)
end

function FrostRapidFire.late(entry, data)
	return (if big(entry) then IceSpear else IceShards).late(entry, data)
end

function FrostRapidFire.impact(data, el, entry)
	return (if big(entry) then IceSpear else IceShards).impact(data, el, entry)
end

return FrostRapidFire
