# Agents on the package

- **Type:** decision
- **Status:** decided; they start after the 3.0 preview is out
- **Who:** the owner (Hugo); written up by his assistant
- **Revisit if:** agents' PRs pile up unreviewed, they often have nothing to do, or contributors find the bot's tone or pace unwelcome

## Context
AI agents already maintain the owner's other Flutter package, [drag_select_grid_view](https://github.com/hcbpassos/drag_select_grid_view), as the bot account `lgtmato`. This package gets the same setup.

## Outcome and why
- **The same rules as there,** copied from its `.sprinkler/` and adapted: agents open issues and PRs, never release, and merge only their own PRs once the owner approved them. Why each rule is as it is: [its log](https://github.com/hcbpassos/drag_select_grid_view/tree/master/.sprinkler/log).
- **Building on a contributor's PR is the owner's,** never the agents': [the reasons and the process](https://github.com/hcbpassos/drag_select_grid_view/blob/master/.sprinkler/log/2026-12-19-building-on-contributor-prs.md).
- **They start after `3.0.0-dev.1`:** until then the owner and his assistant are changing every line.
- **No first work, unlike there:** Flutter, the dependencies, CI and `AGENTS.md` are already up to date. Reports about the preview come first, and new features wait for 3.0.0.
- **Time:** at most about 6 hours a week, as much as drag_select_grid_view then gets (24 before). Two small packages don't need more.

## Links
[`.sprinkler/rules.md`](../rules.md), [`.sprinkler/tick.md`](../tick.md), [`.sprinkler/project.yml`](../project.yml)
