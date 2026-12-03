# emoji-battery-catalog

Battery art for the **Emoji Battery Customize** Android app. The app's code lives on GitLab. This
repo holds only the images plus a versioned JSON catalog. The app downloads single files on demand
from `raw.githubusercontent.com` (jsDelivr as fallback) and caches them on the phone. It never
clones this repo.

## Layout

```text
catalog/
  manifest.json              catalog_version, totals, one entry per category
  batteries/<category>.json  every battery: id, image_url, width/height, bytes, sha256
images/batteries/<category>/b_NN.webp   the battery images (WebP)
scripts/
  categories.json            category order + display titles
  generate_catalog.py        validates the images and regenerates catalog/ (stdlib only)
```

Image URL pattern used by the app:

```text
https://raw.githubusercontent.com/AllProject789/Emoji_Battery_Android/main/images/batteries/<category>/b_NN.webp
```

## Adding or changing batteries

1. Put WebP files in `images/batteries/<category>/` named `b_01.webp`, `b_02.webp`, …
   (convert with `cwebp -q 75 -alpha_q 100 in.png -o b_01.webp`; keep each file under 300 KB).
2. For a new category, add it to `scripts/categories.json`. The app also needs the category in
   its `MockCatalog` (GitLab) before it shows up.
3. Validate and regenerate the catalog:

   ```bash
   python3 scripts/generate_catalog.py --check
   python3 scripts/generate_catalog.py
   ```

4. Commit and push (never force-push):

   ```bash
   git add -A && git commit -m "Add <category> batteries" && git push
   ```

Notes:
- The app caches each file by path. To change an existing image, give it a **new file name** so
  phones that already downloaded the old one fetch the new one.
- Keep the repo public, because the app downloads anonymously.
