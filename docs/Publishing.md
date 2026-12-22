# Distribution planning · 0.1.0-alpha.3

This page prepares the compact planner alpha for Forever. A source revision, an installable archive, a tagged release and an approved listing have separate checks. A public download, a reserved slug and native certification are all unconfirmed here.

## Identity

| Item | Decision or proposal |
| --- | --- |
| Public title | Raid Recall – Roster & Recruitment |
| Short name / repository | Raid Recall · [LML-Studio/RaidRecall](https://github.com/LML-Studio/RaidRecall) |
| Proposed project slug | `raid-recall`, unreserved |
| Folder / manifest | [RaidRecall/RaidRecall.toc](../RaidRecall/RaidRecall.toc) |
| Data | `RaidRecallDB`, schema 1 per character |
| Entry points | `/raidrecall` and **Raid Recall → Toggle Raid Recall**, initially unbound |
| Toggle / named frames | `RaidRecall_Toggle`, `RaidRecallPlanner`, `RaidRecallRecruitDock`, `RaidRecallDialog` |
| Source version / intended filename | `0.1.0-alpha.3` · `RaidRecall-0.1.0-alpha.3.zip` |
| Target | WoW Forever 1.60.1.71542, interface 16001. Recheck before distribution. |
| Revision | Record the exact source commit and archive SHA-256 with the candidate. |

## Listing drafts

Use the following English copy only after reviewing the [native checks](Verification.md). Match the client build, languages and disclosures to the evidence before uploading.

### Summary

Manage seven raid teams, share open roles with your guild and sign up for a starting spot or the bench.

### Description

Raid Recall helps your guild coordinate four Barrow Deeps groups, two Hyjal Summit teams and an Onyxia raid in WoW Forever. Compare planned seats, attendance and reserves across the week. Paste sign-ups, preview the assignments and move players between groups in your plan.

A team short on healers? Save the role, class or specialization. Keep the search open in a small window while you play. Review a former guest's last contact before reaching out. You choose one destination and press Enter in game chat to send. A separate **Invite now** confirmation can request a live group invitation when permitted.

Prepare another week from standing player pools. Record replies, place available players and review bench suggestions. Install across the guild for in-game applications. Managers can enter other players manually. The guild master assigns managers per team. Share open roles and counts over in-game add-on messages. Plans, guest visits and contact details are saved per character. The add-on does not store whisper text or send automatic reminders. There is no Discord or calendar synchronization.

Install the **RaidRecall** folder under `_forever_/Interface/AddOns/` while the game is closed. Use `/raidrecall` or assign **Toggle Raid Recall** in Key Bindings. There is no minimap button. Settings include reduced motion, sound controls, opaque windows and a choice of languages. English is the default. Partial translations cover French, Spanish, German, Brazilian Portuguese, Russian and simplified and traditional Chinese. Font coverage depends on your client.

### Changelog

Compact planner alpha. The raid board groups seven teams beside a single team view. The roster and reserve list keep related controls together. On login, in-game messages can refresh the board and retry pending applications. Check the [guild guide](Guild.md) before managing a shared team. This build retains the first alpha's per-character save format. Browser concept data does not transfer. Keep your settings when replacing the add-on folder.

## Reproduce the source package

From a clean checkout with Python 3.10 or later, run `python tests/package.py` at the repository root. It reads only committed runtime files at HEAD and creates `dist/RaidRecall-0.1.0-alpha.3.zip`. The build refuses to overwrite an existing ZIP. Preserve it outside the output directory before rebuilding. Each entry must match the working copy byte for byte, including LF line endings. The script checks file hashes after compression. Different compression libraries may change the hash of the entire ZIP. Extract a fresh copy and repeat the [Lua checks](../CONTRIBUTING.md#run-the-checks) from its parent directory with the original test scripts.

## Artwork and gallery

The following [weekly overview](gallery/alpha-hover2.png), [saved search](gallery/alpha-resume.png), [detached window](gallery/alpha-mini.png), [trusted guest](gallery/alpha-profile.png) and [completed team](gallery/alpha-closed.png) are offline layouts derived from the alpha's Lua and media. Use them to plan the corresponding client captures. The earlier browser mock-ups below document the original study.

- [400 × 400 PNG avatar](gallery/avatar.png) · [Vector source](../concept/horn.svg). An original gold horn turns back into an arrow.
- [Project banner](gallery/banner.png) · [Layout source](press.html). The valley and triptych were generated for this concept using OpenAI ImageGen. Original vector, layout and browser audio preview were created for this project. No game art, player data or bundled fonts are included.
- [Runtime media](../RaidRecall/Media) — The horn and raid banners use the project artwork above. The add-on also includes original panel and highlight textures and three synthesized sound cues. Text uses client fonts. No font files are bundled.
- [Raid week](gallery/standards.png) — Locate a vacancy in any of seven teams.
- [Upcoming weeks](gallery/upcoming.png) — Prepare the next set of teams from regular player pools.
- [Recruitment](gallery/recall.png) — Check previous contact before approaching a guest.
- [Full roster](gallery/full.png) — See the last vacancy close without changing attendance.

**Disclosure for gallery previews** — Concept previews with fictional data and AI-generated background illustrations. No in-game capture. Replace with accurate native views before launch. Confirm rights, license and current [moderation policies](https://support.curseforge.com/support/solutions/articles/9000197279-moderation-policies) before reuse.

## Before public distribution

1. Verify project ownership and title acceptance, license, English copy and current [submission requirements](https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips). Confirm the [Blizzard add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534/1). No in-game ads, donation prompts or automatic chat campaigns.
2. Close the [native test matrix](Verification.md). Keep the latest validated Forever build, source commit and tested scenarios with the release. Confirm branch checks and actual merge before tagging. Separate a prototype, a pre-release and a stable release.
3. Assemble a clean distribution directory including only the runtime, licensed assets and necessary notices. Use one top-level folder with matching manifest. Exclude screenshots, drafts, diagnostics, website files, repository metadata, test data and settings. Check the [WoW packaging guidance](https://support.curseforge.com/support/solutions/articles/9000196615-known-issues).
4. Compare every path and SHA-256 against a separately prepared distribution. Check references, directory case, CRCs, clean extraction, upgrade and rollback. Retest from that exact archive. Link release notes to the same build and verify any published download by reading back its hash.
5. Choose the actual [CurseForge file type](https://support.curseforge.com/support/solutions/articles/9000197242-file-project-types-and-additional-fields) and verified game version. Select third-party distribution intentionally. A merged pull request is independent of platform submission and moderation.
