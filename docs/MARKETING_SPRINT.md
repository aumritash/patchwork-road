# Patchwork Road — 15-Day Marketing Sprint

*Fri 18 Dec 2026 → Sat 2 Jan 2027 · companion to [GAME_PLAN.md](GAME_PLAN.md)*

## Goal

By **Saturday 2 January 2027** (a Screenshot Saturday), Patchwork Road can be marketed. That means a real in-engine hook clip and screenshots, a logo and capsule art, a Steam page submitted for review, a landing page, a Discord and social accounts, and a posting plan for January.

## What "market ready" means here, and what it doesn't

- **It does mean:** the game's hook shown honestly in-engine; somewhere to follow and wishlist; a steady posting rhythm from day 15.
- **It doesn't mean:** a playable demo, a gameplay trailer or a press announcement. Those wait for the vertical slice (Feb 2028). A game only gets one first announcement, so we save the press push until there's more to show. All early footage is labelled "early development".
- **Already verified:** Godot 4.8 downloads and renders screenshots in this cloud workspace, so I can build and capture the visuals here.

## Deliverables

| # | Deliverable | Who | Notes |
|---|---|---|---|
| 1 | **The hook scene:** Old Marge, chased by raiders, drives a Sunbleach desert road across a Seam into Frostwood while the ink style changes around her | Claude | Code-built rig and crew, raiders and creatures, generated terrain and road, toon and ink shaders, upward snow, billboards, the beached cruise ship on the horizon |
| 2 | 3–5 GIFs and clips (5–10 s) and one 20–30 s teaser | Claude captures; you pick and edit | Scripted camera shots. First-person gameplay views lead; exterior shots count as photo mode |
| 3 | 6–8 screenshots (1920×1080) | Claude renders; you choose | |
| 4 | Logo, plus capsule art in every Steam size | Claude composes in-engine; the art director directs | Open-licence (OFL) font |
| 5 | **Steam page:** short and long description, tags, Early Access answers, AI disclosure, capsules, screenshots | Claude drafts (disclosed as AI-assisted, GAME_PLAN §8.7); you edit, enter and submit | Needs your Steamworks account |
| 6 | Landing page with press kit | Claude | Links to Steam, Discord and socials. Free hosting through GitHub Pages from this public repo |
| 7 | Discord server and social handles | You | I draft the channel layout, rules, welcome text and bios |
| 8 | January posting calendar, devlog #1 and the first hook-test posts | Claude drafts; you post | |
| 9 | Title clearance | You | Steam search, trademarks (USPTO/EUIPO), domain, handles |

## Progress

