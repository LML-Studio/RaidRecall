# Designing for the whole raid week

A leader who already collected sign-ups should see all seven lineups, jump to any team and finish one decision without losing the other six. Start with the week. A particular missing healer is one test of the design.

## Two ways into the same plan

**Standards** uses one hanging banner per destination. A leader who hears “Deeps D needs a tank” can pick the violet gate and the D row directly. **Ledger** puts all seven start times, commitments and arrivals in aligned columns for a leader comparing parallel groups. Either view opens the same team data. The detail strip preserves the task when the leader changes raid or team.

The study uses a fictional December 14–20 week. Check-ins show snapshots at different points in the week. The example is neither a live schedule nor a count of unique people.

| Destination | Teams | Planned seats | Open roles | Reserves |
| --- | --- | --- | --- | --- |
| Barrow Deeps | A, B, C, D | 10 + 9 + 10 + 8 of 40 | B needs ranged damage. D needs a tank and a healer. | 2, 0, 1, 0 |
| Hyjal Summit | A, B | 20 + 18 of 40 | B needs a tank and a healer. | 5, 0 |
| Onyxia’s Lair | A | 39 of 40 | Restoration Shaman | 0 |

**114 of 120 seats planned.** A bench of five damage dealers in Hyjal A cannot supply a missing healer in B. Never lend a player across teams automatically. A rotation in A leaves B intact.

## Visual decisions to test

- The horn's curve returns to the starting point. A hanging rail ties three separate standards to one week. A seat seals once when the final assignment is confirmed.
- The gate, canopy and cavern remain identifiable through the raid name, shape and illustration even without color. Night blue supports warm ivory type, brass actions and sea-glass check marks. No borrowed game controls or minimap launcher.
- Aim for a quiet, readable working surface over the game. Start with 16 px body text, a 4 px spacing grid, 40–44 px targets and larger serif destination names. Scale, position, panel opacity and contrast still need native evaluation. The browser supports compact, solid, reduced motion and optional sound. The world behind it is concept art.
- No looping sound or idle particles. The proposed two-note chime and 280 ms seal celebrate a newly completed plan. Reopening the page silently shows the stable result. A confirmed seat never fabricates presence.
- Keep weekly choice, team identity and the active task visible. Avoid a separate dashboard per feature, color-only states and a moving action underneath the pointer. Review click-through around transparent edges in the client.

## What public research changed

Descriptions and changelogs establish advertised scope. No comparative playtest or market exclusivity is claimed.

