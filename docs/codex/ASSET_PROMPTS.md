# Codex image generation — Emoji Battery

Run each **Chat** below in its own Codex chat, opened on the `battery_customize` folder.
Chats are independent — run them in parallel. Paste the **Shared style** block + the chat's block.

The app already runs without these images (it draws fallbacks). As soon as a PNG lands at the
exact path below, the app shows it — **no code change needed**. Paths and names must match exactly.

Design reference for look & feel: `docs/reference/target_app/*.png` (pastel pink/lavender, kawaii).

---

## Shared style (paste at the top of every chat)

```
You are generating PNG art for a Flutter app in this repo (Emoji Battery — cute status bar battery
customizer). Do NOT edit any code. Only create image files at the exact paths I list.

Style for everything: kawaii / chibi sticker style, soft pastel palette (pink #FF8FC7, lavender #B98BFF,
baby blue #7FD6FF, mint #8BE3A8, butter #FFD36E, peach #FFA48F), thick clean rounded outlines,
soft cel shading with small white highlights, friendly faces, no text unless asked, no watermark,
consistent look across every image in this chat.

Workflow (fast + consistent): for each group, generate ONE sprite sheet (grid as described, equal
cells, plenty of padding, plain flat #00FF00 green background unless transparent is supported),
save it to tools/sheets/<group>.png, then slice it with
  python3 tools/slice_sheet.py tools/sheets/<group>.png <rows> <cols> <out_dir> <prefix> [--key-green]
which writes <out_dir>/<prefix>01.png ... (row-major order), trims and makes the background transparent.
Check every output file opens and looks right; regenerate any bad cell individually.
Transparent background = required unless I say "full bleed".
```

---

## Chat 1 — Brand, splash, onboarding
| Path | Size | Content |
|---|---|---|
| `assets/images/brand/app_icon.png` | 1024×1024, full bleed | Pink→lavender gradient tile, cute brown bear hugging a glossy pink battery showing "85%" (text allowed here). |
| `assets/images/brand/splash_mascot.png` | 900×900, transparent | Same bear (wearing a little blue night cap) peeking over a big glossy pink battery with "85%" in white bold rounded text. Match `docs/reference/target_app/01_splash.png`. |
| `assets/images/brand/splash_bg.png` | 1080×2400, full bleed | Dreamy pastel pink/lavender/baby-blue clouds gradient with tiny sparkles; mostly empty center (mascot goes on top). |
| `assets/images/onboarding/onb_1.png` | 1080×1300, full bleed | Phone mockup showing a cute bunny battery in the status bar, a white bunny painting with a palette, hearts, stars, pastel clouds. "Create your own emoji battery". See `target_app/04_onboarding.png`. |
| `assets/images/onboarding/onb_2.png` | 1080×1300, full bleed | Same world: floating status-bar strips with different cute batteries (corgi, hedgehog, pixel heart), sliders and color dots — "easy customization". |
| `assets/images/onboarding/onb_3.png` | 1080×1300, full bleed | Same world: a shocked kawaii cat looking at a battery showing "150%" with ?! bubbles — "battery troll / prank". |

## Chat 2 — Feature cards, premium, empty states
All transparent, ~720×720 unless noted.
| Path | Content |
|---|---|
| `assets/images/customize/card_status_bar.png` | Two stacked status-bar battery pills: a pink battery with a bear peeking + "85%", and a rainbow battery with wifi icon + bear. Match `target_app/10_customize_tab.png` big card. |
| `assets/images/customize/card_notch.png` | A rounded phone top with a black pill notch decorated with cat ears and a bow. |
| `assets/images/customize/card_animation.png` | A tiny white kitten running on a status bar line, motion lines. |
| `assets/images/customize/card_troll.png` | A phone showing a green battery "150%" with a lightning bolt, a shocked emoji face and a confused emoji face around it. |
| `assets/images/settings/premium_crown.png` | 512×512 glossy pink/magenta crown with gold gems, slight tilt. |
| `assets/images/common/empty_favorites.png` | 600×600 cute lavender heart character hugging a pillow, sleepy. |
| `assets/images/common/empty_search.png` | 600×600 cute bunny holding a magnifying glass, confused. |

## Battery skins (Chats 3 & 4) — ONE image per category, 12 batteries in it
Do **not** generate batteries one by one. For each category generate **one single image** that
contains all 12 batteries in a grid, then slice it. This keeps style, size and proportions identical.

Each battery: horizontal battery (rounded body + small cap on the RIGHT), glossy, ~70% charge fill
in a pastel colour, the character hugs / peeks over / sits on the battery (may overflow the top
edge). Final files: **512×256 transparent**, `b_01.png … b_12.png` (row-major order).

