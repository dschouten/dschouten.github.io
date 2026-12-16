# dschouten.github.io

Home page and download site for:

- **Proton Drive Client**: an unofficial GNOME client for Proton Drive (`/protondrive-client/`)
- **Guardian**: family screen time, app control and internet filtering for a shared Ubuntu desktop (`/guardian/`)
- **Inkbridge**: a reMarkable 2 companion for macOS and Linux (`/inkbridge/`)

Each app has an overview (with the download), a manual and an architecture page.

## Layout

| Path | What |
|---|---|
| `_layouts/base.html` | page shell: header, product sub-navigation, footer |
| `_layouts/doc.html` | manual and architecture pages (sticky table of contents from front matter `toc:`) |
| `_includes/` | icons, sub-navigation, download box |
| `_data/apps.yml` | per-app name, icon, version, download file, size, SHA-256 |
| `<app>/SHA256SUMS.txt` | each app's checksums file, made from `_data/apps.yml` when the site is built; the download boxes link to it |
| `assets/css/site.css` | all styling; each app's accent colour comes from `body[data-app]` |
| `assets/js/site.js` | theme toggle, copy buttons, table-of-contents highlighting, reveal on scroll |
| `assets/img/` | icons and screenshots (rendered from each app's demo data, no real accounts) |

## Preview

```sh
jekyll serve        # Ubuntu: sudo apt install jekyll
```

Then open http://localhost:4000. GitHub Pages builds the site itself when you push to `main`.

## Publishing a new .deb

Downloads are attached to releases of **this** repository, because the app repositories are
private:

```sh
scripts/publish-deb.sh pdc ~/Code/protondrive-client/build/deb/protondrive-client_X.Y.Z_amd64.deb
git commit -am "Proton Drive Client X.Y.Z" && git push
```

The script creates the release `protondrive-client-vX.Y.Z`, uploads the file, and updates
the version, size and SHA-256 in `_data/apps.yml`. For Guardian (once released), add `tag`,
`file`, `size`, `installed_size`, `sha256`, `arch` and `license` fields as for `pdc`, or let
the script add them. Guardian ships two packages, so its download box will need a second
file when it's published.

## Publishing Inkbridge

Inkbridge ships four files (two macOS `.dmg`, a Linux `.deb` and an AppImage), built in the
Inkbridge repo with `npm run dist:mac` and `npm run dist:linux`. They are attached to a release
`inkbridge-vX.Y.Z` of this repository:

```sh
gh release create inkbridge-vX.Y.Z --title "Inkbridge X.Y.Z" --notes "..." \
  out/Inkbridge-X.Y.Z-mac-arm64.dmg out/Inkbridge-X.Y.Z-mac-x64.dmg \
  out/Inkbridge-X.Y.Z-linux-amd64.deb out/Inkbridge-X.Y.Z-linux-x86_64.AppImage
```

Then update `version`, `tag` and each file's `name`, `size` and `sha256` under `inkbridge` in
`_data/apps.yml`. The screenshots in `assets/img/inkbridge/` come from a made-up demo library
(handwriting drawn from a Hershey script font), not from a real tablet.