| Evidence | Decision for this project |
| --- | --- |
| [RosterManager](https://www.curseforge.com/wow/addons/rostermanager) and [RaidBoard](https://www.curseforge.com/wow/addons/raidboard) cover planning and group arrangement. | Test switching between four simultaneous small teams, two larger teams and the forty-player team. A drag gesture alone offers little differentiation. |
| [Muster](https://www.curseforge.com/wow/addons/muster-raid-recruiter) and [Muster Raid Builder](https://www.curseforge.com/wow/addons/muster-raid-builder) already address recruitment, roles and follow-up. | Compare time to restore the right **night + team + seat + full name** after login. Keep a draft independent of whether it was sent. |
| [ForeverGuild+](https://www.curseforge.com/wow/addons/foreverguildplus) and [Seen](https://www.curseforge.com/wow/addons/seen) keep player context. | Offer a private shortlist of actual former participants with role and last contact. Avoid public scores, hidden performance grades and private conversation capture. |
| [Attendwise](https://www.curseforge.com/wow/addons/attendwise) and [Benchwise](https://www.curseforge.com/wow/addons/forever-workshop-party-pack) cover participation and bench history. | Distinguish sitting out by rotation, volunteering, filling part of a run, leaving and unknown attendance. Explain the suggestion and let the leader override it. |
| [Blizzard staff discussion of chat frequency](https://us.forums.blizzard.com/en/wow/t/receiving-behavior-warnings-when-the-only-thing-ive-said-is-my-guild-recruitment-do-i-need-to-worry/1855976) cautions against repeated and multi-channel messages. | Arrival in a city can refresh the destination list. Only a deliberate final player action may post one reviewed message to one eligible destination. No safe interval is assumed. |

## Repeat a schedule without repeating an invitation

The study keeps one current sample week and four future scheduling previews. A team template has a start time, regulars and reserves. When the leader prepares a week, each team gets an independent copy and an empty reply list. With 20 regulars and 5 reserves in Hyjal A the question is who is available, even if all seats were taken last week. A leader can change a single date without rewiring the recurring pool. The sample pool is limited to preloaded names. A later editor should allow adding other eligible players.

For each date, preview only players with no request or response on that team. The leader can exclude names and simulate the batch. If one person appears in two overlapping pools in a future native editor, require an explicit team choice before requesting availability. Reconcile with the actual calendar list first. Never replay a pending action after interruption.

[EverCalendar](https://www.curseforge.com/wow/addons/evercalendar) describes weekly scheduling with native responses from people without the add-on. It is a comparison point. The local Forever calendar source suggests event copy/paste and individual invitations. Guild mass invitation filters by level and rank, which cannot express an arbitrary list of regulars. Verify the current build with one regular, one guest, a duplicate, a declined member, an offline member and two dates. Check event edit rights, recipient list, server acknowledgements, throttling, cancellation and re-entry before deciding whether one confirmation can support the batch.

Keep four concepts distinct. A local reminder can alert the leader when online. A consenting player with the add-on might see an in-game reminder. Native calendar notifications depend on the client. An immediate raid invitation is a separate leader action. Automatic repeated whispers, public posts and unsupervised live invitations are outside this study.

## Proposed native decisions, still to validate

**Data ownership.** Keep schedule, raid, team, seat and character identity separate. The leader can start alone. Compare quick manual entry against a paste preview from the guild's existing sign-up sheet. Flag duplicates and ambiguous names before accepting changes. Support a later in-game sign-up source with its own origin and consent, revision checks, conflict resolution and explicit team acceptance. No Discord dependency or background sync.

**Participation.** A sign-up is an intention. An assignment reserves a seat. An observation is scoped to a specific live party or raid. Check-in belongs to the night. At closeout the leader reviews late arrivals, absences and bench participation once. Never award a rotation credit on drag, reload or duplicate events. For a first policy trial, prioritize a previously available player who was asked to sit out among compatible candidates. Show the reason. Keep voluntary absence separate. No final rotation formula has been selected.

**Outreach.** Use a versioned seat and full identity. Preserve separate statuses for a draft, attempted contact, unverified outcome, reply, invitation and assignment. A public draft can be saved. A private contact needs only target, timestamp, scope and state. If delivery is unknown, display a review step. Suppress repeated confirmation and hold an old week's searches for explicit renewal. An absence reopens only the correct seat. No inferred specialization, no automatic invite and no group mutation from the planning table.

**Channels.** The local English Forever definitions examined during research include zone General and LookingForGroup. They did not establish a dedicated Guild Recruitment channel. The actual joined channel, zone, locale, membership and permissions must be rechecked at the final gesture. Leaving Stormwind for Elwynn invalidates a zone selection. Never substitute a channel number, Guild or a custom channel automatically. Prefer a reviewed draft in native chat with the player pressing Enter. Fall back to selectable text. Do not rely on a successful API return as delivery evidence.

**Future boundary.** The prototype reads no game state and supports a single fictional week. A native client trial needs validated save migrations, identity matching, protected-action checks, no changes to unrelated settings, and explicit closure and rollover tests. Raids only. Dungeon tools and battleground communication stay separate. Instance progress remains deferred unless the incoming group can be identified automatically before entry. The leader's personal lockout alone is insufficient.

## Review with a raid leader

1. Find all teams needing a healer without opening seven rosters. Compare time, wrong-team clicks and missing information in A and B.
2. Switch Barrow D → Hyjal B → Barrow D on Recruitment. Confirm the correct draft, team and role on return.
3. Resolve a sign-up conflict in Hyjal A without changing the other team's attendance. Ask why the reserve would be considered first.
4. See both shaman names, check last contact and fill the final Friday seat. Check that the plan reaches 40 while attendance remains 37.
5. Compare a returning leader and a first-time assistant. Record where either needs an explanation. Decide the default layout only after this review.
