# In-game screens: design contract

Owner's choice, 22 Dec 2026: the 2A board (thick, bright pieces) inside a quiet frame, 2C in dark mode and 2D in light mode. Pictures: `F:\HandyDev\brainvolve-options\v3\overview.jpg`. Prototypes: branch `game-ui-options`. Production code: `lib/games/framework/play/`. First games: LOG04, MEM01, LAN01.

Owner's reason, which settles taste questions: the play itself is fine, but in 2A everything round the board was too colourful and looked cheap. So colour belongs to the pieces the player touches. Ground, HUD, timer, intro, pause and result use one quiet colour family each game, no gradients, glow, gloss, shadows or confetti.

## Who, where, jobs

A person with two free minutes and one thumb, on a phone; sometimes a tablet or a desktop with a mouse and keyboard. The screens hold a question, a board, the rounds so far and, for some games, time, score or lives.

| Screen | Its one question | Biggest thing | Primary action |
| --- | --- | --- | --- |
| Intro | What do I do in this game? | The rule, in one sentence | Start |
| Play | Which piece? | The board | Tapping a piece; Check where a game needs it |
| Right / wrong | Was I right, and what was right? | The answered piece | None after a right answer, Next after a wrong one |
| Pause | Carry on? | Paused | Resume |
| Result | How did I do? | The score, with one block per round in the icon's head | Play again |

**Face:** the app icon's thick blocks on a calm ground tinted by the skill. **Signature element:** each finished round leaves a block on a shelf that Dot walks along; the result puts the same blocks into the head from the app icon.

## Rules

1. **Colour budget.** Bright colours only on pieces, the streak tile and the result's blocks. Everything else is ground, well (one step from the ground) or ink. Green and red mean right and wrong and nothing else, except the clock in its last seconds, which is red with a timer icon.
2. **A piece colour never points at the answer.** All pieces of a board share one face; it changes with the round. Letters may differ, because their colour says nothing.
3. **Right and wrong never rely on colour.** Right: tick, the piece hops and turns over. Wrong: cross, the piece rattles and tips. The answer that was missed: a ring and a tick. On the shelf a right round is a tall block with a tick, a wrong one a low block with a cross.
4. **The board stays still.** The question reserves the height of its longest text and the action row is always there, so nothing moves between looking, answering and review.
5. **One HUD:** pause, a thin line, a short figure. With a clock the line and figure are the time; without one they are the rounds. Score and lives are optional. No game title, mascot or help button there: the rules are on the pause screen.
6. **No Continue after a right answer.** The next board comes by itself after the verdict; a tap or Enter skips the wait. After a wrong answer, or where there is something to read, Next waits for the player. With a screen reader on, nothing advances by itself.
7. **Clocks.** Leaving a board is animated before the game is told to move on and timed marks show from the first frame, so exposure and active time stay as they were.
8. **Motion** is feedback or continuity only, finite, transform-only. With reduced motion or effects off, every state is drawn in its final form at once; the verdict still stays long enough to read.

## Buttons (22 Dec 2026)

The board may look different from the rest of the app; a control that does the same job may not. The main button is the app's indigo (`colorScheme.primary`), the second one is outlined, text buttons are indigo, chips are the app's chips. Shape, height, padding and the Baloo 2 label come from `bvFilledButton`, `bvOutlinedButton` and `bvTextButton` in `cognivia_theme.dart`; `PlayTheme` only adds a focus ring that shows on every ground and a rest state in the ground's colours. `test/play_frame_test.dart` compares the two. From the page before a game on, the shapes behind the app's pages are gone (`SkillTheme`). Sheet: `F:\HandyDev\brainvolve-options\v5\buttons.jpg`.

## Layout

- Phone: HUD, question, board, action row, shelf. The board takes all the space left. Question, HUD and controls at most 620 wide.
- Large text or a small window: the question and board scroll together and the main button stays pinned. Quieter buttons join the scroll, and the shelf goes first (the HUD figure says the same).
- Phone on its side (under 500 high): question and controls on the left, board on the right.
- Tablet and desktop: the same column, centred; pieces stop growing at 230. On intro, pause and result the buttons follow the content instead of sticking to the bottom edge.
- Targets at least 48, 56 where the board allows it. A letter already placed in a slot may be smaller, because Clear does the same.
- Right to left: HUD, shelf and boards mirror. Letter slots follow the direction of the language of the word, not of the app.

