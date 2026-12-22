![Raid Recall — Roster & Recruitment](docs/gallery/banner.png)

# Raid Recall

**One week, three raids, seven teams.** Find the next open seat, review who has already been contacted and return to the right team without losing your place.

**Concept 01 · WoW Forever only.** This repository contains an offline interactive design study. There is no installable add-on or release yet. All names, schedules and attendance are fictional. The art is an illustrated simulation with AI-generated scenery. These are browser renders, not in-game screenshots.

[![Seven teams on three raid standards, with a role next to each open seat](docs/gallery/standards.png)](docs/gallery/standards.png)

## Try the week

1. Copy or clone this repository and open [concept/index.html](concept/index.html) in a local browser. Keep the files together. No server, account or game client is required.
2. Open **Barrow Deeps D**. Select **Next check-in** to review a planned player, then confirm or cancel. Open **Recruitment** and choose **Healer**.
3. Switch to **Hyjal B** in the team strip. The view stays on recruitment while the team and its needs change. Switch back to D. Its healer search and attendance are independent.

Use **A · Standards** to find a raid by sight, or **B · Ledger** to compare the seven teams by time. Both use one sample week. **Reset demo** clears this study’s browser state after confirmation. Use fictional text only. The study never sends chat, invites anyone or changes a live group.

## Repeat the schedule

Open **Upcoming**, choose **Hyjal A** and review the 20 regulars and 5 reserves. Edit the pool once, then prepare all seven teams together. Each date starts without replies. **Adjust this week** makes a one-time exception. **Review reminders** excludes people already asked for that team and date.

[![Four upcoming weeks and a reusable pool of players for Hyjal A](docs/gallery/upcoming.png)](docs/gallery/upcoming.png)

The study simulates outreach with checkboxes and sample replies. It does not connect to a calendar or notify players.

## Compare the two views

| [Weekly ledger](docs/gallery/ledger.png) | [Team roster](docs/gallery/roster.png) |
| --- | --- |
| [![Seven rows comparing server time, planned seats, actual check-ins and reserves](docs/gallery/ledger.png)](docs/gallery/ledger.png) | [![Barrow Deeps D with six players checked in and two unfilled seats](docs/gallery/roster.png)](docs/gallery/roster.png) |
| Compare attendance and bench coverage across raids. | Check players in and rearrange the plan without moving the live raid. |
| [Open seat](docs/gallery/recruit.png) | [Private follow-up](docs/gallery/recall.png) |
| [![A tank vacancy with an announcement draft and a former guest](docs/gallery/recruit.png)](docs/gallery/recruit.png) | [![Two shaman candidates distinguished by their full names and contact history](docs/gallery/recall.png)](docs/gallery/recall.png) |
| Save a draft, reload and return to that team. | Check who was contacted before taking another step. |

One detail worth testing on Friday — [39 planned, 37 present](docs/gallery/recall.png) → review a guest → [40 planned, still 37 present](docs/gallery/full.png). Assigning a seat closes the need. Only a separate check-in changes attendance.

## Project guide

| Goal | Start here |
| --- | --- |
| Walk through the sample or recover a draft | [Player guide](docs/wiki/Planner.md) |
| Understand decisions, evidence and deferred features | [Design and research](docs/Design.md) |
| Reproduce checks or propose a change | [Contributing](CONTRIBUTING.md) · [Wiki sources](docs/wiki/Home.md) |
| Review validation and launch readiness | [Test record](docs/Verification.md) · [Publishing plan](docs/Publishing.md) · [Changelog](CHANGELOG.md) |

The planned native entry points are `/raidrecall` and a configurable key binding. No minimap button. Native channel permissions, name handling, combat restrictions and saving across game sessions still need Forever testing.
