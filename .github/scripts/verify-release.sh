#!/usr/bin/env bash
# Verifies that the DRAFT release for release/manifest.json matches the manifest.
# Requires: gh, jq, sha256sum. Env: GH_TOKEN, GITHUB_REPOSITORY.
# Usage: bash verify-release.sh <download-dir>
# Outputs (to $GITHUB_OUTPUT if set): version, tag, release_id
set -euo pipefail

MANIFEST="release/manifest.json"
REPO="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY not set}"
OUT_DIR="${1:-dl}"

fail() { echo "::error::$*"; exit 1; }

[[ -f "$MANIFEST" ]] || fail "$MANIFEST not found"

# ---- 1. Validate the manifest itself ---------------------------------------
version=$(jq -er '.version' "$MANIFEST") || fail "manifest: missing .version"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] \
  || fail "manifest: version '$version' is not semver (e.g. 0.5.3)"
tag="v$version"

[[ "$(jq '.files | length' "$MANIFEST")" -eq 2 ]] \
  || fail "manifest: .files must contain exactly 2 entries (setup + portable)"

while IFS=$'\t' read -r name sha; do
  [[ "$name" =~ ^[A-Za-z0-9._-]+\.(exe|zip)$ ]] || fail "manifest: bad file name '$name'"
  [[ "$name" == *"$version"* ]]            || fail "manifest: '$name' does not contain version $version"
  [[ "$sha" =~ ^[0-9a-f]{64}$ ]]           || fail "manifest: bad sha256 for '$name' (lowercase hex, 64 chars)"
done < <(jq -r '.files[] | [.name, .sha256] | @tsv' "$MANIFEST")

[[ "$(jq '[.files[].name | select(endswith("-setup.exe"))]    | length' "$MANIFEST")" -eq 1 ]] \
  || fail "manifest: need exactly one *-setup.exe"
# The portable build may be a bare exe or a zip (exe + the DLLs it loads from its own folder).
[[ "$(jq '[.files[].name | select(endswith("-portable.exe") or endswith("-portable.zip"))] | length' "$MANIFEST")" -eq 1 ]] \
  || fail "manifest: need exactly one *-portable.exe or *-portable.zip"
[[ "$(jq '[.files[].name] | unique | length' "$MANIFEST")" -eq 2 ]] \
  || fail "manifest: duplicate file names"

# ---- 2. The tag must not exist yet (each merge = a NEW version) ------------
if gh api "repos/$REPO/git/ref/tags/$tag" >/dev/null 2>&1; then
  fail "Tag $tag already exists. Bump the version in $MANIFEST."
fi

# ---- 3. Find exactly one draft release for this tag ------------------------
ids=$(gh api "repos/$REPO/releases" --paginate \
        --jq ".[] | select(.draft == true and .tag_name == \"$tag\") | .id")
[[ -n "$ids" ]] || fail "No DRAFT release found for $tag. Create it first (see README)."
[[ "$(wc -l <<<"$ids")" -eq 1 ]] || fail "More than one draft release for $tag. Delete the extras."
release_id="$ids"

# ---- 4. Draft assets must be exactly the manifest files (+ optional SHA256SUMS)
expected=$(jq -r '.files[].name' "$MANIFEST" | sort)
actual=$(gh api "repos/$REPO/releases/$release_id" \
           --jq '.assets[].name | select(. != "SHA256SUMS")' | sort)
[[ "$expected" == "$actual" ]] || {
  echo "Expected assets:"; echo "$expected"
  echo "Draft assets:";    echo "$actual"
  fail "Draft release assets do not match the manifest"
}

# ---- 5. Download each asset and compare SHA-256 ----------------------------
mkdir -p "$OUT_DIR"
while IFS=$'\t' read -r name sha; do
  asset_id=$(gh api "repos/$REPO/releases/$release_id" \
               --jq ".assets[] | select(.name == \"$name\") | .id")
  gh api -H "Accept: application/octet-stream" \
    "repos/$REPO/releases/assets/$asset_id" > "$OUT_DIR/$name"
  got=$(sha256sum "$OUT_DIR/$name" | cut -d' ' -f1)
  if [[ "$got" != "$sha" ]]; then
    fail "SHA-256 mismatch for $name (manifest: $sha, draft asset: $got)"
  fi
  echo "OK  $name  $got"
done < <(jq -r '.files[] | [.name, .sha256] | @tsv' "$MANIFEST")

echo "All checks passed for $tag (draft release id $release_id)."

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  {
    echo "version=$version"
    echo "tag=$tag"
    echo "release_id=$release_id"
  } >> "$GITHUB_OUTPUT"
fi
