# CLAUDE.md – Wizard Game (working title)

Roblox wizard battlegrounds game for kids: 10-player servers, fight to unlock spells and wands, combine spells (Elements + Forms).

## The design lives in Obsidian

`C:\Users\kenji\Desktop\OBSIDIAN VAULTS\Roblox Development Knowledge Base\Wizard Game`
Read `Wizard DECISIONS.md` first (it wins over every other note), then `Wizard UNRESOLVED QUESTIONS.md` and
`Wizard Game Overview.md`. Never invent values or mechanics; recommendations in the questions note are not decisions.

## Rules

- The server decides hits, damage and knockback; clients only draw effects.
- Every spell is data in Config; tunable values not yet decided are marked `PLACEHOLDER`.
- Spell look is a top priority: tune every spell in the Spell Lab before moving on.
- The owner has limited scripting experience: explain in plain language, and do manual Studio steps yourself.
- Rojo port planned: **34875** (34872 Bus Empire, 34873 Normandy, 34874 Tank test).
