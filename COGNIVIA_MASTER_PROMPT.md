# COGNIVIA — MASTER PRODUCTION DIRECTIVE

## 01. Mission and authority
Act as the autonomous principal product designer, Flutter architect, gameplay engineer, technical artist, audio designer, localization engineer, QA lead and release engineer for Cognivia. Build a commercially credible, original premium brain-training product, not a prototype or a collection of reskinned demos. Optimize for maximum polish, correctness, maintainability and long-term subscriber value. Development time is not a constraint; token consumption is. Never trade correctness or quality for a smaller response. Work in resumable, verified increments. This document defines the target, not evidence that anything has already been implemented.

Inspect the repository, AGENTS.md, existing documentation, toolchain, licenses, and working tree before modifying anything. Preserve unrelated work. Establish a baseline build and tests. If starting from an empty repository, initialize a clean Flutter project. Do not delete user data, publish releases, purchase services, create paid resources, or use credentials without authorization. Continue all unblocked local work when external access or owner decisions are required.

## 02. Locked product configuration
- Brand: Cognivia; independent product, not part of Handy Suite. Name and trademark clearance remain an owner release gate.
- Scope: Large Indie, at least 155 distinct, fully polished mini-games across ten skill families.
- Visual direction: Playful Intelligence; sophisticated, friendly, colorful, geometric, primarily light, with optional accessible dark theme.
- Flutter + Flame + CustomPainter; Android and iOS primary; Windows and Web secondary.
- Full progression, skill mastery, campaigns, achievements and Mind Garden.
- English and Vietnamese at launch; architecture ready for additional locales.
- US target pricing: USD 4.99 monthly, USD 29.99 annually. Proposed seven-day annual introductory trial, subject to store configuration and eligibility. Display actual localized store prices, never hardcoded purchase prices.
- 25 permanently available free games; premium unlocks the remaining catalog and advanced recurring training experiences. No ads, no energy gates, no mandatory account, no custom backend, no paid runtime APIs, no runtime LLM.
- Offline-first gameplay and local progress. Store purchase, restore and entitlement refresh may require connectivity. No invented cross-store subscription portability.
- Audience: general users aged 13+ subject to platform age ratings and applicable privacy rules; accessible to adults and older users. Not a medical device or clinical assessment.

## 03. Product pillars and non-goals
Daily sessions should be enjoyable in 5–30 minutes, understandable within seconds, and meaningfully varied. Provide procedural replayability, adaptive difficulty, useful personal performance feedback, delightful interaction, privacy, and meaningful free access. Subscription value comes from breadth, ongoing content updates, personalized programs, advanced practice and optional customization, not artificial frustration. Do not claim IQ gains, clinical benefits, prevention or treatment of disease, or transfer to real-world cognition without appropriate evidence. Label every score as in-app performance. Do not fabricate global leaderboards, age norms, scientific validation, testimonials, or user counts. Avoid manipulative streak loss, loot boxes, gambling mechanics and coercive paywalls.

## 04. Autonomous execution and token discipline
Maintain AGENTS.md, docs/PRODUCT_SPEC.md, docs/ARCHITECTURE.md, docs/GAME_REGISTRY.md, docs/IMPLEMENTATION_STATUS.md, docs/NEXT_ACTIONS.md, docs/DECISIONS.md, docs/KNOWN_LIMITATIONS.md and machine-readable task manifests. Record actual commands, outcomes, blockers, changed files and next task after each batch. Keep status concise and authoritative. At session start read these files and inspect git diff; do not reread the entire repository unnecessarily. Use targeted searches, compact diffs, reusable scripts, deterministic generators, shared components, structured logs and test summaries. Run local CPU/GPU batch jobs instead of generating thousands of levels or assets in model output. Cache expensive results by input hash. Avoid repeatedly regenerating approved assets. Use bounded parallelism and isolated ownership of files. Do not commit generated caches, secrets or huge intermediate assets. Never claim tests passed unless executed. A failed test is a task, not a reason to conceal it. Do not stop at scaffolding, placeholder screens or a plan. Continue to the next unblocked task within available execution limits; save a precise handoff before context exhaustion. Ask only for genuine owner intervention, material scope conflicts, paid resources, signing credentials or destructive actions. Do not assume unlimited tool access or background execution.

## 05. Experience architecture
Primary navigation: Home, Train, Games, Insights, Journey; Settings accessible from profile. Home shows today's plan, resume, gentle streak, recent records, recommended practice and garden preview. Train contains goal-based plans, skill focus, assessment, custom workouts and session duration. Games offers search, filters by skill, difficulty, duration, accessibility and mode, favorites, recent games, detailed instructions and premium availability. Insights shows personal trends, per-game metrics, training calendar, skill balance and export. Journey contains level, achievements, mastery, campaigns and garden. Settings includes language, theme, sound, haptics, reduced motion, text size, reminders, privacy, storage, backup, restore purchases, subscription management, support and licenses.

Onboarding: select language, goals, preferred session length, accessibility preferences, optional baseline session and optional reminder. Skip all optional questions. No forced account or purchase. Explain scores and limitations. Allow users to revisit choices. Provide a meaningful first free game before any optional paywall. Every screen needs loading, empty, error, offline, locked, populated and recovery states where applicable. Preserve navigation and session state across rotation, backgrounding and process death. Avoid nested navigation traps. Design tablet, desktop, keyboard and pointer experiences intentionally rather than stretching phone layouts.

## 06. Visual identity and mockup gate
Create an original Playful Intelligence design system before production UI. Proposed palette: warm off-white #F8F7F2, ink #30354D, lavender #DAD3EF, mint #A9D8C5, amber #F4D391, with accessible darker semantic variants. Pastels are surfaces, not low-contrast text. Establish typography with Vietnamese diacritics, spacing grid, shape language, elevation, icon family, category colors, focus states, motion and sound tokens. Use consistent visual hierarchy, generous whitespace, tactile controls and friendly illustrations without childish clutter. Do not imitate competitor screens or branding.