| Done | What |
|---|---|
| Sat 19 Dec (demo) | **Demo v0.1, "The Kettle Run", playable end to end.** Drive Old Marge, walk around her while she moves, stop for Wally, take June's harpoon gun against the Pickers, cross into Frostwood, keep the lights on against the Stilts, find Wren, and an end card with your choices. Pause menu with settings, sound made in code, a bot that plays the whole story in CI, and Windows and Linux builds from every push to `main`. How to get it and play: `docs/PLAYING_THE_DEMO.md` |
| 19 Dec 2026 | Candidate 0.5. Review the new close-ups and avoid using temporary voices in public clips. |
| 19 Dec 2026 | Candidate 0.4 local captures of strata, coachwork and three Picker profiles. Use human performances before publishing game audio. |
| 19 Dec 2026 | Candidate 0.3. Captured stop prompt, parked instruction, marked cabin, repair kit and Biscuit facing the aisle. |
| 19 Dec 2026 | Kettle Run v0.2 local captures of the moving cabin, gun, rear view, Seam, night, relay and ending. Follow [the updated launch plan](KETTLE_RUN.md) for March–April 2027. |
| Fri 18 Dec | Hook scene v1 in Godot 4.8: code-built Old Marge, Sunbleach and Frostwood with the stitched Seam, comic-ink shader, upward snow, the beached liner at Port Nowhere, roadside signs. 6 preset stills and the first clip (`crossing_chase`) render headlessly with `tools/render.sh`. CI smoke test on every push. This covers the build work planned for days 2–6, so days 3–9 can go to polish, more shots and the driving controller. |
| Fri 18 Dec (later) | Feedback pass: Old Marge is now a big cab-over expedition truck with the crew living aboard (lookout, harpoon turret, roof deck, greenhouse trailer) and modules that grow her. The world now threatens: Picker raider buggies chase the rig and brake at the Seam, a giant's ribcage over the road, burning wrecks and smoke columns, a "DON'T STOP." billboard, and in Frostwood the Stilts watch from clearings while the gunner tracks them. New shot list and the `crossing_front` clip. |
| Sat 19 Dec | **First person** (plan v0.9): Old Marge's cab and cabin are now hollow and furnished, so you can walk around inside. Driver's seat with dash, gauges and the Echo dial; the Echo radio with Wren on headphones; map table and the Echo pinboard; workbench; galley; bunks; Biscuit's bed; ladder to the roof hatch. First-person arms on the wheel, and Dot takes the wheel when you walk back. Seen from inside, the cabin keeps Marge's own warm ink while the Patch outside the windows changes. Four first-person stills (09–12) and the `fp_walk` clip, a walk from the back door to the cab while she crosses into Frostwood. |
| Sat 19 Dec (later) | **Logo and Steam images, ahead of schedule** (planned for days 10–11). The logo is drawn in code: each letter of PATCHWORK is a stitched fabric patch, warm desert colours on the left and cold Frostwood blues on the right, the H torn by the pink Seam, and ROAD on a strip of asphalt. Two free fonts (SIL Open Font License), recorded in `docs/LICENCES.md`. All the Steam images render from the hook scene with `tools/render.sh capsules`: header, main, small and vertical store capsules; library capsule, header and hero; library logo; and the icons. The key art: from just inside Frostwood, Old Marge comes through the Seam toward you with the Pickers, smoke and the giant's ribcage behind her. Waiting for your approval. |
| Sat 19 Dec (evening) | **Lore bible, draft 1,** in `docs/lore/`, after you approved the store images as temporary and asked for proper lore. It covers how the world works and the truth behind the Shuffle, every Patch, the factions and the Hauler's Code, a character bible for the whole cast, the full plot with June's Echoes Patch by Patch, the Early Access finale and the endings, and a writing guide. It explains everything already built (the Kettle, the Pickers braking, the Ribs, the Stilts, the cabin's own ink) and gives the Steam page a short description and spoiler rules. Plan v0.11. Five big calls are waiting for you. |
| Sat 19 Dec (night) | **Lore draft 2: Road 96 vibes.** You kept the core truth, "kind of", and asked for Road 96 vibes. The story is now people-first: a new `docs/lore/road.md` with six recurring travellers whose stories cross (an ice-cream man looking for his wife, a clerk with a stolen list, a touring family band, a rival Hauler, an Authority medic, two runaways from the feud), passengers in the cab, tapes for Marge's radio, and a Road Deck that deals encounters. The truth stays in the background. Plan v0.12. |
| Sat 19 Dec (late) | You approved the six travellers. **Steam page text drafted** (planned for day 12) in `docs/STEAM_PAGE.md`: short and long description, paste-ready formatting, the six Early Access answers, 20 tags, system requirements, the AI disclosure, the screenshot order and a submission checklist. **Timing change:** Valve asks for at least 7 business days to review a store page, and Christmas falls inside that window, so the page goes in the day your Steamworks account is ready, not on day 13. Plan v0.13. |
| Sat 19 Dec (later) | **Sprint paused.** You said Steamworks can wait and the priority is a playable base-game demo. Work started in `game/demo/`: Old Marge is drivable in first person and you can walk around inside her while she moves; the Picker chase, the night and the story are written. Progress and next steps are tracked in `docs/HANDOFF.md`. Plan v0.14. |

## Day by day

| Day | Date | Claude | You (about an hour a day each, plus two longer sessions) |
|---|---|---|---|
| 1 | Fri 18 Dec | Repo set up, plan committed, Godot verified (done) | **Start the Steamworks sign-up and pay the $100 fee today.** Identity, tax and bank checks can take days. Start the title check |
| 2 | Sat 19 Dec | Godot project skeleton and CI; toon and outline shaders; code-built Old Marge v1 | Claim the handles; create the Discord; collect 10–20 reference images for the look |
| 3–4 | Sun 20 – Mon 21 Dec | Sunbleach road and terrain; the first ink style; driving controller v1 | Review the daily screenshots and give feedback on the look |
| 5–6 | Tue 22 – Wed 23 Dec | Frostwood ink style; the Seam transition; upward snow; cruise ship and billboards | Feedback; confirm the title and studio name; decide the AI-disclosure stance |
| 7–9 | Thu 24 – Sat 26 Dec | Light holiday days: capture tooling, scripted camera shots, polish | Optional: react to the clips |
| 10–11 | Sun 27 – Mon 28 Dec | Key-art scene; logo; capsule sizes; screenshots | **Longer session:** pick shots, approve the capsule |
| 12 | Tue 29 Dec | Teaser and GIFs cut; Steam page copy and Early Access answers drafted | **Longer session:** choose the final clips; enter the Steam page |
| 13 | Wed 30 Dec | Landing page and press kit live | Check on Valve's review. (The page goes in the day your Steamworks account is ready: Valve needs at least 7 business days) |
| 14 | Thu 31 Dec | January calendar; devlog #1; first posts drafted; Discord welcome text | Review and schedule |
| 15 | Fri 1 – Sat 2 Jan | Fixes | **Go:** the Screenshot Saturday post; open the Discord and the landing page. The Steam page goes live as soon as Valve approves it |

## Risks

| Risk | What we do |
|---|---|
| Steamworks sign-up or Valve's review is slow over the holidays, so the Steam page isn't live by 2 Jan | Start the sign-up on day 1, and submit the page the day the account is ready (Valve asks for 7+ business days; `docs/STEAM_PAGE.md` is ready to enter). Launch with the landing page and Discord, and post the Steam link the day it's approved |
| The first visuals don't land | That's the Phase 0 art gate giving an early answer, which is the point of testing hooks. Compare against baseline posts and adjust the style |
| Holiday engagement is uneven | 2 Jan starts the rhythm; a second, stronger push in mid-January |
| Sprint scope creep | Only the hook scene gets built. No survival systems, crew or story in these 15 days |
| Your time over the holidays | Most building is mine. Your essential steps: the Steamworks sign-up, title and studio name, and the two longer sessions |

## Decisions needed in the first days

1. **Title:** is "Patchwork Road" free on Steam, in trademarks and as a domain and handles?
2. **Studio name:** the developer and publisher name on the Steam page.
3. ~~**AI stance**~~ **Decided:** Claude drafts the words players read, you edit and approve them, and the Steam page discloses it (GAME_PLAN §8.7).
4. **Art director:** which of you directs the look and approves the capsule.
