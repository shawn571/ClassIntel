# D-042: teacher rows needed (for the owner's reviewer to fill)
Rank ladders and pet-side levels: WoWSims Forever `sim/hunter/spell_data_auto_gen.go`, `pet_families_auto_gen.go` at the pin (MIT). One row per ability rank per side (Alliance, Horde); contested zones may serve both. Fill from Forever pages (Petopia, Wowhead, ConquestCapped), facts only, never copied.

**Batch 1 (asked now):** Bite, Claw, Cower, Dash, Dive, Swipe, Prowl, Savage Rend; Alliance and Horde.

Per row (format of `Data/PetTeachers.lua`): ability | rank | side (Alliance/Horde/both) | beast name | level range | zone | rare? elite? quest? | date looked up | how checked | npc ID (optional)
Rule: the lowest-level non-rare, non-elite, non-quest beast per rank per side. Skip a rank if Forever teaches it another way (say how).

**Open first (Q1, E-26): the sources disagree.** ConquestCapped Forever: the new family abilities (marked *) cost no TP. Warcraft Tavern Forever (hunter-pet-abilities, read 2027-01-01): they are learned like the others (tame a beast that has it, use it until learned, then teach it in Beast Training for TP). E-26 records the pet's book, TP and a pet trainer's TP costs to settle it. Until then, fill rows for every ability; for a * ability, note what the page says about TP.

| Ability | Families | Ranks: rank@pet level (spell ID) |
|---|---|---|
| Cower | every family (ConquestCapped Forever: from wild beasts, not the pet trainer) | R1@5 (1742), R2@15 (1753), R3@25 (1754), R4@35 (1755), R5@45 (1756), R6@55 (16697) |
| Bite | Bat, Bear, Boar, Carrion Bird, Cat, Core Hound, Crocilisk, Fox, Gorilla, Hyena, Raptor, Spider, Tallstrider, Turtle, Wind Serpent, Wolf | R1@1 (17253), R2@8 (17255), R3@16 (17256), R4@24 (17257), R5@32 (17258), R6@40 (17259), R7@48 (17260), R8@56 (17261) |
| Charge | Boar | R1@1 (7371), R2@12 (26177), R3@24 (26178), R4@36 (26179), R5@48 (26201), R6@60 (27685) |
| Claw | Bear, Bird of Prey, Carrion Bird, Cat, Crab, Raptor, Scorpid | R1@1 (16827), R2@8 (16828), R3@16 (16829), R4@24 (16830), R5@32 (16831), R6@40 (16832), R7@48 (3010), R8@56 (3009) |
| Dash | Bear, Boar, Cat, Crab, Crocilisk, Fox, Gorilla, Hyena, Raptor, Scorpid, Spider, Tallstrider, Turtle, Wolf | R1@30 (23099), R2@40 (23109), R3@50 (23110) |
| Demoralizing Screech | Carrion Bird | R1@8 (24423), R2@24 (24577), R3@48 (24578), R4@56 (24579) |
| Dismember * | Crocilisk | R1@12 (1264758), R2@24 (1264927), R3@36 (1264929), R4@48 (1264930), R5@60 (1264933) |
| Dive | Bat, Bird of Prey, Carrion Bird, Wind Serpent | R1@30 (23145), R2@40 (23147), R3@50 (23148) |
| Dust Cloud * | Tallstrider | R1@12 (1265899), R2@24 (1265901), R3@36 (1265902), R4@48 (1265903), R5@60 (1265904) |
| Furious Howl | Wolf | R1@10 (24604), R2@24 (24605), R3@40 (24603), R4@56 (24597) |
| Lava Breath * | Core Hound | R1@48 (444678), R2@48 (444681) |
| Lightning Breath | Wind Serpent | R1@1 (24844), R2@12 (25008), R3@24 (25009), R4@36 (25010), R5@48 (25011), R6@60 (25012) |
| Mine * | Bird of Prey | R1@10 (1265054), R2@20 (1265055), R3@30 (1265056), R4@40 (1265057), R5@50 (1265058) |
| Pinch * | Crab | R1@12 (1264735), R2@24 (1264736), R3@36 (1264739), R4@48 (1264741), R5@60 (1264742) |
| Prowl | Cat | R1@30 (24450), R2@40 (24452), R3@50 (24453) |
| Savage Rend * | Raptor | R1@12 (1265065), R2@24 (1265066), R3@36 (1265067), R4@48 (1265068), R5@60 (1265069) |
| Scorpid Poison | Scorpid | R1@8 (24640), R2@24 (24583), R3@40 (24586), R4@56 (24587) |
| Shell Shield | Turtle | R1@20 (26064) |
| Swipe * | Bear | R1@12 (1264494), R2@24 (1264497), R3@36 (1264498), R4@48 (1264501), R5@60 (1264502) |
| Tendon Rip * | Hyena | R1@12 (1265038), R2@24 (1265039), R3@36 (1265040), R4@48 (1265041), R5@60 (1265042) |
| Thunderstomp | Gorilla | R1@30 (26090), R2@40 (26187), R3@50 (26188), R4@60 (1264455) |
| Trickster's Dance * | Fox | R1@20 (1310612) |
| Web * | Spider | R1@12 (1265843), R2@24 (1265878), R3@36 (1265880), R4@48 (1265881), R5@60 (1265883) |

Pet trainer, not beasts (Warcraft Tavern Forever): Growl (ranks 1-7, from pet level 10, every 10 levels), Great Stamina 1-10, Natural Armor 1-10, four resistances 1-4; no teacher rows needed. Cower: from wild beasts (row above). E-26 records a pet trainer's rows and TP costs.
