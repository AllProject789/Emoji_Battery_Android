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
2. For a new category, add it to its section in `scripts/categories.json`. The app also needs the category in
   its `MockCatalog` (GitLab) before it shows up.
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
