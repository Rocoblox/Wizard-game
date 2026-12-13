-- Thunder Wall look (Epic batch 11, Lightning + Bulldozer = Lightning + Wall + Dash; Source "Ground", pose
-- "Bulldozer"). "A crackling wall of lightning rolls forward, pushing and zapping everyone in front of it." Server:
-- Forms/Wall + Advance (WallMove; touching shocks). Look: Electric Fence, the approved Lightning wall, already rears
-- up and slides with the advance: reused whole (like Tidal Wave reuses Waterfall, Gale Wall reuses Wind Wall).

local ElectricFence = require(script.Parent.ElectricFence)
local LightningEpic = require(script.Parent.LightningEpic)

local LightningBulldozer = {}
LightningBulldozer.OwnSteps = true

LightningBulldozer.charge = ElectricFence.charge
LightningBulldozer.up = ElectricFence.up
LightningBulldozer.crash = ElectricFence.crash
LightningBulldozer.hit = LightningEpic.hit

return LightningBulldozer
