# Training engine

The Train destination opens Daily Training. The local plan picks three eligible reference games with different primary skills. Each dated activity has a versioned seed, selectable skip or replace, and an exact checkpoint link. The starter plan uses self-paced scoring. [Daily Training policy](DAILY_TRAINING.md) · [Mode compatibility](GAME_FRAMEWORK.md)

Memory Grid and Quick Addition offer opt-in adjacent difficulty suggestions from comparable completed attempts. Each policy uses its own accuracy evidence. Selecting a suggestion updates the next session's setup, and manual difficulty stays available. [Adaptive scoring and recommendation](ADAPTIVE_DIFFICULTY.md)

Training setup records an optional goal and an optional 3-, 6- or 10-minute target. Setup and Train both show a free game suggestion based on those choices. A brief Logic preference offers Pattern Matrix, while a regular Logic preference offers Logic Grid. The target expresses the player's preferred time. The app records scores and retains exact game checkpoints independently of the suggested time. Daily Training keeps the same versioned three-activity schedule. [Recommendation policy](../lib/features/training/training_preferences.dart) · [First-run audit](PRODUCTION_AUDIT.md#aud-041)

Training setup and Train open an optional self-paced arithmetic assessment. Its results remain separate from practice, adaptive recommendations and progression. Additional plan types, time-budgeted schedules, cross-game adaptive prescriptions, wider assessment coverage, challenge scheduling, rest days, optional reminders and production campaigns remain open. [Assessment scoring](SCORING_MODEL.md#arithmetic-assessment) · [Release checklist](RELEASE_CHECKLIST.md)
