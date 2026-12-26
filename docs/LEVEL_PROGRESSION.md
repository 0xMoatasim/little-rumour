# LITTLE RUMOUR — Level Progression & World Registry

## 1. Rules (`ProgressionManager`)
- Level 1 (`sunlit_old_town`) starts `unlocked = true`.
- Completing level `N` sets level `N + 1` `unlocked = true`.
- `selectable = unlocked && !coming_soon`. Coming-soon levels may be marked unlocked internally after clearing the previous level, but remain unclickable until shipped.
- Replaying never relocks anything.
- Aggregates: `best_score = max`, `best_time_sec = min`, `crowns = max`, `badges` / `collectibles` = set union.
- `selected_level` cannot point at a locked or coming-soon level; falls back to Level 1 (`sunlit_old_town`).

## 2. Registry Validation (`WorldRegistry.validate()`)
Verifies:
- Unique `LevelEntry.id` values
- Contiguous `order` (`1..N`)
- `unlock_requires` matching the previous level's `id` (empty on Level 1)
- No skip paths (`unlocked_by_default` disallowed for `order > 1`)
