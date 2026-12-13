-- Wall of Light look (Epic batch 12, Light + Bulldozer). "A wall of light rolls forward, pushing everyone in front of
-- it." Server: Forms/Wall + Advance (WallMove; no touch effect). Look: Light Barrier, the approved Light wall,
-- already rears up and slides with the advance: reused whole.

local LightEpic = require(script.Parent.LightEpic)
local LightBarrier = require(script.Parent.LightBarrier)

local LightBulldozer = {}
LightBulldozer.OwnSteps = true

LightBulldozer.charge = LightBarrier.charge
LightBulldozer.up = LightBarrier.up
LightBulldozer.crash = LightBarrier.crash
LightBulldozer.hit = LightEpic.hit

return LightBulldozer
