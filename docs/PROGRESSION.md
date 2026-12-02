# Journey progression

Each completed scored session creates one local experience entry from its stable game and session IDs. Practice and incomplete sessions are absent from the ledger. Completing the same session again, retrying after a lost response, or restoring the same game backup leaves the original award intact.

Policy v1 awards 10 XP for each completion up to 50 XP per UTC day. UTC fixes the day at the recorded completion instant. All attempts remain playable after the cap. Beyond the cap, each completion still records the relevant skill family and adds zero XP. When upgrading or importing older results, the app awards missing entries in order of completion time, game ID and session ID. Existing entries keep their award.

Level 1 starts at 0 XP, level 2 at 50 XP, and level 3 at 120 XP. Further level increments grow by 20 XP each level. The Journey route shows the current level, progress toward the next level and the independent first-completion and three-skill milestones. Mind Garden opens directly from Journey and uses its separately persisted milestone inventory.

The initial implementation covers local experience and two earned milestones. Version 6 backups also transfer awards whose source sessions were later replaced. An import preserves existing awards and applies the same UTC cap. The complete mastery tree, campaign progression, reminders, collections and broader progression balancing remain open. [Policy code](../lib/features/journey/training_progress.dart) · [Persistence](STORAGE_AND_MIGRATIONS.md) · [Production spec](../COGNIVIA_MASTER_PROMPT.md#14-progression-and-mind-garden)
