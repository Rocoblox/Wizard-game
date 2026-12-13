-- Ice Wave look (Epic batch 5, Frost + Bulldozer = Dash + Frost + Wall; Source "Ground", pose "Bulldozer"). "Send
-- a wall of ice sliding forward, pushing everyone in its way and slowing them." Server: Forms/Wall (a long, fast
-- Advance; touching it gives Slow). Look: the approved Ice Wall (Fx/IceWall.luau) driving forward.

local FrostEpic = require(script.Parent.FrostEpic)
local IceWall = require(script.Parent.IceWall)

local FrostBulldozer = {}
FrostBulldozer.OwnSteps = true

FrostBulldozer.charge = IceWall.charge
FrostBulldozer.up = IceWall.up
FrostBulldozer.crash = IceWall.crash
FrostBulldozer.hit = FrostEpic.hit

return FrostBulldozer
