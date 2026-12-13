-- Tidal Wave look (Epic batch 9, Water + Bulldozer = Water + Wall + Dash; Source "Ground", pose "Bulldozer"). "A huge
-- wave rolls forward, pushing everyone in front of it." Server: Forms/Wall + Advance (WallMove). Look: Waterfall,
-- the approved Water wall, already draws the advance (it leans into the push with a bow wave of white water and wets
-- the ground it passes): reused whole, like Frost Bulldozer reuses Ice Wall.

local Waterfall = require(script.Parent.Waterfall)
local WaterEpic = require(script.Parent.WaterEpic)

local WaterBulldozer = {}
WaterBulldozer.OwnSteps = true

WaterBulldozer.charge = Waterfall.charge
WaterBulldozer.up = Waterfall.up
WaterBulldozer.crash = Waterfall.crash
WaterBulldozer.hit = WaterEpic.hit

return WaterBulldozer
