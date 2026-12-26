# LITTLE RUMOUR — Scoring & Timing Spec

## 1. Base Profile (`ScoringProfile`)
| Event | Points |
| :--- | :---: |
| Direct drop | `50` |
| Perfect drop bonus | `+50` |
| Swoop whisper | `25` |
| Rumor hop | `130` |
| Set-piece | `500` |
| Environmental gag | `75` |
| Finale | `500` |
| Par time | `150 s` |
| Time bonus | `5 / s` under par (never negative) |
| Crown thresholds | `1: 1500` · `2: 2500` · `3: 4000` |
| Perfect window | `0.20 s` |
| Good window | `0.40 s` |

## 2. Calibration Baseline
- `10` direct drops × `50` = `+500`
- `9` rumor hops × `130` = `+1170`
- `1` set-piece × `500` = `+500`
- `1` finale × `500` = `+500`
- Total = `2,670` (`2 Crowns`). A full 3-set-piece run with perfect drops reaches `~4,170` (`3 Crowns`).

## 3. Single Source of Truth
`ScoreMath.compute(events, profile, modifier, elapsed)` returns a `ScoreBreakdown` consumed by HUD, Pigeon Ledger, Daily Crumb card, and career totals. Per-level `ScoringModifier` resources override multiplier, par time, perfect/good windows, thresholds, and hints without code edits.
