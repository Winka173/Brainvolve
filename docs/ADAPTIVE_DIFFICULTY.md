# Adaptive difficulty

## Memory Grid recommendation

A player continues to choose a difficulty manually. After enough completed self-paced Memory Grid sessions, the setup screen optionally offers an adjacent difficulty and explains whether the suggestion reflects recent strong results or repeated difficulty. Applying the suggestion selects the tier and self-paced play. The recommendation survives restart because the app derives it from the saved inputs. Timed runs, practice and incomplete runs are excluded. [Rules](../lib/games/memory/memory_difficulty_advisor.dart) · [Browser replay](../tools/qa/memory_adaptive_smoke.py)

Policy version 1 reads up to six newest completed comparable runs. Evidence begins with the newest tier, then stops at a prior tier change. Each session's adjusted recall fraction is its hits minus false choices divided by total marked cells, clamped to zero through one. Weights decrease by 0.72 for each older session. Three comparable results and an estimate of 90% or higher can raise difficulty one tier. Three comparable results with an estimate of 62% or lower, or two consecutive results at or below 30%, can lower it one tier. The gap between thresholds and the required fresh evidence after a tier change help prevent oscillation.

The current presets change board dimensions and target count. Self-paced response stays available. No personal ability score is displayed. These thresholds are design values for the reference and require human playtesting against the specified target success range.

## Quick Addition recommendation

Quick Addition reads up to six completed decks in recency order and stops at the first tier change. It takes up to three distinct seeds from that tier, replaying the stored inputs to count correct answers. Promotion requires at least 90% correct in each of three decks. Recovery requires at most half correct in each of the latest two distinct decks. The suggestion is limited to an adjacent tier. Scored skips count as questions without correct answers. Practice, temporary play and incomplete records supply no evidence.

The suggested tier applies only when the player opts in. The manual controls remain available. Starter has 12 one-digit questions and Standard has 16 two-digit questions with a different carry distribution. Chrome solved all 36 Starter questions before reload, applied and manually overrode the Standard suggestion, then completed 32 skips to exercise recovery to Starter. The thresholds are reference design values and need human calibration. [Arithmetic rules](../lib/games/math/addition_difficulty_advisor.dart) · [Browser replay](../tools/qa/quick_addition_adaptive_smoke.py)

## Remaining production requirements

The directive also requires game-specific skill and uncertainty models, assistance-aware observations, recommendation diversity, explained longer plans, manual accessibility overrides, recovery behavior across the full catalog and player simulations that establish convergence. Both implemented policies still need target-rate calibration. [Production spec](../COGNIVIA_MASTER_PROMPT.md#12-adaptive-difficulty-and-training-recommendation)
