# Sticker art (ChatGPT) — 5 sheets + 1 card image

Watcher: `tools/.venv/bin/python tools/watch_sheets.py` (slices anything saved in `tools/sheets/`).
Each chat: attach `docs/codex/style_refs/sticker_style_ref.png`, paste **Base prompt** + one **list**,
download, save as the exact name into `tools/sheets/`. Slices land in
`assets/images/stickers/<category>/s_01..12.png`. Hot **restart** the app afterwards.

## Base prompt (same for every sheet)
```
The attached screenshot shows the STYLE I want (do not copy those exact characters): cute chibi / kawaii stickers, full-body little characters in motion, soft cel shading, clean thin dark outline, warm pastel colours, tiny motion puffs, original designs, no famous people, no brands, no logos. Make ONE image, landscape 1536x1024: a sprite sheet grid of 3 rows x 4 columns = 12 equal cells. Each cell has exactly ONE sticker, centered, about 70% of the cell size, with generous empty padding; nothing touches or crosses cell borders; no grid lines; no text, letters or numbers; background is flat solid pure green #00FF00 everywhere (chroma key), no shadows on the background. All 12 the same overall size. Order left to right, top to bottom:
```

| Save as (`tools/sheets/…`) | List to append (1 → 12) |
|---|---|
| `stickers_chibi.png` | 1 girl in pink kimono running with a paper lantern, 2 boy waving hello, 3 girl holding a pink balloon, 4 girl reading a book, 5 boy riding a skateboard, 6 girl in yukata with a fan, 7 boy eating ice cream, 8 girl dancing, 9 sleepy boy hugging a pillow, 10 girl with a yellow umbrella, 11 little ballerina, 12 kid astronaut floating |
| `stickers_love.png` | 1 pink heart with a happy face, 2 love letter with a heart seal, 3 heart with an arrow, 4 red rose, 5 heart-shaped gift box, 6 two hearts hugging, 7 teddy bear holding a heart, 8 sparkling ring, 9 heart chocolate box, 10 flower bouquet, 11 beating heart with sparkles, 12 blushing girl with heart eyes |
| `stickers_festival.png` | 1 girl with a red paper lantern, 2 smiling mooncake, 3 star lantern on a stick, 4 glowing diya oil lamp, 5 colorful firework burst, 6 Christmas tree, 7 kid in a Santa outfit, 8 snowman with a scarf, 9 kid in a pumpkin costume, 10 Easter bunny with an egg, 11 red envelope with a gold coin, 12 kids doing a dragon dance |
| `stickers_sports.png` | 1 kid footballer in a blue/white kit kicking a ball, 2 kid footballer in a red kit celebrating, 3 kid lifting a gold trophy, 4 soccer ball with a happy face, 5 kid goalkeeper diving, 6 kid playing basketball, 7 kid playing cricket, 8 kid playing tennis, 9 kid running a race, 10 kid swimming, 11 kid riding a bicycle, 12 gold medal with a smile |
| `stickers_pets.png` | 1 ginger cat, 2 shiba puppy, 3 white bunny, 4 hamster, 5 parrot, 6 turtle, 7 goldfish, 8 fox, 9 panda, 10 koala, 11 unicorn, 12 penguin |

## Sticker entry card (single image, no slicing)
Save straight to `assets/images/customize/card_stickers.png` (used on Home "Sticker" and Customize cards):
```
Square 1024x1024, transparent or pure white background, no text: a cute kawaii composition for a "stickers" feature card — a yellow rounded phone-frame sticker with a chibi puppy inside, a fluffy white puppy sticker beside it and a small pink heart floating above; same chibi style as the attached screenshot, soft shading, clean outline, pastel colours.
```
