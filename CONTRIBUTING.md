# Contributing to Raid Recall

## First review

Open [the offline study](concept/index.html) from a local copy and use only invented characters. Read the [week scenarios](docs/Design.md) before proposing a feature. Check existing issues and open pull requests first. State which team, which date and which decision became faster or safer.

## Check a change

The prototype has no installed dependencies. To run the browser checks use Node 22, Microsoft Edge and Playwright Core 1.55.0 available to Node. For a disposable checkout run the following from the repository root.

```sh
npm install --no-save --package-lock=false --ignore-scripts playwright-core@1.55.0
node --check concept/planner.js
node --check concept/recurrence.js
node tests/concept.cjs
node tests/links.cjs
git diff --check
```

Use `node tests/concept.cjs --render` only when intentionally refreshing [the gallery](docs/gallery). Inspect each image, especially clipped text, keyboard focus, long names, the transition from open to full and the narrow layout. Browser rendering depends on local font metrics. Keep dated evidence for any future game test separate.

## Pull requests

Branch from current main using the `codex/` prefix. Keep one change in flight for each scope. Document impact, a comparison with fictional fixtures, checks, known limitations and a rollback. Review the exact diff and branch checks before merging, then verify main. The current owner workflow permits prompt merging of reviewed project PRs. Respect branch protection and never represent self-review as another person's approval.

Do not include real rosters, chat, personal data, game settings, copied game art, credentials or external tracking. English is the current public language. Keep native UI strings localizable when implementation begins. Use the [release checklist](docs/Publishing.md) separately. License selection is pending.
