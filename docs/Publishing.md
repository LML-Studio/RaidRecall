# Distribution planning · Unpublished

The project is in design review. Do not upload the prototype, its mock player data or this repository as a game add-on. No CurseForge project, slug, ZIP, approval, license selection, GitHub release or game version certification is implied by this document.

## Identity

| Item | Decision or proposal |
| --- | --- |
| Public title | Raid Recall – Roster & Recruitment |
| Short name / repository | Raid Recall · [LML-Studio/RaidRecall](https://github.com/LML-Studio/RaidRecall) |
| Proposed project slug | `raid-recall`, unreserved |
| Planned folder / manifest | `RaidRecall/RaidRecall.toc` |
| Proposed namespace / saved data | Local add-on namespace, `RaidRecallDB` with versioned schema |
| Planned binding | Raid Recall → Toggle planner, initially unbound |
| Sole proposed slash command | `/raidrecall` |
| Current artifact | Concept 01 · interactive browser study |
| Proposed first test / package | `0.1.0-alpha.1` · `RaidRecall-0.1.0-alpha.1.zip` only after an actual client build exists |
| Target | WoW Forever. Verify current build and interface before packaging. |

## Draft listing to adapt after native verification

**Summary**

Plan multiple raid teams, pick up recruiting where you left off and bring trusted guests back for the next raid.

**Description**

Raid Recall helps a raid leader see the whole week before opening a single group. Compare planned rosters, check-ins, open roles and reserves across 10-, 20- and 40-player raids.

Choose the team that needs help. Review the saved search, check when you last contacted a suitable guest and prepare a message for one destination. Reuse your regular player pools for the next raid night and collect fresh replies. Review bench rotations before changing the plan.

Open the planner with `/raidrecall` or assign a key under Raid Recall. There is no minimap button.

**Editorial check** — Keep only delivered features before submitting. Replace any unsupported wording with tested limitations. Specify exact client, supported languages, data ownership, migration, known problems and credits. Never present calendar integration, automatic reminders or invitation delivery as available before native validation.

## Artwork and gallery

- [400 × 400 PNG avatar](gallery/avatar.png) · [Vector source](../concept/horn.svg). An original gold horn turns back into an arrow.
- [Project banner](gallery/banner.png) · [Layout source](press.html). The valley and triptych were generated for this concept using OpenAI ImageGen. Original vector, layout and browser audio preview were created for this project. No game art, player data or bundled fonts are included.
- [Raid week](gallery/standards.png) — Locate a vacancy in any of seven teams.
- [Upcoming weeks](gallery/upcoming.png) — Prepare the next set of teams from regular player pools.
- [Recruitment](gallery/recall.png) — Check previous contact before approaching a guest.
- [Full roster](gallery/full.png) — See the last vacancy close without changing attendance.

**Required disclosure for these images** — Concept previews with fictional data and AI-generated background illustrations. No in-game capture. Replace with accurate native views before launch. Confirm rights, license and current [moderation policies](https://support.curseforge.com/support/solutions/articles/9000197279-moderation-policies) before reuse.

## First release gates

1. Verify project ownership and title acceptance, license, English copy and current [submission requirements](https://support.curseforge.com/support/solutions/articles/9000199552-project-submission-guide-and-tips). Confirm the [Blizzard add-on policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534/1). No in-game ads, donation prompts or automatic chat campaigns.
2. Close the [native test matrix](Verification.md). Keep the latest validated Forever build, source commit and tested scenarios with the release. Confirm branch checks and actual merge before tagging. Separate a prototype, a pre-release and a stable release.
3. Assemble a clean distribution directory including only the runtime, licensed assets and necessary notices. Use one top-level folder with matching manifest. Exclude screenshots, drafts, diagnostics, website files, repository metadata, test data and settings. Check the [WoW packaging guidance](https://support.curseforge.com/support/solutions/articles/9000196615-known-issues).
4. Compare every path and SHA-256 against a separately prepared distribution. Check references, directory case, CRCs, clean extraction, upgrade and rollback. Retest from that exact archive. Link release notes to the same build and verify any published download by reading back its hash.
5. Choose the actual [CurseForge file type](https://support.curseforge.com/support/solutions/articles/9000197242-file-project-types-and-additional-fields) and verified game version. Select third-party distribution intentionally. The current mandate ends at preparation. A merged pull request is independent of platform submission and moderation.
