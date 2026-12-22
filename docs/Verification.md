# What was verified

## Concept 01

The reviewed design lives in [the offline prototype](../concept/index.html). The [check script](../tests/concept.cjs) works against the actual HTML in a fresh headless Edge context with fictional data. See [reproduction steps](../CONTRIBUTING.md). This is a design study, not client acceptance.

| Exercise | Observed in the study |
| --- | --- |
| Week at a glance | Seven teams and six open seats in both layouts. Three destination standards fit 1366 × 768. The layout stacks on narrow screens. |
| Switch with context | Change teams on Recruitment, reload a saved healer draft and confirm the original team and exact role. |
| Attendance | Mark one player present, cancel with Escape, use keyboard and drag to swap. Other teams keep their own counts. |
| Completion | Assign a guest to the last seat. 40 planned and 37 present. Go back through each of the other six teams and return to the correct roster. |
| Recovery | Prevent a stale tab from replacing newer work. Restore keyboard focus after cancellation. A second contact for the same role is visible after reload. |
| Recurrence | Edit regulars, reject missing time, cancel preparation and try again. Snapshot all teams, keep another date independent, preserve a confirmed reply on reload. |
| Reminders | Skip one name and review again. Undo one mock request. Verify the exact two remaining candidates. Existing answers stay intact. |
| Bench | Exchange a reserve for an unchecked matching player. Hyjal A retains 20 planned, 18 present and 5 reserves. |
| Views | Check horizontal overflow at 340, 390, 870, 1024, 1366 and 1440 px. Inspect illustrated, dark and bright backgrounds. Check motion-on and reduced states separately. No network requests from the prototype. |

No simultaneous transaction guarantee is claimed for browser storage. This study is for one leader in a local browser. Recheck the visual rhythm and contrast on a real game background. A synthesized preview does not establish native sound quality.

## What still needs a real client

Local reference during research was WoW Forever 1.60.1.71542, interface 16001. Reconfirm the active build for each trial. No game installation, native implementation or add-on save schema ships with Concept 01.

| Native scenario | Evidence required |
| --- | --- |
| Load, close and recover | Correct add-on folder, manifest, slash command, optional binding, no minimap icon, actual reload, logout and return |
| Roster and bench | Distinguish assigned, real membership, present, reserve, disconnected, late, unknown and confirmed absence. No duplicate credit. |
| Names and roles | Two similar multipart names, guest and guild member, realm handling, missing specialization, no unsolicited role inference |
| Drafts and channels | Stormwind to Elwynn, stale channel, unavailable membership, denied action, double tap and uncertain delivery. No automatic send. |
| Calendar | New and copied events, actual invite list before and after, incomplete updates, permissions, team scope, offline member, restart and duplicate suppression |
| Combat and performance | Protected actions deferred or refused safely, no changes to live groups from planning, no inactive animation cost, readable UI at multiple scales |
| Recovery | Per-week expiry, bad saved fields, repeatable migration, rollback, overlapping pools and conflicting replies |

Record date, exact client/build, source revision, preconditions, steps, expected state, actual outcome, evidence and limits for every native result. Keep private data out of the repository.
