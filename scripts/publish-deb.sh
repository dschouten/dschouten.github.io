#!/usr/bin/env bash
# Point the site at one app's .deb packages.
#
# An app with its own public repo (`repo:` in _data/apps.yml) publishes its
# packages there; this fetches the .debs from that repo's release (latest, or
# the tag given) and records them:
#
#   scripts/publish-deb.sh guardian            # latest release of the app's repo
#   scripts/publish-deb.sh guardian v0.2.6
#
# Any other app's packages are attached to a release <slug>-v<version> of this
# repository (created, or updated if it exists):
#
#   scripts/publish-deb.sh pdc ~/Code/protondrive-client/build/deb/protondrive-client_X.Y.Z_amd64.deb
#
# All packages must have the same version. Then the app's entry in
# _data/apps.yml (available, version, tag, files) is rewritten. Review, commit
# and push.
set -euo pipefail
cd "$(dirname "$0")/.."

key="${1:?usage: $0 <app key in _data/apps.yml> [tag | file.deb...]}"; shift
field() { python3 -c 'import sys,yaml; print(yaml.safe_load(open("_data/apps.yml"))[sys.argv[1]].get(sys.argv[2]) or "")' "$key" "$1"; }
slug=$(field slug)
app_repo=$(field repo)

if [ -n "$app_repo" ]; then
  tag="${1:-$(gh release view -R "$app_repo" --json tagName -q .tagName)}"
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  gh release download "$tag" -R "$app_repo" -p '*.deb' -D "$tmp"
  set -- "$tmp"/*.deb
  [ -f "$1" ] || { echo "no .deb files in $app_repo release $tag" >&2; exit 1; }
fi
[ $# -ge 1 ] || { echo "usage: $0 <app key> <file.deb>..." >&2; exit 1; }
for deb in "$@"; do [ -f "$deb" ] || { echo "no such file: $deb" >&2; exit 1; }; done
repo=$(sed -n 's/^downloads_repo: *//p' _config.yml)

version=""
for deb in "$@"; do
  v=$(dpkg-deb -f "$deb" Version)
  [ -z "$version" ] || [ "$v" = "$version" ] || { echo "version mismatch: $deb is $v, expected $version" >&2; exit 1; }
  version=$v
done
if [ -n "$app_repo" ]; then
  echo "Using $# package(s), version $version, from release $tag on $app_repo"
else
tag="$slug-v$version"
echo "Publishing $# package(s), version $version → release $tag on $repo"
if gh release view "$tag" -R "$repo" >/dev/null 2>&1; then
  gh release upload "$tag" "$@" -R "$repo" --clobber
else
  notes="$slug $version"$'\n'
  for deb in "$@"; do notes+=$'\n'"- \`$(basename "$deb")\`  SHA-256 \`$(sha256sum "$deb" | cut -d' ' -f1)\`"; done
  gh release create "$tag" "$@" -R "$repo" --title "$slug $version" --notes "$notes"
fi
fi

python3 - "$key" "$version" "$tag" "$@" <<'PY'
import hashlib, os, subprocess, sys, yaml
key, version, tag, *debs = sys.argv[1:]
path = "_data/apps.yml"
header = "".join(l for l in open(path) if l.startswith("#"))
data = yaml.safe_load(open(path))

def si(n):
    for unit in ("B", "kB", "MB", "GB"):
        if n < 1000 or unit == "GB":
            return f"{n:.0f} {unit}" if unit == "B" else f"{n:.1f} {unit}"
        n /= 1000

files = []
for deb in debs:
    field = lambda f: subprocess.check_output(["dpkg-deb", "-f", deb, f], text=True).strip()
    files.append({
        "name": os.path.basename(deb),
        "package": field("Package"),
        "size": si(os.path.getsize(deb)),
        "installed_size": si(int(field("Installed-Size")) * 1024),
        "sha256": hashlib.sha256(open(deb, "rb").read()).hexdigest(),
    })
app = data[key]
order = list(app.get("packages") or {})
files.sort(key=lambda f: order.index(f["package"]) if f["package"] in order else len(order))
for old in ("file", "size", "installed_size", "sha256"):
    app.pop(old, None)
app.update(available=True, version=version, tag=tag, files=files)
with open(path, "w") as out:
    out.write(header)
    yaml.safe_dump(data, out, sort_keys=False, allow_unicode=True, width=1000)
PY
git --no-pager diff --stat -- _data/apps.yml || true
echo "Updated _data/apps.yml. Commit and push to publish the new links."
