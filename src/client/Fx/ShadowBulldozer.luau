-- Wave of Darkness look (Epic batch 12, Shadow + Bulldozer). "A huge wave of darkness rolls forward, pushing everyone
-- in front of it." Server: Forms/Wall + Advance (WallMove; touching blinds). Look: Shadow Veil, the approved Shadow
-- wall, already rears up and slides with the advance: reused whole.

local ShadowEpic = require(script.Parent.ShadowEpic)
local ShadowVeil = require(script.Parent.ShadowVeil)

local ShadowBulldozer = {}
ShadowBulldozer.OwnSteps = true

ShadowBulldozer.charge = ShadowVeil.charge
ShadowBulldozer.up = ShadowVeil.up
ShadowBulldozer.crash = ShadowVeil.crash
ShadowBulldozer.hit = ShadowEpic.hit

return ShadowBulldozer
