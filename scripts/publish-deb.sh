#!/usr/bin/env bash
# Publish a .deb as a GitHub release of this repository and point the site at it.
#
#   scripts/publish-deb.sh pdc /path/to/protondrive-client_0.1.2_amd64.deb
#
# Creates release <slug>-v<version> with the .deb attached, then updates the
# app's entry in _data/apps.yml (version, tag, file, size, installed size,
# sha256, available: true). Review the diff, commit and push to update the site.
set -euo pipefail
cd "$(dirname "$0")/.."

key="${1:?usage: $0 <app key in _data/apps.yml> <file.deb>}"
deb="${2:?usage: $0 <app key in _data/apps.yml> <file.deb>}"
[ -f "$deb" ] || { echo "no such file: $deb" >&2; exit 1; }

pkg=$(dpkg-deb -f "$deb" Package)
version=$(dpkg-deb -f "$deb" Version)
file=$(basename "$deb")
tag="$pkg-v$version"
sha=$(sha256sum "$deb" | cut -d' ' -f1)
size=$(numfmt --to=si --suffix=B --format=%.1f "$(stat -c %s "$deb")" | sed 's/\([0-9]\)\([A-Z]\)/\1 \2/')
inst=$(numfmt --to=si --suffix=B --format=%.1f "$(( $(dpkg-deb -f "$deb" Installed-Size) * 1024 ))" | sed 's/\([0-9]\)\([A-Z]\)/\1 \2/')
repo=$(sed -n 's/^downloads_repo: *//p' _config.yml)

grep -q "^$key:" _data/apps.yml || { echo "no '$key:' entry in _data/apps.yml" >&2; exit 1; }

echo "Package $pkg $version → release $tag on $repo"
if gh release view "$tag" -R "$repo" >/dev/null 2>&1; then
  gh release upload "$tag" "$deb" -R "$repo" --clobber
else
  notes="$pkg $version"$'\n\n'"SHA-256: \`$sha\`"
  gh release create "$tag" "$deb" -R "$repo" --title "$pkg $version" --notes "$notes"
fi

python3 - "$key" "$version" "$tag" "$file" "$size" "$inst" "$sha" <<'PY'
import re, sys
key, version, tag, file, size, inst, sha = sys.argv[1:]
path = "_data/apps.yml"
text = open(path).read()
start = re.search(rf"^{re.escape(key)}:\n", text, re.M).end()
nxt = re.search(r"^\S", text[start:], re.M)
end = start + nxt.start() if nxt else len(text)
block = text[start:end]
for field, value in [("available", "true"), ("version", version), ("tag", tag), ("file", file),
                     ("size", size), ("installed_size", inst), ("sha256", sha)]:
    pat = rf"^(  {field}:).*$"
    if re.search(pat, block, re.M):
        block = re.sub(pat, rf"\g<1> {value}", block, count=1, flags=re.M)
    else:
        block = block.rstrip("\n") + f"\n  {field}: {value}\n"
open(path, "w").write(text[:start] + block + text[end:])
PY
git --no-pager diff --stat -- _data/apps.yml || true
echo "Updated _data/apps.yml. Commit and push to publish the new links."
