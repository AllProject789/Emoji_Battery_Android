# New battery categories (2026-11-19) — cartoon / 3D style

Reference app (Emoji Battery Icon) has ~25 categories (Fruit, Love, Nature, Bunnies, Heart, Cute, Animal …) where the
**battery body itself is the theme** (a watermelon-shaped battery, a pineapple jar, a bunny face…), glossy 3D toy
render look. Our old art = a character sitting on a plain battery, which looks basic. Do NOT copy licensed
characters (Snoopy, Sanrio, NBA/NFL…): all subjects below are original/generic.

Slicer: `tools/watch_sheets.py` (already knows the new names). Save each sheet as
`tools/sheets/batteries_<id>.png` (3×4 → `assets/images/batteries/<id>/b_01..12.png`) and, if quota allows,
`tools/sheets/emojis_<id>.png` (round glossy 3D sticker of the same subject, no battery).

Open ONE ChatGPT chat per category in parallel tabs (Plus account), attach the style refs, paste STYLE then the row.

## STYLE (paste first)
```
Make cute, glossy 3D cartoon icons (soft toy / vinyl-figure render, rounded chunky shapes, shiny highlights,
saturated yet friendly colours, thick soft outline) for a phone status-bar battery app. In EVERY icon the
BATTERY ITSELF is shaped like or built from the theme object (e.g. a watermelon slice that is the battery, a
bunny head whose body is the battery) with a small battery cap and a visible charge level of about 70%
(colourful segments or liquid fill). Some cells may have a tiny cute face on the object. Readable at 40px wide.
No text, no letters, no numbers, no watermark, no shadow on the background.
```

## CATEGORY (one per chat)
```
Make ONE image, landscape 1536x1024: a sprite sheet grid of 3 rows x 4 columns = 12 equal cells.
Each cell has exactly ONE battery icon, centered, about 70% of the cell width, with generous empty padding;
nothing touches or crosses cell borders; no grid lines; background is flat solid pure green #00FF00 everywhere
(chroma key). All 12 icons the same overall size. Order left→right, top→bottom:
1 … 12: <subjects>
```

| Save as (`tools/sheets/…`) | 12 subjects (1→12) |
|---|---|
| `batteries_fruit.png` | watermelon slice, strawberry, pineapple, banana, cherries, orange, grapes, peach, lemon, kiwi, red apple, blueberries |
| `batteries_love.png` | pink heart, love letter envelope, red rose, cupid bunny with bow, heart balloon, gift box with ribbon, diamond ring, chocolate box, two chibi hugging, love birds, heart padlock, flower bouquet |
| `batteries_nature.png` | pink flower, sunflower, red mushroom, green leaf, tree, cactus, rainbow cloud, mountain, waterfall, four-leaf clover, butterfly, cherry blossom branch |
| `batteries_bunnies.png` | pink bunny, white bunny holding carrot, bunny with balloon, bunny in hoodie, bunny with bow, sleeping bunny, bunny on cloud, bunny with strawberry, grey bunny, bunny with moon, bunny with heart, bunny with flowers |
| `batteries_ocean.png` | whale, dolphin, jellyfish, octopus, crab, sea turtle, seahorse, starfish, cute shark, clownfish, seashell, mermaid tail |
| `batteries_sweets.png` | donut, cupcake, ice cream cone, lollipop, macaron, wrapped candy, cake slice, cookie, chocolate bar, popsicle, cotton candy, pudding |
| `batteries_space.png` | astronaut, rocket, ringed planet, alien UFO, crescent moon, shooting star, comet, satellite, cute robot, galaxy swirl, sun, telescope |
| `batteries_dino.png` | T-rex, triceratops, stegosaurus, dino egg hatching, pterodactyl, brontosaurus, volcano, dino footprint, baby dino in egg shell, dino skull, palm tree, fossil bone |

Emoji sheets: same subjects, prompt tweak: "round glossy 3D sticker of the subject (NO battery), white sticker border".