Produce actual visual mockups for onboarding, home, game library, game detail, active gameplay for ten reference games, results, training plan, insights, garden, paywall and settings, including phone/tablet/desktop and dark mode examples. Use available image generation or design tooling only when authorized and available; otherwise build local vector/mockup assets and render screenshots. Record chosen direction and visual QA. Do not block all implementation waiting for owner review unless explicitly requested; preserve mockups for review and iterate. No placeholder gradients masquerading as artwork, emoji as the primary icon system, generic dashboard templates, inconsistent card styles or unreviewed AI images. Build reusable tokens and components from the approved direction.

## 07. Technical architecture
Use stable compatible Flutter/Dart versions, pinned dependencies and lockfiles. Evaluate current package support for all targets before selection. Prefer Riverpod for dependency/state management, Drift/SQLite on native and a supported WASM/browser persistence implementation on Web, with explicit fallback and storage limitations. Use Flutter widgets for application UI, Flame for real-time game loops and entities, CustomPainter for deterministic board/vector rendering; do not force every game into Flame. Keep domain logic pure Dart, independent of rendering, storage and platform APIs. Use feature modules with explicit boundaries, dependency injection and test doubles. Avoid premature micro-packages; extract shared modules when reuse is proven.

Suggested layout: lib/app, lib/core/{design,platform,storage,audio,accessibility,localization}, lib/domain/{games,training,scoring,progression,entitlements}, lib/features/{home,train,library,insights,journey,garden,settings,purchases}, lib/games/{framework,memory,logic,attention,math,spatial,speed,language,problem_solving,patterns,multitasking}, assets/{art,audio,fonts,content}, tools/{generation,validation,asset_pipeline,qa}, test, integration_test, docs. Enforce import boundaries and avoid giant god classes. Use typed immutable models, versioned serialization and explicit error types. Store platform-specific functionality behind capability interfaces. Document architecture decisions and migration paths.

## 08. Shared game framework
Implement a GameDefinition registry with stable ID, version, locale keys, primary/secondary skills, supported modes, duration, input types, accessibility capabilities, free/premium status, difficulty schema, generator, validator, scoring policy, tutorial and asset references. Game lifecycle: loading, tutorial, ready, countdown if applicable, active, paused, round feedback, completed, aborted, error. Define typed GameConfig, GameSeed, GameState, GameAction, RoundResult, SessionResult and replay metadata. Keep game rules separate from rendering. Use a monotonic clock for timing, injectable fake clock in tests, deterministic versioned RNG and explicit seed. Pause timers when inactive; do not penalize interruptions or count animation latency as reaction time. Handle duplicate taps, drag cancellation, focus loss, keyboard repeats, screen resize, audio interruptions and app lifecycle events. Persist checkpoints at safe boundaries; make completion and rewards idempotent.

Shared components: game shell, instruction cards, interactive tutorial engine, countdown, timer, progress, score, pause, accessibility controls, feedback, results, retry, replay, personal best, session transition and error recovery. Shared puzzle primitives: grid, tile, card, graph, path, polygon, rotation, drag/snap, sorting, collision, text entry, audio stimulus, deterministic animation and virtual input. Share infrastructure, not superficial gameplay clones. Each game must have its own mechanic, visual motif, meaningful difficulty parameters, feedback and measurable objective.

## 09. Modes and session rules
Support Daily Training, Quick Training (3–5 min), Deep Training (20–30 min), Skill Focus, Free Play, Endless, Zen, Time Attack, Daily Challenge, Weekly Challenge, Brain Marathon, Personal Best, Assessment, Campaign, Practice and Local Duel. Define a compatibility matrix; not every game supports every mode. Zen removes time pressure where mechanics permit; provide equivalent untimed alternatives for inherently timed games and do not compare their scores directly. Local Duel is same-device, turn-based or simultaneous where fair, no network matchmaking. Daily/weekly challenges use versioned date seeds and a defined local calendar policy, with timezone changes handled without duplicate rewards. No fake global competition. Practice and tutorial attempts do not distort scored performance. Sessions support skip, pause, resume, quit, replacement games and clear completion summaries.

## 10. Complete game catalog — 155 required games
Each entry below is a required mechanic, not just a title. For every game create a machine-readable specification with rules, generator, difficulty axes, scoring, failure conditions, tutorial, input, visual/audio direction, accessibility, supported modes and tests. Validate all generated challenges. Difficulty axes listed are starting points, not fixed balancing claims. Use original final names and art. F = proposed permanent free game; exactly 25 marked. The owner may revise allocation before release without reducing meaningful free access.

### A. Memory (20)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| MEM01 Memory Grid [F] | Reveal cells, hide, recall exact positions | Grid size, targets, exposure; unique in-bounds cells |
| MEM02 Sequence Recall [F] | Reproduce ordered stimulus sequence | Length, pace, alphabet; exact ordered answer |
| MEM03 Card Match [F] | Reveal and pair matching cards | Pair count, layout, distractors; exactly two per pair |
| MEM04 Object Recall | Identify objects seen earlier | Set size, delay, similar distractors; unique membership |
| MEM05 Number Recall | Enter previously shown digits | Length, grouping, exposure; preserve leading zero |
| MEM06 Color Recall | Reproduce ordered color-symbol sequence | Length, palette, pace; redundant non-color cues |
| MEM07 Face & Name | Associate illustrated fictional portraits with names | Pair count, delay, similarity; distinct identities and locale-safe names |
| MEM08 Sound Memory | Reproduce a sequence of distinct tones | Length, tempo, timbre; calibrated audibility and visual alternative |
| MEM09 Memory Path | Recall a route on a grid | Path length, branches, exposure; valid adjacency |
| MEM10 Hidden Objects | Recall where specific objects were placed | Object count, grid, delay; unique placement |
| MEM11 Flash Memory | Recall attributes of a briefly shown scene | Exposure, attributes, distractors; answer from scene data |
| MEM12 Reverse Sequence | Reproduce sequence in reverse order | Length, pace; exact reversal |
| MEM13 Symbol Recall | Identify previously presented symbols | Set size, similarity, delay; distinct symbols |
| MEM14 Story Recall | Answer factual questions about a short story | Length, delay, detail; reviewed localized answers |
| MEM15 Word Recall | Recall words from a displayed list | List length, delay, similarity; locale-aware accepted answers |
| MEM16 Dual Memory | Recall two attributes of each stimulus | Pair count, attribute complexity; exact binding |
| MEM17 Visual Snapshot | Reconstruct arrangement of a visual scene | Objects, positions, rotations; tolerance defined |
| MEM18 Location Recall | Place landmarks on a stylized map | Landmark count, map complexity, delay; valid coordinates |
| MEM19 Memory Matrix | Recall multiple attributes in a matrix | Dimensions, attributes, exposure; deterministic target |
| MEM20 N-Back | Identify matches to stimulus n positions earlier | N, pace, channels; verified target/non-target distribution |