## States

Loading (quiet, no spinner over a board), storage failed / changed (a line with its button above the question), saved round, paused, practice (no score, no shelf), restored rounds, last board, move limit reached, high contrast (outlined pieces on black or white), reading-friendly font.

## Platforms

Android back behaves as before: it leaves and keeps the session, or asks first where the game always asked. Leave is also on the pause screen, which iOS needs because the edge swipe is off during a round. In choice games Esc and P pause. Pieces take Tab focus with a ring, Enter and Space; the mouse gets a pointer and a small lift. System bars take the ground's brightness.

## Rejected

Skill-coloured full screens, prompt cards, the slide-up verdict sheet with a button after each answer, stars and sparks over the answered piece, dots plus bar plus counter for the same rounds, Dot in three places, result card with ring, stars, aurora, confetti and artwork together.

## Parts

| File | What it holds |
| --- | --- |
| `play_tone.dart` | `PlayTone` (colours per skill, light, dark, high contrast), `PlayTheme` (dresses ordinary buttons, chips and switches), `playText` |
| `play_piece.dart` | `PlayPiece` and its `PieceLook` states, ticks, crosses and seals |
| `play_grid.dart` | `PlayGrid` (largest equal pieces that fit), `PlayWell`, `PlayMover` (arc flight between places) |
| `play_frame.dart` | `PlayFrame`: layout, verdict timeline, moving on, streak tile |
| `play_hud.dart` | `PlayHud`: pause, line, figure, clock, score, lives |
| `play_shelf.dart` | `PlayShelf` and Dot |
| `play_stream.dart` | `PlayStream` and `streamRound`: one item after another on a clock, `CuePiece`, `StreamTrack`, `StreamReview` |
| `play_cells.dart` | `PlayCells`: dense grids with clues, arrow keys and overlays; `BoardAndPad`, `BoardNote`, `PlayLines` |
| `play_pad.dart` | `PlayPad`: rows of keys (values, letters, digits) |
| `play_type.dart` | `NumberStage`: a question on a card, `TypeSlot`s and a keypad; `CueFormula`, `CueLines` |
| `play_marks.dart` | `markLook`, `MarkFace`, `SampleBoard`, `PieceInk`: find every piece that fits |
| `play_slots.dart` | `PlaySlots`: pieces into fixed places or one after the other into a line, by tap or drag |
| `play_order.dart` | `PlayOrder`: pieces under each other to put in order |
| `play_recall.dart` | Look, hide, answer: `RecallGrid` (one grid through all steps, its pieces turn over), `PlayWait`, `PlayExposure` (a timed look, counted from its first frame, with an optional gap before the game is told), `ArtOnPiece`, `RecallReview` (several answers judged together) |
| `play_scene.dart` | `PlayScene`: a board with a drawing of its own on the usual tray: a painter for what lies still, layers for what moves (`SceneMove`, `SceneSlab`), `SceneSpot`s for what is pressed, `wrap` for gestures; `paintLabel` |
| `play_sequence.dart` | Things in an order: `SequenceStage` (places above, the item or its pad below), `SequenceRow`, `SequenceCue`, `SequencePad`, `SequenceReview` (right order and yours, a mark under each piece), `NamedFace` |
| `play_clues.dart` | `PlayClues`: clues on a tray, as large as they all fit, to tick off and later to judge; `ReadAndAnswer`: a text that may scroll over answers that never do |
| `play_scale.dart` | `PlayScale`: two pans over one beam that tips; `ScaleBlocks`: letters and weights standing on a pan |
| `play_own.dart` | Games with stages of their own: `PlayStages` (colours, back, Esc and P), `PlaySetup` (the page before the game), `playNotice`, `showPlayNotes` (rules over a board), `PlayTurn` (a `RoundRun` for runs that are not one) |
| `lib/games/language/letter_board.dart` | `LetterBoard`: a letter grid read by drawing (`.trace`) or by its two ends (`.ends`), `WordShelf`, `SlabWord` |
| `lib/games/spatial/block_board.dart` | `ModelWell`, `BlockModelWell` (the model to copy), `LayerGrid`, `LayerKeys` |
| `lib/games/patterns/beat_pad.dart` | `BeatPad`: a drum that answers the touch itself, not the lifted finger |
| `play_text.dart` | `PieceText`: words as large as fit, never broken |
| `play_pages.dart` | `PlayPage`, `PlayRule`, `PlayPause`, `PlayResult`, `confirmPlay` |

