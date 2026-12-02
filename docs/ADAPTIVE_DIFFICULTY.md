# Adaptive difficulty

## Memory Grid recommendation

A player continues to choose a difficulty manually. After enough completed self-paced Memory Grid sessions, the setup screen optionally offers an adjacent difficulty and explains whether the suggestion reflects recent strong results or repeated difficulty. Applying the suggestion selects the tier and self-paced play. The recommendation survives restart because the app derives it from the saved inputs. Timed runs, practice and incomplete runs are excluded. [Rules](../lib/games/memory/memory_difficulty_advisor.dart) · [Browser replay](../tools/qa/memory_adaptive_smoke.py)

Policy version 1 reads up to six newest completed comparable runs. Evidence begins with the newest tier, then stops at a prior tier change. Each session's adjusted recall fraction is its hits minus false choices divided by total marked cells, clamped to zero through one. Weights decrease by 0.72 for each older session. Three comparable results and an estimate of 90% or higher can raise difficulty one tier. Three comparable results with an estimate of 62% or lower, or two consecutive results at or below 30%, can lower it one tier. The gap between thresholds and the required fresh evidence after a tier change help prevent oscillation.

The current presets change board dimensions and target count. Self-paced response stays available. No personal ability score is displayed. These thresholds are design values for the reference and require human playtesting against the specified target success range.

## Remaining production requirements

The directive also requires game-specific skill and uncertainty models, assistance-aware observations, recommendation diversity, explained longer plans, manual accessibility overrides, recovery behavior across the catalog and player simulations that establish convergence. The current policy is a Memory Grid mechanism. [Production spec](../COGNIVIA_MASTER_PROMPT.md#12-adaptive-difficulty-and-training-recommendation)