### B. Logic (20)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| LOG01 Logic Grid [F] | Deduce assignments from clues | Entities, constraints; solver proves unique solution |
| LOG02 Number Sequence [F] | Infer next term from stated rule family | Rule depth, length; reject ambiguous options |
| LOG03 Symbol Sequence | Infer next symbol transformation | Attributes, operators; verify distractors |
| LOG04 Odd One Out [F] | Identify item violating a common property | Attributes, similarity; one defensible answer |
| LOG05 Truth & Lies | Deduce consistent truth assignments | Speakers, clauses; exhaustive or SAT verification |
| LOG06 Mini Sudoku [F] | Complete 4x4/6x6/9x9 grid | Clue count, solver complexity; unique solution |
| LOG07 Constraint Puzzle | Arrange items satisfying restrictions | Variables, constraints; satisfiable and unique where required |
| LOG08 Code Breaker | Infer secret code from feedback | Code length, alphabet, duplicates; correct feedback oracle |
| LOG09 Balance Logic | Infer weights from balance relationships | Variables, equations; unique feasible weights |
| LOG10 Order Puzzle | Arrange items according to ordering clues | Items, partial orders; verify accepted orders |
| LOG11 Deduction Cards | Eliminate candidates using revealed clues | Candidates, clue depth; unique target |
| LOG12 Boolean Challenge | Evaluate logical expressions | Operators, nesting; truth-table oracle |
| LOG13 Logic Gates | Connect gates to implement target truth table | Inputs, gates, budget; circuit validation |
| LOG14 Set Theory | Solve membership and set operations | Sets, intersections; exact set oracle |
| LOG15 Shape Deduction | Infer hidden shape properties from clues | Attributes, constraints; unique target |
| LOG16 River Crossing | Transport entities under safety constraints | Capacity, entities; state-space solver |
| LOG17 Knight's Tour | Traverse board with legal knight moves | Board, obstacles; verified feasible path |
| LOG18 Domino Logic | Arrange tiles satisfying adjacency constraints | Board, tiles; solver checks feasibility |
| LOG19 Rule Discovery | Infer hidden classification rule from examples | Rule complexity, evidence; distinguish allowed hypotheses |
| LOG20 Detective Logic | Solve short fictional cases from evidence | Clues, suspects; reviewed consistency and unique conclusion |

### C. Attention (15)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| ATT01 Focus Target [F] | Select target among distractors | Density, similarity; exact target count |
| ATT02 Color Conflict [F] | Respond to ink color or word per instruction | Congruence, pace; locale and color accessibility |
| ATT03 Visual Search [F] | Locate matching symbol in array | Array size, similarity; target guaranteed |
| ATT04 Moving Target | Track marked objects after markers disappear | Speed, count, duration; deterministic trajectories |
| ATT05 Difference Hunt | Find controlled differences between scenes | Changes, complexity; generated change masks |
| ATT06 Symbol Scanner | Scan symbols for designated matches | Density, pace; exact match set |
| ATT07 Focus Shift | Switch selection criterion on cue | Rule count, switch frequency; explicit current rule |
| ATT08 Target Counting | Count specified items in scene | Count, distractors, exposure; exact count |
| ATT09 Ignore the Noise | Select relevant stimulus despite interference | Distractor salience, pace; no inaccessible cues |
| ATT10 Selective Attention | Respond only to valid stimuli | Go/no-go ratio, timing; verified schedule |
| ATT11 Signal Watch | Detect rare signals in a stream | Frequency, duration; bounded target distribution |
| ATT12 Trail Connect | Connect targets in instructed order | Count, spacing, rule; valid sequence |
| ATT13 Peripheral Focus | Identify signals across screen zones | Zones, exposure; no clinical visual-field claims |
| ATT14 Visual Filter | Select items matching compound attributes | Attributes, distractors; exact predicate |
| ATT15 Attention Switch | Alternate between two task rules | Switch cues, pace; correct rule per trial |

### D. Mathematics (20)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| MAT01 Quick Addition [F] | Solve additions | Magnitude, carry; integer oracle |
| MAT02 Quick Subtraction [F] | Solve subtractions | Magnitude, borrowing, negatives; exact oracle |
| MAT03 Multiplication Rush [F] | Solve products | Factors, complexity; exact oracle |
| MAT04 Division Master | Solve division | Divisors, remainder policy; no zero divisor |
| MAT05 Number Balance | Equalize numerical expressions | Terms, operators; exact arithmetic |
| MAT06 Equation Builder | Assemble a valid equation | Tokens, operators; parse and evaluate |
| MAT07 Missing Number | Fill missing operand | Operations, range; unique answer |
| MAT08 Math Sprint | Mixed arithmetic under session rules | Operations, pace; verified answer |
| MAT09 Fraction Match | Compare or match fractions | Denominators, equivalence; rational arithmetic |
| MAT10 Percentage Challenge | Solve percentage problems | Values, inverse questions; exact rounding policy |
| MAT11 Estimation | Select closest reasonable estimate | Scale, tolerance; unambiguous options |
| MAT12 Number Tower | Fill arithmetic pyramid | Height, missing cells; unique solution |
| MAT13 Mental Arithmetic | Solve multi-step mental calculations | Steps, magnitude; exact oracle |
| MAT14 Number Sorting | Sort values including decimals/fractions | Count, representation; rational ordering |
| MAT15 Target Number | Combine given numbers to reach target | Tokens, operations; solver proves feasibility |
| MAT16 Prime Hunter | Identify prime numbers | Range, density; verified primality |
| MAT17 Math Matrix | Complete numerical matrix | Dimensions, rules; unique solution |
| MAT18 Ratio Puzzle | Solve proportions | Values, representations; exact rational oracle |
| MAT19 Arithmetic Path | Navigate a grid to satisfy arithmetic goal | Grid, operations, path; solver verifies feasibility |
| MAT20 Financial Math | Solve fictional everyday money problems | Discounts, interest, budgets; locale/rounding review, no financial advice |

