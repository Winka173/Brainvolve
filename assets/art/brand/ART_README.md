# Brainvolve in-app art

All 22 assets are transparent RGBA PNGs. The set follows the flat candy palette and deep-indigo outlines of `options4/logo-1-fg.png`. The welcome level-up illustration incorporates the logo artwork.

| File | PNG size | Display width | Description |
| --- | --- | --- | --- |
| `badges/sessions.png` | 256 × 256 | 56 px | Blue play-button medal for completed games. |
| `badges/perfect.png` | 256 × 256 | 56 px | Red bullseye with a gold star for perfect scores. |
| `badges/skills.png` | 256 × 256 | 56 px | Five candy-coloured petals for trying different skills. |
| `badges/depth.png` | 256 × 256 | 56 px | Shield with stacked tiles for practising one skill in depth. |
| `badges/streak.png` | 256 × 256 | 56 px | Flame rosette for a daily streak. |
| `badges/hard.png` | 256 × 256 | 56 px | Shield with a flagged mountain peak for the hardest tier. |
| `levels/tier-1.png` | 256 × 256 | 64 px | Plain bronze medal for levels 1–2. |
| `levels/tier-2.png` | 256 × 256 | 64 px | Silver medal with one ribbon for levels 3–4. |
| `levels/tier-3.png` | 256 × 256 | 64 px | Gold medal with a ribbon and one star for levels 5–6. |
| `levels/tier-4.png` | 256 × 256 | 64 px | Teal-and-violet crystal medal with two stars and sparkles for levels 7–8. |
| `levels/tier-5.png` | 256 × 256 | 64 px | Indigo-and-gold crown medal with three stars and a laurel for levels 9 and up. |
| `empty/history.png` | 512 × 512 | About 160 px | Blank notebook, pencil and sparkle for an empty session history. |
| `empty/garden.png` | 512 × 512 | About 160 px | Clay pot, soil, sprout of light and watering can for an empty garden. |
| `empty/search.png` | 512 × 512 | About 160 px | Magnifying glass above a shelf of empty tiles for a search with no matches. |
| `empty/favourites.png` | 512 × 512 | About 160 px | Heart-shaped frame and star for an empty favourites list. |
| `paywall-hero.png` | 1024 × 512 | Screen width | Open treasure chest with game tiles, stars, a key and floating cards. |
| `welcome/play.png` | 768 × 512 | About 280 px | Large play button on a colourful tile board. |
| `welcome/daily.png` | 768 × 512 | About 280 px | Calendar with three tick-marked tiles for the daily plan. |
| `welcome/levelup.png` | 768 × 512 | About 280 px | Brainvolve logo head climbing three steps toward a star. |
| `streak/cold.png` | 128 × 128 | 28 px | Small grey-blue flame with a snow sparkle. |
| `streak/warm.png` | 128 × 128 | 28 px | Bold orange flame with a yellow centre. |
| `streak/hot.png` | 128 × 128 | 28 px | Layered red, orange and yellow flame with sparks. |

`welcome/film/` holds the moving parts of the welcome film: the logo's head without its blocks, the blocks, a spark, the star of `welcome/levelup.png` and the three flames at three times their size. They are cut from the files above with `python tools/asset_pipeline/cut_welcome_film.py`; nothing in them is new art.
