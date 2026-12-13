-- The charge before a spell is released (W-037, owner 2026-12-09). In plain words: when a wizard casts, the
-- spell gathers at its Source (palm, fist, ground...) for its WindUp seconds. If a spell hits that wizard in the
-- meantime, the cast is cancelled: nothing is released, every screen draws the charge fizzling out, and the
-- spell is ready again after Config.Spells.Charge.InterruptCooldown seconds (SpellService sets that through
-- CastCharge.onCancel).
--
-- Forms use it like this:   if not CastCharge.wait(ctx) then return end   (instead of task.wait(WindUp))

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Remotes = require(script.Parent.Remotes)

local CastCharge = {}

type Charge = { token: number, spellId: string, seq: number, cancelled: boolean }
local charging: { [Model]: Charge } = {}
local nextToken = 0

-- set by SpellService: what to do with the caster's busy time and cooldown after a cancel
CastCharge.onCancel = nil :: ((char: Model, spellId: string) -> ())?

-- Start a charge (SpellService.cast does this for every attack spell) and tell every screen to draw it.
function CastCharge.begin(ctx): number
	nextToken += 1
	local c = { token = nextToken, spellId = ctx.spellId, seq = ctx.seq, cancelled = false }
	charging[ctx.caster] = c
	ctx.chargeToken = c.token
	Remotes.SpellFx:FireAllClients("CastCharge", {
		caster = ctx.caster,
		spell = ctx.spellId,
		seq = ctx.seq,
		windUp = ctx.spell.WindUp or 0,
		aim = ctx.aim,
	})
	return c.token
end

-- Wait out the charge. Returns false if it was cancelled (hit, died, knocked down) - then release nothing.
function CastCharge.wait(ctx): boolean
	local windUp = ctx.spell.WindUp or 0
	if windUp > 0 then
		task.wait(windUp)
	end
	local c = charging[ctx.caster]
	local mine = c and c.token == ctx.chargeToken
	if mine then
		charging[ctx.caster] = nil
	end
	if ctx.chargeToken and (not mine or c.cancelled) then
		return false
	end
	local hum = ctx.caster:FindFirstChildOfClass("Humanoid")
	if not ctx.caster.Parent or not hum or hum.Health <= 0 then
		return false
	end
	return true
end

function CastCharge.isCharging(char: Model): boolean
	local c = charging[char]
	return c ~= nil and not c.cancelled
end

-- A hit landed on this body: cancel the spell it was charging, if any.
function CastCharge.interrupt(char: Model)
	local c = charging[char]
	if not c or c.cancelled then
		return
	end
	c.cancelled = true
	charging[char] = nil
	Remotes.SpellFx:FireAllClients("CastCancel", { caster = char, spell = c.spellId, seq = c.seq })
	if CastCharge.onCancel then
		CastCharge.onCancel(char, c.spellId)
	end
	local player = Players:GetPlayerFromCharacter(char)
	if player then
		Remotes.SpellFx:FireClient(player, "MyCastCancelled", {
			spell = c.spellId,
			seq = c.seq,
			cooldown = Config.Spells.Charge.InterruptCooldown,
		})
	end
end

return CastCharge