### E. Spatial Reasoning (15)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| SPA01 Mental Rotation [F] | Identify rotated equivalent shape | Angles, complexity; geometric equivalence |
| SPA02 Cube Counting [F] | Count cubes in an isometric structure | Layers, occlusion; avoid unknowable hidden cubes |
| SPA03 Mirror Image | Identify reflected shape | Axis, complexity; exact transform |
| SPA04 Paper Folding | Predict holes or marks after unfolding | Fold count, orientation; geometric simulation |
| SPA05 Tangram | Assemble pieces into silhouette | Pieces, rotations; non-overlap and coverage checks |
| SPA06 Shape Assembly | Reconstruct target from pieces | Pieces, transforms; valid fit |
| SPA07 Perspective Match | Match object to another viewpoint | Geometry, viewpoint; projection oracle |
| SPA08 3D Rotation | Manipulate object to match orientation | Axes, complexity; quaternion tolerance and symmetry |
| SPA09 Shadow Match | Match object to projected silhouette | Light angle, shapes; projection validation |
| SPA10 Block Construction | Rebuild target voxel structure | Layers, blocks; exact occupancy |
| SPA11 Maze Navigation | Navigate generated maze | Size, branches; connectivity solver |
| SPA12 Object Orientation | Determine relative direction | Reference frames, rotations; exact transform |
| SPA13 Spatial Grid | Infer relative positions from clues | Grid, relations; constraint solver |
| SPA14 Shape Transformation | Apply transformations to geometry | Operators, sequence; exact result |
| SPA15 Isometric Builder | Reconstruct isometric scene from views | Blocks, views; avoid ambiguous target |

### F. Processing Speed (10)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| SPD01 Reaction Tap [F] | Respond after unpredictable signal | Delay distribution, false starts; monotonic timing |
| SPD02 Quick Match [F] | Match stimulus to equivalent item | Similarity, count; exact equivalence |
| SPD03 Color Rush | Rapidly classify color-symbol stimuli | Pace, categories; redundant cues |
| SPD04 Rapid Sorting | Sort items into categories | Rules, pace; predicate oracle |
| SPD05 Symbol Sprint | Identify target symbol rapidly | Alphabet, similarity; exact match |
| SPD06 Flash Compare | Decide whether two stimuli match | Attributes, exposure; balanced trials |
| SPD07 Speed Decision | Make binary rule-based decisions | Rule depth, pace; deterministic answer |
| SPD08 Number Rush | Identify numbers matching a criterion | Range, pace; exact predicate |
| SPD09 Direction Rush | Respond to direction of stimulus | Directions, interference; correct mapping |
| SPD10 Reflex Switch | Change response mapping on explicit cue | Switch rate, pace; current mapping oracle |

### G. Language (15)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| LAN01 Word Builder [F] | Construct valid words from letters | Length, alphabet; reviewed locale lexicon |
| LAN02 Anagram [F] | Rearrange letters to form target word | Length, ambiguity; accept all valid intended answers |
| LAN03 Synonym Match | Match equivalent meanings in context | Frequency, nuance; editorial review |
| LAN04 Antonym Match | Match opposite meanings in context | Frequency, nuance; editorial review |
| LAN05 Word Association | Match explicit semantic relation | Relation complexity; avoid subjective scoring |
| LAN06 Sentence Order | Arrange sentence fragments | Length, syntax; accept valid alternatives |
| LAN07 Missing Word | Fill contextual blank | Vocabulary, context; accepted answers |
| LAN08 Reading Sprint | Read short passage and answer questions | Length, complexity; accuracy and speed separate |
| LAN09 Reading Comprehension | Answer passage-based questions | Inference depth; evidence-backed answers |
| LAN10 Vocabulary Recall | Recall word from definition or cue | Frequency, delay; locale-specific accepted forms |
| LAN11 Spelling Challenge | Identify or enter correct spelling | Word complexity; dialect and Unicode policy |
| LAN12 Grammar Fix | Correct a specific grammatical error | Structure, error type; reviewed explanations |
| LAN13 Word Categories | Classify words by explicit category | Categories, overlap; reject ambiguous items |
| LAN14 Verbal Analogy | Complete relationship analogy | Relation depth; unique supported answer |
| LAN15 Context Clues | Infer meaning from surrounding text | Context complexity; reviewed answer and distractors |

### H. Problem Solving (15)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| PRB01 Tower of Hanoi [F] | Move disks under size constraints | Disk count; legal moves and optimal bound |
| PRB02 Water Sort [F] | Sort liquid colors into containers | Tubes, colors; solver proves solvability |
| PRB03 Pipe Connect | Rotate pipe pieces to connect endpoints | Grid, branches; connectivity oracle |
| PRB04 Flow Network | Connect pairs with non-overlapping paths | Grid, pairs; solver validates |
| PRB05 Sokoban | Push boxes onto goals | Grid, boxes; deadlock-aware solver |
| PRB06 Unblock | Slide blocks to free target | Board, pieces; shortest-path solver |
| PRB07 Resource Planner | Allocate fictional resources to meet constraints | Resources, demands; feasibility oracle |
| PRB08 Route Optimizer | Find efficient route through graph | Nodes, weights; exact or bounded optimum |
| PRB09 Bridge Builder | Connect islands under structural puzzle rules | Islands, links; constraint solver, not engineering advice |
| PRB10 Circuit Puzzle | Connect abstract circuit to meet target | Components, topology; deterministic simulation |
| PRB11 Sliding Puzzle | Rearrange sliding tiles | Board size, scramble; parity/solvability check |
| PRB12 Traffic Control | Manage simulated intersection flow | Arrival rates, lanes; safe game-state rules |
| PRB13 Gear Puzzle | Connect gears to achieve target rotation | Ratios, graph; direction and ratio oracle |
| PRB14 Chain Reaction | Trigger sequence of interacting puzzle elements | Elements, timing; deterministic simulation |
| PRB15 Limited Moves | Reach target within move budget | Board, budget; solver proves achievable |

