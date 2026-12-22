# Contributing to Raid Recall

Read the [player guide](docs/wiki/Planner.md) before proposing a change. Check [issues](https://github.com/LML-Studio/RaidRecall/issues) and [open pull requests](https://github.com/LML-Studio/RaidRecall/pulls) first. State which team, date and decision became faster or safer. Reproduce problems with fictional characters. See [verification](docs/Verification.md) for the evidence to collect.

## Runtime map

The [manifest](RaidRecall/RaidRecall.toc) targets WoW Forever and loads Lua files in order. The [binding](RaidRecall/Bindings.xml) and the slash command use the same toggle. There is no required external add-on.

| File | Responsibility |
| --- | --- |
| [Core](RaidRecall/Core.lua) | Server-week dates, team identity, assignment, safely reading values, per-character schema |
| [Locale](RaidRecall/Locale.lua) | English string keys, optional translations and raw identity labels |
| [UI](RaidRecall/UI.lua) | Reusable controls, pointer feedback, windows, scaling, confirmations and sound |
| [Roster](RaidRecall/Roster.lua) | Sign-up preview, manual group snapshot, assignments, history and bench suggestions |
| [Recruit](RaidRecall/Recruit.lua) | Seat drafts, pinned search, guest visits, contacts, chat preparation and guarded invitation attempts |
| [Schedule](RaidRecall/Schedule.lua) | Recurring pools, per-date copies, replies and placement |
| [Guild](RaidRecall/Guild.lua) and [Permissions](RaidRecall/Permissions.lua) | Authoritative local guild roster, team policy and bounded transport |
| [Exchange](RaidRecall/Exchange.lua) | Snapshot fragments, private signup decisions and separate live raid checks |
| [Presence](RaidRecall/Presence.lua) | Version evidence, timeout handling and targeted return checks |
| [Community](RaidRecall/Community.lua) | Member board, management routes, signup decisions and isolated local preview |
| [Referrals](RaidRecall/Referrals.lua) | Opt-in dungeon suggestions, expiry and draft review |
| [Main](RaidRecall/Main.lua) | Add-on load, navigation, week views, settings and toggle |

Keep localization out of persisted role and status keys. Preserve full names, including spaces and surnames. Avoid private message capture, unattended actions and modifications to unrelated game settings. Keep the distinction between a planning action, a chat draft and a real invitation visible in both code and copy.

## Run the checks

From the repository root, run each Lua test in a fresh Lua 5.1 process. Replace `lua5.1` below with the name of your Lua 5.1 executable. The tests use local fixtures and mock game services. Node runs the local link and avatar checks.

```sh
for test in tests/*.lua; do lua5.1 "$test" || exit 1; done
node tests/links.cjs
git diff --check
```

### Browser concept only

The offline [browser study](concept/index.html) has no installed dependencies. To run the browser checks use Node 22, Microsoft Edge and Playwright Core 1.55.0 available to Node. For a disposable checkout run the following from the repository root.

```sh
npm install --no-save --package-lock=false --ignore-scripts playwright-core@1.55.0
node --check concept/planner.js
node --check concept/recurrence.js
node tests/concept.cjs
```

Use `node tests/concept.cjs --render` only when intentionally refreshing [the gallery](docs/gallery). Inspect each image, especially clipped text, keyboard focus, long names, the transition from open to full and the narrow layout. Browser rendering depends on local font metrics. Keep dated evidence for any future game test separate.

## Pull requests

Branch from current main using the `codex/` prefix. Keep one change in flight for each scope. Document impact, a comparison with fictional fixtures, checks, known limitations and a rollback. Review the exact diff and branch checks before merging, then verify main. Respect branch protection and never represent self-review as another person's approval.

Keep real rosters, private chat, account data, credentials, game settings and copied game art out of commits, issues and attachments. Use English for public copy and keep UI strings localizable. The [packaging checklist](docs/Publishing.md) covers the standalone distribution, media credits and pending license decision.
