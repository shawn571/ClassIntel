# ClassIntel - Decisions

Each decision quotes the user's exact words (standing orders section 5).

## D-001 (the user, 2026-12-18): kickoff and Phase 0 scope

- "Copy the standing orders into ClassIntel_Docs/CODE_STANDING_ORDERS.md and follow them. Then do Phase 0 only: no add-on code until I approve."
- "WHO IT'S FOR: someone playing a class for the first time. Plain words, no jargon without a tooltip, nothing assumed. Every screen must make sense to a brand-new player in under 10 seconds. That outranks feature count."
- Scope: "My kit", "How to play right now", role cards ("Tanking as <class/spec>" and "Healing as <class/spec>", including off-specs), leveling gear hint ("Hands over to BiSIntel at 60; read the BiSIntel API if it's available, never duplicate it"), first-run welcome.
- "Never copy guide text: write our own short tips and link the guide. Every tip carries its source label (game, sim, or guide)."
- "Display only: never casts, targets, buys or clicks anything for the player."
- "The repo is public, so no character names, GUIDs or account names in commits."
- "Never push to main or force-push. Use PRs with the gates in the standing orders."
- "Intel look: reuse EmpireIntel's Theme, UI/Window.lua and UI/Table.lua (same author, MIT)."
- "Write compact reports to ClassIntel_Docs/Reports/ and reply with one line."
- "Plan.md (milestones, one class first: Paladin, all three specs)".

### Claude, within D-001
- Two extra role tags for My kit: "Helps the group" and "Other" (blessings and auras fit none of the five).
- Docs-only standing approval is not assumed for ClassIntel (asked as Q-10).
