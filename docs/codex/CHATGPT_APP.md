# Battery art with the ChatGPT app (one image per category)

The current batteries are drawn placeholders. Make the real ones in the **ChatGPT app**, in the
style of the reference app (chibi characters fused with batteries).

## Flow
1. Start the watcher once (Claude may already be running it):
   `tools/.venv/bin/python tools/watch_sheets.py`
2. In ChatGPT: new chat → attach the 4 style refs from `docs/codex/style_refs/`
   (`ref_trending_row.png`, `ref_more_rows.png`, `ref_halloween_row.png`, `ref_splash_battery.png`)
   → paste the **Style prompt**, then one **Category prompt**.
3. Download the image and save it into `tools/sheets/` with the exact name shown
   (e.g. `tools/sheets/batteries_trending.png`). The watcher slices it into
   `assets/images/batteries/trending/b_01.png … b_12.png` within seconds and moves the sheet to
   `tools/sheets/done/`.
4. Hot **restart** the app (new assets need a restart) — the art replaces the placeholders.
Bad cell? Regenerate the sheet (or ask ChatGPT to redo just that cell and paste it back in place).

Several chats can run in parallel (one per category).

## Style prompt (paste first in every chat)
```
Look at the attached reference images: cute status-bar battery icons from a mobile app.
Match that style exactly: chibi / kawaii characters FUSED with a battery icon — the character
hugs, rides, peeks out of, or is printed on the battery. Mix battery shapes like the reference
(mostly horizontal pills with a small cap on the right, some vertical, some chunky/rounded),
glossy highlights, thick clean dark outline, bright saturated pastel colours, visible charge
level segments or fill (~70%), readable at tiny sizes. No text, no letters, no numbers,
no watermark, no shadows on the background.
```

## Category prompt (one per chat — change the save name + list)
```
Make ONE image, landscape 1536x1024: a sprite sheet grid of 3 rows x 4 columns = 12 equal cells.
Each cell has exactly ONE battery icon, centered, about 70% of the cell width, with generous
empty padding; nothing touches or crosses cell borders; no grid lines; background is flat
solid pure green #00FF00 everywhere (chroma key). All 12 icons the same overall size.
Order left→right, top→bottom:
1 … 12: <paste the 12 subjects>
```

| Save as (`tools/sheets/…`) | 12 subjects (1→12) |
|---|---|
| `batteries_trending.png` | brown bear, white bunny, fox, ginger cat, panda, yellow chick, unicorn, frog, koala, hamster, tiger cub, puppy |
| `batteries_cute.png` | pink heart, cherry blossom, strawberry, ribbon bow, cupcake, rainbow, star, lollipop, cloud, butterfly, sparkle, peach |
| `batteries_animal.png` | shiba dog, black cat, mouse, hamster, lop rabbit, red fox, teddy bear, panda, koala, tiger, lion, cow |
| `batteries_halloween.png` | pumpkin, ghost, bat, spider, witch hat, cute skull, spider web, candy corn, vampire, crescent moon, crystal ball, black cat |
| `batteries_football.png` | football player (blue/white kit), player (red/yellow kit), player (white/red kit), player holding trophy, ball, gold trophy, goal net, boots, stadium, jersey, gold medal, goalkeeper gloves |
| `batteries_kpop.png` | idol with microphone, purple heart lightstick, headphones, sparkles, dancer, music notes, glitter star, pink heart, disco ball, camera, album, crown |
| `batteries_food.png` | donut, pizza slice, burger, fries, ice cream, cake, watermelon, ramen, sushi, bubble tea, cookie, croissant |

## Other sheets (same flow)
| Save as | Grid | Prompt tweak |
|---|---|---|
| `emojis_<category>.png` | 3×4 | "round kawaii sticker of the subject (no battery), white sticker border" — same 12 subjects |
| `troll.png` | 3×4 | batteries with exaggerated shocked/smug/crying-laughing characters, full or overflowing charge |
| `animations.png` | 2×3 (1536×1024) | sleepy white cat, happy dog, hopping bunny, waving bear, unicorn, dancing chick — tiny status-bar pets |
| `notch.png` | 2×4 | decorations around a black pill notch: cat ears, bow, heart, bunny ears, star, sakura, bear ears, butterfly |
| `backgrounds.png` | 6 rows × 2 cols, NO green (full bleed tiles) | thin wide status-bar strips: sky+clouds, night stars, moon, sakura, rainbow, snow, clover, ocean, sunset, lavender sparkles, candy stripes, sunny |

Brand / onboarding / feature-card art (single images) → see `ASSET_PROMPTS.md` Chats 1–2; save
those straight to their final `assets/images/...` paths (no slicing).

## Parallel generation in Brave (what worked, 2026-11-19)
- The Plus account lives in **Brave**. Connect the Claude extension there (`list_connected_browsers` → `select_browser` with the Brave device).
- Open one tab per sheet/category, send every prompt in the same batch (type each as ONE line; a newline sends early), wait ~40 s, then download each tab's newest large `<img>` with `fetch(img.src)` → `<a download="batteries_<cat>.png">` → move to `tools/sheets/` → `watch_sheets.py --once`.
- Keep prompts simple. Long multi-tile prompts or "police/security"-sounding wording can trigger a false content-policy refusal; re-send a shorter version in the same chat.
- Portrait art (onboarding 1080×1300): ask for "4:5 portrait", then cover-crop to size with Pillow.