A clock of under ten seconds is a heavier line with a timer icon and no number (`PlayTime.quick`): seconds would change too fast to read. It turns red in its last quarter. Checks: `test/play_frame_test.dart`; pictures and films with `tool/play_films_test.dart`; frame times with `integration_test/game_perf_test.dart` (not run on a device yet).

## Adopting a game

All 185 games are on these screens (22 Dec 2026); the old skin, verdict sheet and result card are gone, and `playRound` is required.

Choice games pass `playRound:` to `ChoiceTrainingScreen` and return a `PlayRound` (question, board, explanation). Screens with their own stages use `PlayFrame`, `PlayIntro`, `PlayPause` and `PlayResult` directly. Rules, sessions and stores are not touched. Rollout by board type: `F:\HandyDev\brainvolve-options\PLAN.md`.

Pick the stage by what the player does: answer items on a clock (`streamRound`), fill a grid (`PlayCells`), type (`NumberStage`, or `PlayPad.wrap` for letters), mark (`SampleBoard` with `PlayGrid`), place (`PlaySlots`), order (`PlayOrder`), remember (`RecallGrid`, with `hiddenRound` from `recall_round.dart` for the step in between; give every step the same `asks`, `minBoard` and `extras`, so the board stays still). Send taps through `BufferedRoundInput`, so none is lost while the one before is saved. `test/support/stage_game.dart` has the checks every converted game passes (`stageChecks`, `stageTargets`); stills come from `tool/play_stages_test.dart`. Memory games: `test/play_recall_games_test.dart` with its drivers in `test/support/recall_games.dart`; stills from `tool/play_stills_test.dart`.

Cues one after another and then an answer: `SequenceStage` with one `PlayExposure` whose `id` changes with every cue. One look at a grid: keep one `PlayExposure` round the grid through all steps and give it no duration outside the look, so the pieces only turn over. Items judged where they lie: `PlayStream` with `look`, `JudgedCue` and `PinnedTarget`. A clock of the game's own (`applyAt`) reads a real stopwatch, so a test of timed mode needs `tester.runAsync` with a real delay (see the end of `test/play_recall_games_test.dart`).

A game with its own stages wraps them in `PlayStages`, opens with `PlaySetup`, and shows its board in one `PlayFrame`; its state code, clocks and stores stay as they are. `quiet: true` hides the shelf without moving the board while a reaction is measured (SPD01). A run made of one board has no shelf: the HUD shows how far it is, and the verdict comes once, at the end (MEM03, LOG06, PRB02). `test/support/own_games.dart` plays every such game through its screen, for `test/play_own_games_test.dart` and for the stills of `tool/play_own_test.dart`; group J uses the same driver.

Drawn scenes and machines (group I) use `machineRound` in `lib/games/problem_solving/machine_round.dart`: prompt, solved and failed texts, one line under the board for help or a limit, one main button (Check, or Undo where there is nothing to check) and quieter ones. Its `press` stays set while the tap before is saved, so keys do not go flat in between. Grids joined by paths share `LinkBoard`, with or without drawing by finger; it takes the finger at once so the page cannot scroll away under a path, and `SwipeMoves` takes a swipe after 9 px for the same reason. In a painter use `PlayTone` only: `ink` with an alpha for what is possible, `PlayTone.lit` with a dark edge for what the player has made, `ground` for free places. `test/support/machines.dart` solves every one of these games for `own_games.dart`; `test/play_drag_test.dart` holds the gestures.

`machineRound` keeps room for its prompt, solved and failed titles (`noteLines`, `helpLines`), so the board does not move when the verdict comes; `under` puts a strip between question and board, `undo` makes undo the main button and `hold`/`auto` set the wait after a verdict. A scene that moves repaints through `CustomPainter(repaint:)`; it never rebuilds the page per frame. `test/support/scenes.dart` solves and spoils the scene games for `test/play_own_games_test.dart`.