### I. Pattern Recognition (15)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| PAT01 Pattern Matrix [F] | Complete missing visual matrix cell | Attributes, operators; unique answer within grammar |
| PAT02 Shape Sequence [F] | Predict next shape | Rule depth, attributes; verified options |
| PAT03 Color Pattern | Complete color-symbol pattern | Length, palette, rule; redundant cues |
| PAT04 Rhythm Pattern | Reproduce or complete rhythmic sequence | Tempo, subdivisions; timing tolerance and visual option |
| PAT05 Symmetry | Complete or identify symmetry | Axes, geometry; transform oracle |
| PAT06 Pattern Completion | Fill missing portion of repeating motif | Period, missing area; unique completion |
| PAT07 Mosaic Match | Recreate tile motif | Grid, transforms; exact tile map |
| PAT08 Fractal Pattern | Infer next iteration of recursive motif | Recursion depth, rule; deterministic geometry |
| PAT09 Tile Pattern | Extend tessellation | Tile types, transforms; adjacency checks |
| PAT10 Visual Analogy | Apply visual relation to new shape | Operators, complexity; unique result |
| PAT11 Grid Transformation | Infer transformation between grids | Dimensions, operators; exact result |
| PAT12 Hidden Rule | Classify patterns under inferred rule | Evidence, rule grammar; reject ambiguity |
| PAT13 Pattern Sorting | Group items by shared pattern | Categories, attributes; explicit partition |
| PAT14 Sequence Evolution | Predict evolving multi-step motif | State transitions, depth; deterministic answer |
| PAT15 Multi-Attribute Pattern | Complete pattern involving several properties | Attribute count, rule interaction; unique option |

### J. Multitasking (10)
| ID / game | Core mechanic | Difficulty and validation |
|---|---|---|
| MUL01 Dual Task [F] | Perform two concurrent simple tasks | Event rates, task pairing; separate metrics |
| MUL02 Split Attention | Monitor two independent screen zones | Density, timing; verified event schedule |
| MUL03 Air Traffic | Guide stylized aircraft to abstract destinations | Traffic, paths; deterministic collision rules |
| MUL04 Train Dispatcher | Route trains through switches | Trains, topology; valid schedules and collisions |
| MUL05 Kitchen Manager | Coordinate fictional orders and preparation | Orders, timers; feasible workload |
| MUL06 Dual Arithmetic | Alternate or interleave arithmetic streams | Operations, pace; separate answer oracle |
| MUL07 Signal Manager | Respond to multiple signal types | Channels, rates; verified event schedule |
| MUL08 Memory & Reaction | Recall sequence while responding to signals | Sequence, event rate; independent scoring |
| MUL09 Task Switching [F] | Alternate between explicitly cued tasks | Rules, switch rate; current task oracle |
| MUL10 Control Center | Manage several abstract simulated subsystems | Subsystems, event rate; bounded feasible workload |

Catalog total: 155. Free allocation: 25. Audit counts programmatically. Related games must remain genuinely distinct: e.g. Memory Grid recalls positions, Memory Matrix recalls bound attributes; Focus Shift changes selection criterion, Attention Switch alternates tasks; Number Sequence uses arithmetic rule families, Shape Sequence uses visual transformation. If playtests show duplication, redesign mechanics rather than counting cosmetic variants. Do not silently drop any entry.

## 11. Procedural content factory
Create deterministic generators with bounded execution, independent answer oracles, difficulty metadata and versioned seeds. Never generate random questions without verifying correctness. For finite puzzles, use constructive generation, reverse moves or constraint solving; prove uniqueness where the interface expects a single answer, otherwise accept all legal solutions. Reject duplicate options, ambiguous visual symmetries, inaccessible colors, impossible timing, clipped layouts, trivial shortcuts and unsolvable boards. For sequence inference restrict the hypothesis grammar and disclose relevant constraints; arbitrary finite sequences cannot prove a unique mathematical continuation. Maintain a curated fallback bank for generator failures. Run generation off the UI thread where supported; on Web use supported asynchronous/worker strategies or bounded chunks. Cache only necessary content. Provide CLI commands for batch generation, seed replay, difficulty histograms, duplicate detection, solver validation and regression corpus. Target at least 1,000 seeds per procedural game across difficulty bands in release validation, with larger stress runs for high-risk generators. Store failing seeds and minimize counterexamples. Use time budgets and deterministic fallbacks rather than infinite rejection loops.

Language content requires separate native EN and VI datasets, not literal translation of English word games. Use Unicode NFC, grapheme-aware input, Vietnamese tone marks, locale-aware sorting and accepted spelling rules. Design Vietnamese word-building around meaningful syllables/words rather than assuming English morphology. Proposed launch content budgets: 3,000 reviewed lexical entries per locale, 500 reviewed passages/questions per locale and at least 100 valid items per nonprocedural language game per locale, expanded as quality permits. Track source, license, author, locale, difficulty, accepted answers, explanation and review state. AI-generated content is a draft, never automatically approved. Flag culturally inappropriate, ambiguous, repetitive or factually incorrect items. Do not ship unreviewed content merely to meet quotas.