**Prompt to paste (once per category, change the folder + list):**
```
Generate ONE image (landscape, 2048×1536) that is a sprite sheet: a grid of 3 rows × 4 columns,
12 equal cells, each cell contains exactly one cute kawaii battery icon centered with big padding,
nothing crossing cell borders, plain flat pure green #00FF00 background, no grid lines, no text.
All 12 batteries: same horizontal battery shape and size (rounded body, small cap on the right,
glossy, thick clean outline, ~70% pastel charge fill), each with a different character hugging or
peeking over the top. Characters left→right, top→bottom:
<12 characters from the table below>
Save it as tools/sheets/batteries_<category>.png, then run:
python3 tools/slice_sheet.py tools/sheets/batteries_<category>.png 3 4 assets/images/batteries/<category> b_ --key-green --size 512x256
Show me the 12 output files.
```

The same "one image, many items" method applies to every grid below (emojis, troll, backgrounds,
animations, notch) — only rows/cols, folder, prefix and `--size` change.

### Chat 3 — batteries: trending, cute, animal
| Folder | 12 characters in order (01→12) |
|---|---|
| `assets/images/batteries/trending/` | bear, bunny, fox, cat, panda, chick, unicorn, frog, koala, hamster, tiger, puppy |
| `assets/images/batteries/cute/` | pink heart, cherry blossom, strawberry, ribbon bow, cupcake, rainbow, star, lollipop, cloud, butterfly, sparkle, peach |
| `assets/images/batteries/animal/` | dog, cat, mouse, hamster, rabbit, fox, bear, panda, koala, tiger, lion, cow |

### Chat 4 — batteries: halloween, football, kpop, food
| Folder | 12 characters in order |
|---|---|
| `assets/images/batteries/halloween/` | pumpkin, ghost, bat, spider, witch hat, skull (cute), spider web, candy, vampire, moon, crystal ball, black cat |
| `assets/images/batteries/football/` | ball, trophy, goal net, boots, stadium, jersey, gold medal, megaphone, gloves, target, flame, star |
| `assets/images/batteries/kpop/` | microphone, purple heart, headphones, sparkles, dancer, music notes, glitter star, pink heart, disco ball, camera, note, crown |
| `assets/images/batteries/food/` | donut, pizza, burger, fries, ice cream, cake, watermelon, ramen, sushi, bubble tea, cookie, croissant |

## Emoji stickers (Chats 5 & 6)
Each emoji: **256×256 transparent**, round kawaii sticker of the subject (white sticker border optional),
must read well tiny (status bar ~24px). ONE sheet image per category (2048×1536, **3×4**, green bg),
then `python3 tools/slice_sheet.py tools/sheets/emojis_<category>.png 3 4 assets/images/emojis/<category> e_ --key-green --size 256x256`.
Same subject lists as the batteries above (same folder names under `assets/images/emojis/`).

### Chat 5 — emojis: trending, cute, animal, halloween
`assets/images/emojis/trending/`, `.../cute/`, `.../animal/`, `.../halloween/` — subjects = same order as the battery tables.

### Chat 6 — emojis: football, kpop, food
`assets/images/emojis/football/`, `.../kpop/`, `.../food/` — subjects = same order as the battery tables.

## Chat 7 — Backgrounds, troll, animations, notch
| Path pattern | Size | Content (01→N) |
|---|---|---|
| `assets/images/backgrounds/bg_01.png … bg_12.png` | 1080×140, full bleed (status bar strip) | 01 blue sky + clouds, 02 night + stars, 03 crescent moon purple, 04 sakura pink, 05 rainbow pastel, 06 snow, 07 clover mint, 08 ocean waves, 09 warm sunset, 10 lavender sparkles, 11 candy stripes, 12 sunny yellow. Keep the middle calm (icons sit on top). Sheet 6×2 → prefix `bg_`. |
| `assets/images/troll/t_01.png … t_12.png` | 512×256 transparent | Funny "fake level" batteries, same battery shape as skins: 01 penguin + full green battery, 02 bear, 03 bunny, 04 chick, 05 cat, 06 dog, 07 fox, 08 panda, 09 frog, 10 koala, 11 hamster, 12 tiger — expressions exaggerated (shocked, smug, crying laughing). Sheet 3×4 → prefix `t_`. |
| `assets/images/animations/a_01.png … a_06.png` | 256×256 transparent | Status-bar pets (static thumbnail, Lottie later): 01 sleepy white cat, 02 happy dog, 03 hopping bunny, 04 waving bear, 05 unicorn, 06 dancing chick. Sheet 2×3 → prefix `a_`. |
| `assets/images/notch/n_01.png … n_08.png` | 256×256 transparent | Small decorations that sit inside/around a black pill notch: 01 cat ears, 02 ribbon bow, 03 heart, 04 bunny ears, 05 star, 06 sakura, 07 bear ears, 08 butterfly. Sheet 2×4 → prefix `n_`. |

---

## After generating
1. `flutter run` — images appear automatically (hot restart, not hot reload, for new assets).
2. Delete `tools/sheets/` if you don't want sheets in the repo.
3. Tick the "Codex assets" row in `AGENTS.md` → Progress.

## Later (not now)
- Lottie animations for charging / pets (`assets/lottie/`).
- Sticker packs + Dynamic Island + Pet On Screen art (Home first row — later phase).
