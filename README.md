![Raid Recall — Roster & Recruitment](docs/gallery/banner.png)

# Raid Recall – Roster & Recruitment

**Three raids, seven teams, one week.** Find the group missing a healer, reopen its saved announcement and review previous attempts to contact a guest before reaching out.

**WoW Forever only · 0.1.0-alpha.3 · Source build.** [Preview the alpha](#preview-the-alpha) · [Install the add-on](docs/wiki/Planner.md#install-update-or-roll-back) · [Guild setup and signups](docs/Guild.md) · [Validation still needed in Forever](docs/Verification.md)

Guild members can publish or receive raid information according to their **team permissions**. On login, the add-on can sync published needs and retry pending applications with other clients in the game. **Invite now** can request a live group invitation. Ordinary chat messages require you to review the destination and press Enter.

The turquoise marker follows the selected team. The gold button shows its main action. On a 1440p display, the planner starts at about 1,140 × 621 pixels. Saved zoom takes priority within display limits.

## Start with one team

1. Get the source with **Code → Download ZIP** on GitHub and extract it. With WoW closed, copy only the inner [RaidRecall folder](RaidRecall) into `_forever_/Interface/AddOns/`. Check for `AddOns/RaidRecall/RaidRecall.toc`, start Forever and enable **Raid Recall**.
2. Type `/raidrecall`. **Members** can open an announced team on **Raid board**, select a role and choose **Core**, **Bench** or **Either**. A signup has to reach the leader before they can place you.
3. **Guild masters** open **Raid board → Permissions** for a team. Select the officer ranks or people who run it. **All seven teams** requires a second confirmation.
4. **Managers** choose **Hyjal B → Manage team** on the board. Unguilded planners can use **Raid week**. Choose a future date and an empty seat. Select **Healer**, leave the name blank and use **Save & recruit**.
5. Use **Detach** for a small recruitment window. **Planner** takes you back to that opening. To share team needs with equipped guild members, use **Raid board → Publish**. Use **Update board** after a change.

**Coming back next week?** In **Upcoming**, choose **Save all lineups** to add regulars and reserves to their team pools. Select a future week and choose **Prepare teams**. Each team gets its own list with fresh replies. You decide who to contact and who gets a seat.

[Sample import](docs/wiki/Planner.md#build-a-lineup) · [Installation and recovery](docs/wiki/Planner.md#install-update-or-roll-back) · [Report a problem](https://github.com/LML-Studio/RaidRecall/issues)

## Controls

| Goal | Control |
| --- | --- |
| Compare teams | With access to all seven teams, choose **Raid week** → **Ledger**. Return to **Standards** to pick a raid by sight. |
| Switch from Barrow Deeps D to Hyjal B | Select the team in the strip. Keep working in the same tab. |
| Use an existing sign-up sheet | **Roster** → **Paste list** → **Preview list**. Check skipped names and reserves before adding. |
| Check an arrival or correct a mistake | Use **+** beside a player or **Next check-in**. Open **History** to correct a record. |
| Fill a seat | Review **Bench** for a compatible reserve or check **Trusted PUGs** for a previous guest. |
| Move, resize or recover a panel | Drag the horn or title. Scroll there or use **− / +** to zoom. **Settings → Reset windows** restores automatic sizing. |
| Open or hide the planner | Use `/raidrecall` or assign **Toggle Raid Recall** in Key Bindings. No minimap button. |

We recommend installing Raid Recall across the guild. A manager can still enter players manually. Roster names, attendance history, contacts and guest notes stay on the planner's character. Published counts and requests travel separately through [in-game messages](docs/Guild.md#what-travels). No external service is required.

English is the default. Translations cover French, German, Spanish, Brazilian Portuguese, Russian and Chinese (simplified and traditional). Untranslated text stays in English. Client fonts and network behavior need in-game checks.

## Preview the alpha

These **offline renders of the Lua layout** use fictional players, illustrative scenery and substitute fonts. They show the add-on's controls and textures. Native rendering and input in Forever still need a field test.

**Guild member** · Hyjal A needs a tank and a healer. The application for a bench spot is still queued. The French layout shows both the open seats and the player's own status.

[![A member reviews two openings on Hyjal A and a queued signup](docs/gallery/guild-member.png)](docs/gallery/guild-member.png)

[Guild master permissions](docs/gallery/guild-permissions.png) · [Check versions and the last response](docs/gallery/guild-versions.png)

**Personal planner** · The unguilded view opens on seven teams. A manager can also use the private planner on teams they manage.

[![The raid week with the cursor over Hyjal and six open seats across seven teams](docs/gallery/alpha-hover2.png)](docs/gallery/alpha-hover2.png)

[Resume an opening](docs/gallery/alpha-resume.png) · [Review a trusted guest](docs/gallery/alpha-profile.png) · [Keep a single draft on screen](docs/gallery/alpha-mini.png) · [Check the full team](docs/gallery/alpha-closed.png) · [Plan forty seats](docs/gallery/alpha-forty.png) · [Prepare another week](docs/gallery/alpha-schedule.png)

<details>
<summary>Explore the original browser concept</summary>


The gallery below shows **browser mock-ups with fictional data and AI-generated scenery**. The installed alpha has its own controls and starts without sample players. [Open the browser study locally](concept/index.html) and follow the [concept walkthrough](docs/wiki/Concept.md) to compare the two layouts without a game client.

[![Seven fictional teams on three raid standards, with a role next to each open seat](docs/gallery/standards.png)](docs/gallery/standards.png)

[![Concept of four upcoming weeks and a reusable pool of players for Hyjal A](docs/gallery/upcoming.png)](docs/gallery/upcoming.png)

| [Weekly ledger](docs/gallery/ledger.png) | [Team roster](docs/gallery/roster.png) |
| --- | --- |
| [![Seven rows comparing server time, planned seats, actual check-ins and reserves](docs/gallery/ledger.png)](docs/gallery/ledger.png) | [![Barrow Deeps D with six players checked in and two unfilled seats](docs/gallery/roster.png)](docs/gallery/roster.png) |
| Compare attendance and bench coverage across raids. | Check players in and rearrange the plan without moving the live raid. |
| [Open seat](docs/gallery/recruit.png) | [Private follow-up](docs/gallery/recall.png) |
| [![A tank vacancy with an announcement draft and a former guest](docs/gallery/recruit.png)](docs/gallery/recruit.png) | [![Two shaman candidates distinguished by their full names and contact history](docs/gallery/recall.png)](docs/gallery/recall.png) |
| Save a draft, reload and return to that team. | Check who was contacted before taking another step. |

Friday example in the study — [39 planned, 37 present](docs/gallery/recall.png) → review a guest → [40 planned, still 37 present](docs/gallery/full.png). Assigning a seat closes the need. Only a separate check-in changes attendance.

</details>

## Project guide

- [Field guide](docs/wiki/Home.md) and [design research](docs/Design.md)
- [Contributing and running tests](CONTRIBUTING.md) and [Forever verification checklist](docs/Verification.md)
- [Changelog](CHANGELOG.md) and [packaging, credits and listing drafts](docs/Publishing.md)