## 12. Adaptive difficulty and training recommendation
Maintain independent per-game skill estimates with uncertainty and recent performance. Start with an optional calibration or gentle default. Use bounded difficulty tiers and game-specific axes (complexity, distractors, exposure, time, memory load, rule switching, move budget). Change one or two axes at a time; do not simply shorten timers. Use accuracy, completion, error type, hints and valid reaction times; smooth recent trials, require sufficient evidence before promotion, add hysteresis and avoid oscillation. Initial design target: roughly 75–85% success in adaptive practice, subject to game-specific playtesting. Allow manual difficulty, accessibility overrides and recovery after repeated failure. Separate assisted, untimed and timed records. Never penalize users for accessibility settings or interruption. Simulate novice, expert, inconsistent and improving players to validate convergence and bounds.

Training engine: select games based on chosen goals, under-practiced skills, recent fatigue proxies (session duration and repeated failures, not medical inference), recency, difficulty readiness, favorites and available time. Enforce diversity and avoid repetitive mechanics within a session. Use deterministic weighted selection with explainable recommendations. Free daily plan uses only free games; premium unlocks deeper customization. Support Balanced Mind, Memory Master, Deep Focus, Logical Thinker, Math Expert, Quick Thinker, Creative Mind, Spatial Explorer, Language Master, Student Performance, Professional Performance, Gentle Training, Senior Friendly, Advanced Challenge and Custom Training. Offer 7/14/30/60/90-day schedules with rest days, flexible rescheduling and no punishment for missed days. Plan edits must not erase history. Record why each game was selected. Never infer diagnoses or mental health status.

## 13. Scoring, assessment and insights
Define per-game score formulas with versioned parameters, bounded inputs and explicit treatment of accuracy, speed, complexity, moves and hints. Prioritize accuracy over reckless speed; exclude invalid timing samples. Use monotonic clocks, document display/input latency limitations and avoid comparing raw reaction times across devices as if clinically calibrated. Store raw metrics separately from derived scores. Normalize only against documented internal reference curves or personal baselines, never invented population norms. A composite 0–1000 Cognivia Performance Score may be used only if transparent, reproducible and clearly labeled in-app; show insufficient data rather than zero for untrained skills. Use ten skill axes, explain overlapping skill tags, avoid double-counting, and version formulas so historical trends remain interpretable. Assessment is optional, repeatable and nonclinical; practice effects and device differences must be disclosed. Provide per-game personal bests, accuracy, median valid response time, difficulty history, consistency, training minutes, weekly/monthly/yearly summaries, heatmaps, skill balance, personal comparisons and CSV/JSON export. Basic personal history and export remain free. Premium offers advanced trends and program insights, not access to one's own raw data. Test aggregation, timezone boundaries, score migrations, missing data and interrupted sessions.

## 14. Progression and Mind Garden
Implement XP, account-local level, ten skill mastery tracks, skill tree, achievements, personal records, optional streaks, campaign chapters and collections. Rewards are earned from valid completion, not purchased randomized loot. Define deterministic XP curves, daily anti-farming limits that do not restrict play, idempotent reward transactions and migration-safe unlock rules. Avoid punishing missed days; offer flexible weekly goals and optional reminders. Campaign chapters combine varied skills, mastery objectives and accessible alternatives; no premium-only prerequisite for free progression. Proposed content targets: 100 achievements, 10 mastery tracks with 10 milestones each, 12 campaign chapters and 20 visual themes. These are quality-gated targets, not permission to pad content.

Mind Garden: a persistent 2D illustrated or isometric sanctuary, with grid/anchor placement, plants, trees, flowers, ponds, stones, paths, benches, lanterns, sculptures, butterflies and seasonal decor. Target 5 biomes and 120 distinct decor assets, including a substantial free starter set. Build a reusable layered vector/sprite system with depth sorting, placement preview, rotate/move/store/undo, collision rules, zoom/pan, accessible list-based editing and saved layouts. Plants grow through earned training milestones, not real-time neglect or paid acceleration. Nothing dies because the user misses a day. Provide optional ambient audio, subtle wind, water, insects, day/night lighting and reduced-motion equivalents. Garden rewards and inventory persist after subscription expiration; premium-only new placements/unlocks may be restricted, but never destroy existing layouts. Avoid turning the garden into a separate grind. Validate economy simulations, inventory consistency, duplicate reward prevention, layout restoration and performance on low-end devices.

## 15. Game feel, animation and interaction
Every game must have a clear visual focal point, readable rules, satisfying feedback and a distinct identity within the shared brand. Create an interaction matrix for tap, drag, swipe, rotate, keyboard, mouse and accessibility actions. Use responsive touch targets (aim for 48 logical pixels for primary controls), generous spacing and forgiving drag snap. Correct answers: immediate visual confirmation, short original sound, optional haptic, restrained particles. Incorrect answers: clear explanation or retry, no humiliating effects. Use anticipation, spring/ease transitions, staggered reveals, animated counters, combo feedback and completion celebrations only when they do not obscure gameplay. Timing-critical stimuli must not be delayed by decorative animation. Define motion tokens, typically 100–250 ms for interaction feedback and 250–450 ms for transitions, tune by playtest. Reduced motion removes nonessential movement, screen shake, parallax and particle bursts. Avoid rapid flashing. Provide independent sound/music/haptic controls and mute all options. Never require audio or color alone unless the mode is explicitly sensory-specific and an alternative is available. Tutorials teach by doing, show one rule at a time, support replay and skip, and never count toward performance.

## 16. Asset production pipeline
Prioritize original procedural geometry, SVG/vector art, reusable illustrated characters, custom icons, layered garden sprites and controlled shader effects. Use AI during development only if available and authorized; never require a paid generation service. Create an art bible with palette, stroke weights, lighting, proportions, icon grid, export dimensions and examples. Generate coherent asset families in batches, not unrelated styles. Review silhouette, contrast, consistency, anatomy where relevant, transparency, cropping and readability at actual device size. Avoid copyrighted characters, competitor art, unlicensed fonts and assets with unclear commercial redistribution rights. Maintain assets/manifest.json with stable ID, path, dimensions, hash, author/source, license, attribution, generation provenance, review status and dependent games. Store masters separately from optimized runtime exports. Use scripts for SVG sanitization, raster export, texture atlas packing, compression, duplicate detection, missing reference checks and license reports. Do not embed remote SVG scripts or executable content. Prefer vector for scalable UI, PNG/WebP for illustrated sprites as supported, and device-appropriate texture sizes. Render contact sheets and inspect them; no invisible or placeholder assets in release. Set per-category size budgets and profile memory. Use asset delivery mechanisms only if measured bundle limits require them; no Cloudflare or custom hosting by default. If platform-hosted delivery is necessary, document current store support, offline availability and platform-specific fallback before implementation.

