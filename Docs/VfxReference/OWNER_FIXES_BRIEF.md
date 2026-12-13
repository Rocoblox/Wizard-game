# Owner review fixes (2026-12-10): helper brief

The owner played the Uncommon and Rare spells and asked for the fixes below. You are one of several helpers; your
task is in your prompt. Follow `Docs/VfxReference/RARE_WAVE2_BRIEF.md` for everything else (reading list, look bar,
lessons, shared-file rules, hard rules, checks, report format). Its "Hard rules" apply in full: Edit mode only, never
start/stop a playtest, never save, no desktop screenshots, never require the server `Remotes` module, no git commits.

## The owner's words for the whole list (for context)
- Walls fall the moment they stop moving. Ball Lightning's black part must vanish together with the lightning.
- Blizzard/Hurricane-type wind spells carry victims up into the wind, ragdolled. Cages can't be jumped out of.
- A wizard's own spells never hurt or ragdoll him. Dome protects fully while up. A ragdolled player takes no damage
  and can't be re-ragdolled.
- Flash blinds anyone hit for 1-2 s: not the whole screen, the middle whites out like real life.
- Ink "just doesn't look too good", needs major work, maybe a whole change of ability. Mud needs an overall change
  of look (it looks like Ink).
- Laser must look like a laser: red with black outlines, cool, slightly like a lightsaber, plasma-like, not a plain
  straight line.
- Lava looks good but the effects on the characters need to look more realistic.
- Rapid Fire: no gun or anything like that; it should come out of the character's hands.
- Tractor Beam stops the pulled player in front of the caster, not on top of him.
- Waterfall needs major work: the wall looks invisible in parts.
- Sounds: change some, especially the zap; more variety so not every waterfall, zap or slam sounds the same.

The main session is doing the server-side fight rules (self-hits, ragdoll immunity, Dome, walls falling, Cage,
Tractor Beam stop, wind lift) in `HitService`, `RagdollService`, `StatusService`, `DeflectService` and
`server/Forms/*`. Don't edit those unless your prompt says so; if you must, re-read right before and change only
your lines.

## Extra rules for this round
- No pink, not cartoonish, no wands, no guns or gun-like barrels. Realistic, detailed, awe-inspiring.
- Sounds: the old rule "only existing sound ids" is lifted for the sound helper only (the owner asked for new
  sounds). Every new id must be a public Roblox audio asset that actually loads in Studio (check `IsLoaded` /
  `TimeLength > 0` after `ContentProvider:PreloadAsync`). Note each id's name and creator in your report.
- Ability changes are the owner's call: if your spell would be better with a different mechanic, build the best
  look for the current mechanic and write 2-3 concrete alternatives in your report for the owner to choose.
