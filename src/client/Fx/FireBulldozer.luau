-- Fire Wave look (Epic batch 3, Fire + Bulldozer = Dash + Fire + Wall; Source "Ground", pose "Bulldozer"). "Send a
-- wall of fire rolling forward, pushing and burning everyone in its way." Server: Forms/Wall with a long, fast
-- Advance (it carries people along) and a crash. Effect: Burn. Shape word: WAVE.
-- The wall is the approved Fire Wall (Fx/FireWall.luau): a curtain of flame that drives forward leaving burning
-- scorch marks, then rears and crashes down in a carpet of fire.

local FireEpic = require(script.Parent.FireEpic)
local FireWall = require(script.Parent.FireWall)

local FireBulldozer = {}
FireBulldozer.OwnSteps = true -- Fx/Wall routes up / crash here

FireBulldozer.charge = FireWall.charge
FireBulldozer.up = FireWall.up
FireBulldozer.crash = FireWall.crash
FireBulldozer.hit = FireEpic.hit

return FireBulldozer
