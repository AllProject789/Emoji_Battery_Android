# emoji-battery-catalog

All catalog art (batteries, emojis, stickers, notch, backgrounds, troll, animations, pets) for the **Emoji Battery Customize** Android app. The app's code lives on GitLab. This
repo holds only the images plus a versioned JSON catalog. The app downloads single files on demand
from `raw.githubusercontent.com` (jsDelivr as fallback) and caches them on the phone. It never
clones this repo.

## Layout

```text
catalog/
  manifest.json              catalog_version, totals, every section + its category files
  batteries/<category>.json  items: id, image_url, width/height, animated, bytes, sha256
  emojis/ stickers/ pets/ pet_frames/<category>.json
  notch.json backgrounds.json troll.json animations.json   flat sections (no categories)
  app_index.json             plain file list; copy to the app as assets/config/remote_index.json
images/
  batteries/<category>/b_NN.webp   emojis/<category>/e_NN.webp
  stickers/<category>/s_NN.webp    (animated WebP allowed)
  pets/<category>/<name>.webp      pet_frames/<category>/<name>_<pose>.webp
  notch/n_NN.webp  backgrounds/bg_NN.webp  troll/t_NN.webp  animations/a_NN.webp
scripts/
  categories.json            sections, category order + display titles
  generate_catalog.py        validates the images and regenerates catalog/ (stdlib only)
```

Image URL pattern used by the app (same for `stickers/<category>/s_NN.webp` and `notch/n_NN.webp`):

```text
https://raw.githubusercontent.com/AllProject789/Emoji_Battery_Android/main/images/batteries/<category>/b_NN.webp
```

## Adding or changing art

1. Put WebP files in `images/batteries/<category>/` (`b_01.webp`, …), `images/stickers/<category>/`
   (`s_01.webp`, …) or `images/notch/` (`n_01.webp`, …). Any number of files per category: the app
   lists whatever is in the folder (View More pages through them, 30 at a time). Keep the number in
   the file name unique per category; it becomes the item id (`battery_<category>_<number>`).
   (convert with `cwebp -q 75 -alpha_q 100 in.png -o b_01.webp`; keep each file under 300 KB).
2. For a new category, add it to its section in `scripts/categories.json`. The app reads the category title/order from the index; no `MockCatalog` edit is required for a new category.
3. Validate and regenerate the catalog:

   ```bash
   python3 scripts/generate_catalog.py --check
   python3 scripts/generate_catalog.py
   ```

4. Optional, for the next app build: copy `catalog/app_index.json` to the app repo as
   `assets/config/remote_index.json`. The installed app already picks up new items and categories
   on its own: it downloads `app_index.json` in the background (used from the next start) and asks
   for `catalog/<kind>/<category>.json` whenever a View More screen opens.
5. Commit and push (never force-push):

   ```bash
   git add -A && git commit -m "Add <category> art" && git push
   ```

Notes:
- The app caches each file by path. To change an existing image, give it a **new file name** so
  phones that already downloaded the old one fetch the new one.
- Keep the repo public, because the app downloads anonymously.

## Recovered collections (2026-12-03)

Imported 645 recovered items across 46 battery/emoji/sticker/pet collections. Existing image files and saved IDs were retained. `scripts/imported_sources.json` records original URLs and source hashes; imports are idempotent. Bugs Bunny battery/emoji collections were not available and were skipped. No empty categories were added. Food and Cute Food share the existing `food` category.

Pet packs contain all 24 pose frames and a still `_1` UI preview. The app's native renderer animates supported run/sit/jump/action poses. Source art faces left, so imported frames face right to match the renderer. Sticker Lotties were rendered using Flutter's Lottie renderer and encoded as looping animated WebP (source timing retained, at most 24fps/256px, adaptively reduced to meet the 300KB per-file limit). Original source JSON remains in the local recovery pack.

`scripts/item_order.json` lists presentation file names independently of saved IDs. The generator writes that order into each category list and the `item_order` section of `app_index.json`. Christmas reference items are deterministically shuffled first, then existing own artwork is appended. The updated Flutter `AssetIndex` honors this metadata; older app builds keep filename order. To change an order, update that JSON and regenerate.

App integration tools (in the Flutter workspace): `tools/import_live_catalog.py`, `tools/render_catalog_lottie.dart`, `tools/encode_catalog_animation.py`. After import/render, run the generator and copy `catalog/app_index.json` to `assets/config/remote_index.json`. The app reads the newest index at the next start. There are 50 backgrounds, including the 14 illustrated reference strips; plain-color reference strips were excluded.
