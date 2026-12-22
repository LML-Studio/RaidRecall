# Verification

## 0.1.0-alpha.3 · WoW Forever

**Target for first trials** — Forever 1.60.1.71542, interface 16001. Native acceptance is pending. Recheck the active build and source revision for every trial. A matching folder, passing simulation or downloaded archive establishes only the specific check performed.

### Display checks

Open the board at 1920 × 1080, 2560 × 1440 and 3840 × 2160. Check the game UI scale and try **Settings → Reset windows** before judging the default. At 1440p look for all seven teams, one highlighted selection and a readable primary action. Change resolution during a signup. Confirm the typed text survives and Cancel remains reachable. Check that zoom, dragging and the detached window work on the live client.

The offline harness checks these resolutions across four simulated UI scales. It also checks repeated zoom, open forms, returning hover colors and status messages sharing space with the completion seal. The owner's earlier trial only confirmed opening the previous alpha in Forever. This layout still needs a new trial.

### Offline coverage

Run [the checks](../CONTRIBUTING.md#run-the-checks) from the repository root. These tests load the add-on code with simulated game services and fictional people. Each stops on a failed assertion.

| Suite | What to reproduce |
| --- | --- |
| [Planner](../tests/planner.lua) | Load the manifest, toggle the planner, visit each team, change settings, exercise hover and reduced motion, pin a search, hide the main window, roll over to a new week. |
| [Roster](../tests/roster.lua) | Review imports, keep 25 sign-ups for 20 seats, prevent incompatible fills, exchange seats, undo, correct attendance and test unavailable group data. |
| [Schedule](../tests/schedule.lua) | Keep 28 team dates independent, apply one exception, check overlap, preserve replies on undo and place available players. |
| [Recruitment](../tests/recruit.lua) | Check a channel change, a multipart name, a pinned search after assignment, stale weeks, repeat attempts and invitation permissions. |
| [Languages](../tests/locales.lua) | Check each translation row, raw name handling, supported locale codes and fallback to English. Actual glyphs and line widths need a client. |
| [Guild](../tests/guild.lua) | Reordered ranks, named grants, insufficient queue space, revoked publisher, changed identity and canceled private requests. |
| [Exchange](../tests/exchange.lua) | Two synthetic clients, fragmentation, delayed replies, repeated acceptance, offline retry, withdrawal and the live raid version channel. |
| [Presence](../tests/presence.lua) | Offline positives, returning members, ten-minute limits, combat, opt-out, retained guests and cross-guild separation. |
| [Referrals](../tests/referrals.lua) | Both permissions, stale party, unknown roles, explicit fallback, expiry, protected values and draft review. |

### Guild trial with consenting players

Use a test guild and two or more clients. Record both client builds and the exact source revision. Leave private names and conversation text out of reports.

1. Start with the guild master and an ordinary member. Verify the member cannot edit. Grant one team, test another, then revoke access during a dialog. Verify both endpoints after reconnection. Check a rank rename and a missing roster.
2. Publish Hyjal A with two needs. Apply for a specific role, restart the recipient, accept once and update the count. Verify that a withdrawn request leaves the roster for manual review. Check a reschedule, a second publisher and a stale reply.
3. Test the [version check](Guild.md#check-versions-without-repeated-prompts) with an equipped guest, an offline member and an intentionally silent client. Verify the last positive survives logout. Observe a ten-minute interval with no repeated requests. Check the disabled setting in combat and out.
4. Confirm the two referral switches. Test an unreadable role, a change of party, a boss before the end, the final reward and manual completion. Cancel the draft and verify no whisper was sent. Keep the trusted guest list private.

### First client trial

1. Use [the installation steps](wiki/Planner.md#install-update-or-roll-back). Locate the listing, icon, slash command and optional binding. Toggle twice. Confirm no minimap launcher appears.
2. On a future date, create a single vacancy and edit the draft. Detach it. Check that the planner hides. Move the mini window. Review the draft, then cancel without pressing Enter in chat. Check that no message or invitation was sent.
3. Reload, reopen and check the exact team, date, seat, text and panel placement. Repeat through a normal logout and reconnect. Confirm an unrelated team is unchanged. On weekly rollover, verify that the old search is never sent or copied into the new week.

### Additional native checks

| Scenario | Evidence to capture |
| --- | --- |
| Read group and paste | Names with surnames, unreadable identity, missing role, guild member and guest, a duplicate on another team, no inferred specialization or live regrouping |
| Attendance and rotation | Separate assigned, checked in and online. Record a partial run, voluntary absence and forced rotation. Reverse one mistaken absence. Confirm no duplicate credit. |
| Chat and invitations | Joined channels in two different zones, stale destination, existing chat text, unavailable permissions, combat, double input and unknown delivery. Use consenting recipients only for a deliberate live test. |
| Reusable pools | Fresh replies on each future date, previously prepared teams preserved, one person in two pools, single-date correction and calendar open/close without event creation |
| Presentation | Both windows on bright and dark backgrounds, pointer tracking at low and high frame rates, reduced motion, muted sounds, scale recovery, long names and localized font coverage |
| Recovery and performance | Protected-action errors, unavailable APIs, save compatibility, prior-version recovery and idle cost with both windows hidden |

For each result, record date, exact client/build, source revision, preconditions, steps, expected state, observed outcome, evidence and limits. Do not attach saved variables, private chat or live rosters. Use [the issue template](../.github/ISSUE_TEMPLATE/problem.md) with fictional names.

## Concept 01 · Historical browser checks

The reviewed design lives in [the offline prototype](../concept/index.html). The [check script](../tests/concept.cjs) works against the actual HTML in a fresh headless Edge context with fictional data. See [reproduction steps](../CONTRIBUTING.md). The observations below apply only to the design study.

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