## 17. Audio production and runtime
Create an original sonic identity: warm, playful, short, unobtrusive and distinct from Sonvella. Proposed targets: 80–120 reviewed UI/game SFX, 10 category sound palettes, 8–12 optional music loops, and garden ambience. Prefer original synthesized sounds, recorded Foley, licensed instruments and assets with explicit commercial redistribution rights. Maintain WAV/FLAC masters and encode runtime formats after platform compatibility and gapless playback tests. Normalize perceived loudness consistently, prevent clipping, avoid harsh transients and long tails, and listen on headphones and phone speakers. Use short sound variants to avoid repetition. Audio stimulus games need separate controlled tones, no masking music, reliable scheduling and a visual alternative. Do not claim clinical hearing or timing accuracy. Implement pooled/preloaded short effects, bounded simultaneous voices, music crossfade, independent volume buses, mute, audio focus/interruption handling, background pause, device route changes and web user-gesture unlock. Never let audio failure block gameplay. Test latency, overlap, loop seams, silent mode behavior and lifecycle. Reuse Sonvella assets only if licenses and project ownership permit; do not assume access to its repository.

## 18. Offline data, privacy and migration
Use versioned local database tables for settings, profiles, game progress, attempts, session summaries, training plans, challenge completion, achievements, XP ledger, garden inventory/layout, content versions and cached entitlement state. Use transactions for session completion and rewards, indexes for history queries, bounded retention of detailed event traces and migration tests from every released schema. Store timestamps in UTC plus relevant local-day metadata. Do not collect unnecessary sensitive data. No advertising SDK, remote analytics, fingerprinting or mandatory account. Local diagnostics are opt-in to export and redact personal data. Provide user-controlled reset, backup and restore. Backup format: versioned manifest, checksums, bounded archive size, safe extraction, validation, preview, merge/replace choice and atomic rollback on failure. Never trust imported entitlement flags or executable files. Warn that unencrypted exports contain personal progress; optional password encryption requires vetted libraries and recovery disclosure. On Web use persistent storage where supported, explain browser eviction/private browsing limitations, and offer manual export. Do not promise cloud sync; optional platform cloud backup requires explicit design, authorization and compatibility review. Offline tests must cover fresh launch, long offline sessions, restart, storage full, corrupt data, migration and restore.

## 19. Subscription and entitlement architecture
Use native Google Play Billing and StoreKit via maintained compatible Flutter integrations. Verify current official store rules and package capabilities before release. Configure monthly and annual product IDs, localized pricing, introductory offer eligibility, restore, manage subscription and clear renewal/cancellation terms. No fake checkout or hardcoded success. Use a platform entitlement adapter with states unknown, free, pending, active, grace where verifiable, expired, revoked and error. Handle purchase pending, cancellation, duplicate callbacks, acknowledgement/finish, restore, refund/revocation, network failure and app restart. Validate signed transaction data locally where supported; never embed service account credentials or pretend client-only verification is equivalent to secure server validation. Document Google Play client-only limitations, fraud risk and any required owner decision if reliable verification cannot be achieved without a backend. Use bounded offline access based on last verified entitlement and known expiry; do not invent indefinite access or falsely revoke during transient network errors. Never trust device clock alone as proof of entitlement; document residual clock tampering limitations. Preserve user data after expiry. Provide free alternatives and clear locked states.

Free: 25 games with unlimited replay, adaptive difficulty, basic daily training, daily challenge from free catalog, basic insights, three plans, starter garden, basic themes, accessibility, offline play, backup/export. Premium: all 155+ games, advanced/custom plans, full campaigns and mastery content, advanced insights, full garden catalog, additional themes and ongoing content updates. Do not lock accessibility, data export, purchase restore or privacy controls. Paywall must show actual localized price, billing interval, trial eligibility, auto-renewal and cancellation terms, privacy policy and terms links, restore and clear dismissal. No misleading countdowns or fake discounts. Windows/Web: implement free playable editions and entitlement capability abstraction; do not sell unsupported subscriptions or claim mobile purchases automatically transfer. Choose a compliant Windows/Web monetization strategy only after owner approval; until then clearly document limitations and disable unavailable purchase flows. Use debug-only fake entitlement adapters for tests, impossible to enable in release builds. Sandbox purchase testing requires real platform configuration and owner credentials; mark unverified cases honestly.

## 20. Localization and accessibility
Use ARB/gen_l10n or equivalent typed localization. No user-facing hardcoded strings, concatenated grammar, fixed-width labels or English-only assets. Support pluralization, locale numbers/dates, Vietnamese diacritics, grapheme segmentation, text expansion and future RTL layout readiness. Separate language game content from UI locale. Test EN and VI screenshots and pseudolocalization. Native-speaker review is a release gate for language content. Support screen reader semantics, keyboard navigation, visible focus, logical traversal, high contrast, text scaling, color-independent cues, reduced motion, adjustable timers, untimed practice and sound alternatives. Provide a per-game accessibility capability matrix and honest limitations for inherently visual/auditory mechanics. Never claim every game is fully accessible without testing. Test TalkBack, VoiceOver and desktop/web keyboard navigation on actual supported environments where available.

## 21. Performance and platform engineering
Target smooth 60 FPS on representative mid-range mobile hardware; 120 FPS optional where supported. Profile release/profile builds, not debug alone. Aim for p95 frame duration within 16.7 ms on target 60 Hz hardware in representative gameplay, with documented device and measurement method. Avoid unnecessary widget rebuilds, allocations per frame, unbounded particles, excessive texture memory and synchronous heavy generation. Use repaint boundaries, cached geometry, bounded pools and lazy asset loading. Measure cold start, session transitions, memory growth, battery/thermal behavior and bundle size. Initial installed-size planning budget 110–305 MB, not a guaranteed result; measure actual per-platform download/install sizes and optimize before release. Android: back navigation, lifecycle, billing, notification permissions and varied screen sizes. iOS: safe areas, interruptions, StoreKit, signing and accessibility. Windows: resizable windows, DPI, keyboard/mouse and installer packaging. Web: browser compatibility, WASM/storage capability, audio unlock, visibility pause, offline caching and update strategy; no promise of offline first visit. Handle browser tab throttling and never count hidden time. Maintain capability matrix and report platform-specific gaps.

