-- Gale Wall look (Epic batch 10, Wind + Bulldozer = Wind + Wall + Dash; Source "Ground", pose "Bulldozer"). "A wall of
-- wind rolls forward, pushing everyone in front of it." Server: Forms/Wall + Advance (WallMove). Look: Wind Wall,
-- the approved Wind wall, already rears up and slides with the advance (WallMove): reused whole, like Frost
-- Bulldozer reuses Ice Wall and Tidal Wave reuses Waterfall.

local WindEpic = require(script.Parent.WindEpic)
local WindWall = require(script.Parent.WindWall)

local WindBulldozer = {}
WindBulldozer.OwnSteps = true

WindBulldozer.charge = WindWall.charge
WindBulldozer.up = WindWall.up
WindBulldozer.crash = WindWall.crash
WindBulldozer.hit = WindEpic.hit

return WindBulldozer
