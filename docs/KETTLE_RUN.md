# The Kettle Run | Candidate 0.2

The announcement target is March 2027. Put the short public demo out by 19 April 2027. This gives the team three to four months from 19 December. The longer Act I demo stays separate. No public release has been made.

## Make the truck tell the story

The question of the first drive is who gets a place in June's truck. Each new story beat should change a job, an object, or a relationship aboard Marge.

| Beat | In this build | Next pass after observation |
|---|---|---|
| The empty seat | June leaves tapes. Examine the pencil marks near the back door to hear Dot remember a spanner. | Ask which memory players can describe without prompting. Give the spanner a use at the next repair. |
| Wally | Stop or pass. A fuel gift removes the spare can and starts an engine sound. A promise pins Rosa to the map board. | Let the van catch up at a later rest stop. Keep the search for Rosa open. |
| The handoff | Dot steers while the player walks. Fit a faster return spring at the red box before the chase, use the gun, or escape. | Let Dot call a particular buggy. Reward disabling a wheel with time to rescue a passenger. |
| The Kettle | Cloth ties change colour, the pursuers stop, the sound drops, the ink changes and a relay falters. The driver keeps control. | Repeat the approach with new players. Check the view from both gun and cab. |
| The wrong voice | A transmission omits the year. Dot notices. Freeze the Stilts with the lamps. Fix the fuse by hand or let Dot bridge it. | Test whether players notice the missing year before the explanation. |
| The bunk | Investigate or keep driving. A welcome puts Wren on the radio and unlocks the last transmission. A passenger bound for town stays by the bunks. | Give Wren a first job decoding a distress call. Save passenger state between chapters. |

## A progression rule for the campaign

Recruit one person at a time. Give each a reason to ride, a visible place aboard and a single skill. Let players operate each station alone before delegating it. Start with Dot at the wheel and Wren at the radio. Later, choose who covers repairs and who reloads on the roof. Keep a solo route if a traveller leaves.

Give each weapon an identifiable physical change and a tradeoff. Follow the current spring with a choice of a line for pulling wreckage or a heavy bolt for breaking armour. Give players time to read the result before adding another weapon. Keep permanent truck growth tied to story milestones. Paint should stay freely selectable. Only the current run's spring and the saved trim selector are implemented here.

## Visual and sound direction

Keep the asymmetrical fittings, repaired paint and worn paper. Place each new prop for a reason. In Sunbleach use broad warm planes and printed dots, in Frostwood use blue graphite marks, deep shadows and warm areas under lamps. Preserve familiar cabin colours across the crossing. Check a frame at handheld size. Reject a new effect if the driver misses a threat, a lever or a line of text.

The current effects are synthesized in tools/foley.cjs. Run node tools/foley.cjs to regenerate the 48 kHz source files. The engine pitch follows throttle and speed. Wally's chime is positional. Mix peaks are reported by rendered bot runs. Recordings of a real diesel under load, a metal latch, tyre hum and suspension are the next listening comparison. Get permission and record provenance before using external recordings. No cloned voices.

## Calendar

| When | Deliverable | Gate |
|---|---|---|
| By 10 Jan | First five Windows drives, record actual duration and missed prompts | Resolve crashes, control blockers and discomfort |
| 11–31 Jan | Tune threat timing, character poses, field recordings and input hints | Retest the worst two problems, review every player-facing line |
| February | Second player group, comparable capture on lower-end PC and handheld, storefront work if approved | Four of five complete unaided. Check save settings and clean install. |
| March | Announce with actual driving, Dot's handoff, the crossing and a short public clip | No late-game spoilers. Only show features present in the build. |
| 1–19 April | Release the short Windows demo after testing | Verify distribution permissions, controller prompts, credits, platform requirements and a rollback build |

Keep multiplayer, new biomes and full inventory progression off this countdown. Review weekly using one playable build and a list of observed issues. AI can help automate regression runs, compare captures and iterate implementation. The owners approve the writing and visual direction. First-time players judge comprehension and feel.
