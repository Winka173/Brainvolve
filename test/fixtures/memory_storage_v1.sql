-- Schema emitted by the checkpoint build (bb15f83).
PRAGMA user_version = 1;
CREATE TABLE memory_sessions (
  sequence INTEGER PRIMARY KEY,
  id TEXT UNIQUE NOT NULL,
  seed INTEGER NOT NULL CHECK (seed BETWEEN 1 AND 2147483646),
  generator_version INTEGER NOT NULL,
  score_version INTEGER NOT NULL,
  tier TEXT NOT NULL,
  self_paced INTEGER NOT NULL CHECK (self_paced IN (0, 1)),
  rounds TEXT NOT NULL CHECK (length(rounds) <= 512 AND json_valid(rounds)),
  round_count INTEGER NOT NULL CHECK (round_count BETWEEN 0 AND 5),
  completed_ms INTEGER,
  CHECK ((round_count = 5) = (completed_ms IS NOT NULL))
) STRICT;
CREATE UNIQUE INDEX memory_one_active ON memory_sessions ((1))
WHERE completed_ms IS NULL;
CREATE INDEX memory_completed_by_sequence ON memory_sessions (sequence DESC)
WHERE completed_ms IS NOT NULL;
INSERT INTO memory_sessions VALUES
(1, '11111111111111111111111111111111', 1, 1, 1, 'starter', 1, '[[3,4,7],[],[],[],[]]', 5, 1720000000000),
(2, '22222222222222222222222222222222', 2, 1, 1, 'starter', 0, '[[1,2]]', 1, NULL);