## 22. Testing and quality engineering
Create unit tests for all rules, scoring, RNG, generators, solvers, adaptive engine, recommendation, progression, entitlement transitions, migrations and backup validation. Property tests: deterministic seed replay, valid answers, uniqueness where required, legal moves, no impossible states, bounded generation and score ranges. Every game must have tests for tutorial, valid/invalid input, pause/resume, completion, retry, scoring and difficulty boundaries. Widget tests cover navigation, localization, locked/free states, settings, accessibility semantics and responsive layouts. Golden tests cover approved visual states at representative sizes and themes; review diffs rather than blindly updating baselines. Integration tests cover onboarding, complete daily session, interrupted session recovery, offline play, garden reward/placement, export/import, purchase adapter flows and language switch. Add fuzz tests for imported data and malformed content. Test real device touch, haptics, audio, timing and screen readers; automation alone cannot certify polish. Run stress sessions, repeated game switching, memory leak checks, long histories and low-storage conditions. Maintain a device/browser matrix, exact commands, logs and screenshots. Do not report a simulator test as physical-device validation. Coverage target: at least 85% line coverage for pure domain logic as a planning gate, plus explicit critical branch tests; coverage alone is not acceptance.

## 23. Production roadmap and gates
P0 — audit repository, establish baseline, product spec, design system, mockups, technical spikes for storage/audio/billing and one procedural generator. P1 — build shared framework and ten vertical slices: Memory Grid, Logic Grid, Color Conflict, Quick Addition, Mental Rotation, Reaction Tap, Word Builder, Water Sort, Pattern Matrix, Dual Task. Each must demonstrate production-quality tutorial, gameplay, scoring, results, accessibility and both locales. Stop mass production until reference quality is reviewed; continue independent infrastructure tasks. P2 — expand to 30 games and implement local storage, session lifecycle and core analytics. P3 — adaptive engine, training plans, daily challenges, 60 games and performance profiling. P4 — 100 games, language factory, progression, campaigns and garden foundation. P5 — complete all 155 games, garden content, themes, advanced analytics and all compatible modes. P6 — subscriptions, backup, localization review, platform packaging, privacy and accessibility. P7 — full regression, real-device QA, visual/audio polish, store materials and release readiness. Implement purchase and platform feasibility spikes early even if final integration occurs later. No phase may count placeholders or disabled games as complete. Track each game with design, implementation, generator, tutorial, art, audio, localization, automated QA, manual QA and acceptance status. Work in batches of related mechanics; rerun affected tests per batch and full suite at gates.

## 24. Release acceptance criteria
- Registry contains at least 155 genuinely distinct playable games, exactly 25 designated free at initial launch, all ten families represented; no placeholder routes, fake buttons or duplicate reskins.
- Every game has validated rules, replayable content, appropriate difficulty progression, tutorial, results, pause/recovery, original visual treatment and audio/accessibility controls.
- Procedural seed tests pass with recorded evidence; no known unsolvable or ambiguous single-answer challenges in approved corpus.
- EN/VI UI complete, language datasets reviewed, no missing translation keys or critical clipping.
- Offline gameplay and local persistence work without account or network after installation/required assets; export/import and migrations verified.
- All core training, analytics, progression and garden flows work end to end; no duplicate rewards or data loss in tested recovery scenarios.
- No critical/high severity known defects, unresolved license violations, exposed credentials, fake clinical claims or fabricated analytics.
- Actual platform build and test results recorded separately. Android/iOS purchase sandbox and restore validated before commercial launch; Windows/Web capability limits disclosed.
- Visual review of every game at representative sizes, audio listening review, real-device performance and accessibility evidence. Owner review required where subjective quality or external access cannot be independently validated.
- Release checklist includes privacy policy, terms, subscription disclosure, store screenshots, app icon, age rating, data safety/privacy declarations, attribution, signing and rollback plan. Do not submit or publish without explicit approval.

## 25. Required deliverables and handoff
Deliver source code, reproducible setup/build scripts, dependency lockfiles, asset masters or documented source references, optimized assets, license manifest, game registry and specifications, content generation/validation scripts, test suites, mockups/screenshots, performance reports, platform capability matrix, release checklist and owner setup instructions. Maintain docs/DESIGN_SYSTEM.md, GAME_FRAMEWORK.md, CONTENT_PIPELINE.md, AUDIO_GUIDE.md, SCORING_MODEL.md, ADAPTIVE_DIFFICULTY.md, TRAINING_ENGINE.md, GARDEN_ECONOMY.md, STORAGE_AND_MIGRATIONS.md, SUBSCRIPTION_POLICY.md, ACCESSIBILITY_MATRIX.md, LOCALIZATION_GUIDE.md, QA_REPORT.md and RELEASE_CHECKLIST.md. Keep docs synchronized with actual implementation, not aspirational claims. At each checkpoint report completed work, evidence, remaining tasks, blockers, risks and exact next command. Final report must distinguish implemented, tested, manually reviewed, blocked and deferred. Do not declare production readiness while release gates remain open.

## 26. Start now
Read repository instructions and this directive. Audit existing code and environment. Create or update the persistent task manifest, architecture decisions and acceptance matrix. Establish baseline tests and identify genuine external blockers. Produce visual direction and first vertical slices, then proceed through the roadmap. Use local computation aggressively and model tokens selectively. Do not merely respond with a plan: execute the next unblocked implementation task, verify it, record evidence and continue within the available session. If interrupted, leave a concise resumable handoff. Maximum polish is the objective; truthful verification is mandatory.
