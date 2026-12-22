#!/usr/bin/env bash
# Points Formula/cryptosis.rb at the latest cryptosis release, once that release
# checks out: immutable, checksums.txt signed by cryptosis's release workflow for
# that tag, and the source archive matching its line in checksums.txt.
#
# Run from the tap root. Needs curl, jq, cosign, shasum and perl. GH_TOKEN, if
# set, authenticates the GitHub API call. Changes nothing but the formula. When
# $GITHUB_OUTPUT is set, writes bump=true|false and, on a bump, tag and version.
set -euo pipefail

REPO="turiya-fps/cryptosis"
FORMULA="Formula/cryptosis.rb"
TAG_RE='^v[0-9]+\.[0-9]+\.[0-9]+$'
tmp="" # global: the EXIT trap runs after main returns

main() {
	local release tag immutable current version
	need curl
	need jq
	need cosign
	need shasum
	need perl

	release="$(latest_release)"
	tag="$(jq -r .tag_name <<<"$release")"
	immutable="$(jq -r .immutable <<<"$release")"
	[[ "$tag" =~ $TAG_RE ]] || die "latest release tag is not vX.Y.Z: $tag"

	current="$(formula_tag)"
	if [[ "$current" == "$tag" ]]; then
		say "Formula already at $tag"
		output bump false
		return
	fi
	# Which release is "latest" can be changed by hand; never move the formula back.
	newer "${tag#v}" "${current#v}" || die "latest release $tag is older than the formula's $current"
	[[ "$immutable" == true ]] || die "release $tag is not immutable"

	version="${tag#v}"
	local archive="cryptosis-$version.tar.gz"
	local base="https://github.com/$REPO/releases/download/$tag"
	tmp="$(mktemp -d)"
	trap 'rm -rf "$tmp"' EXIT

	say "Verifying cryptosis $tag"
	fetch "$base/checksums.txt" "$tmp/checksums.txt"
	fetch "$base/checksums.txt.sigstore.json" "$tmp/checksums.txt.sigstore.json"
	cosign verify-blob \
		--bundle "$tmp/checksums.txt.sigstore.json" \
		--certificate-identity "https://github.com/$REPO/.github/workflows/release.yml@refs/tags/$tag" \
		--certificate-oidc-issuer https://token.actions.githubusercontent.com \
		"$tmp/checksums.txt" || die "cosign signature verification failed for checksums.txt"

	local sha actual
	sha="$(awk -v f="$archive" '$2 == f { print $1 }' "$tmp/checksums.txt")"
	[[ "$sha" =~ ^[0-9a-f]{64}$ ]] || die "$archive is not listed in checksums.txt"
	fetch "$base/$archive" "$tmp/$archive"
	actual="$(shasum -a 256 "$tmp/$archive" | awk '{ print $1 }')"
	[[ "$actual" == "$sha" ]] || die "checksum mismatch for $archive"

	# tag and sha are validated above, so they are safe inside the perl program.
	perl -pi -e "s|^  url \".*\"\$|  url \"$base/$archive\"|; s|^  sha256 \".*\"\$|  sha256 \"$sha\"|" "$FORMULA"
	[[ "$(formula_tag)" == "$tag" ]] || die "formula url was not updated"
	grep -qx "  sha256 \"$sha\"" "$FORMULA" || die "formula sha256 was not updated"

	say "Formula: $current -> $tag (sha256 $sha)"
	output bump true
	output tag "$tag"
	output version "$version"
}

say() { printf '%s\n' "$*" >&2; }
die() {
	say "bump.sh: $*"
	exit 1
}
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is required"; }
output() { [[ -z "${GITHUB_OUTPUT:-}" ]] || printf '%s=%s\n' "$1" "$2" >>"$GITHUB_OUTPUT"; }

fetch() { curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$2" "$1" || die "download failed: $1"; }

latest_release() {
	local auth=()
	[[ -z "${GH_TOKEN:-}" ]] || auth=(-H "Authorization: Bearer $GH_TOKEN")
	curl --proto '=https' --tlsv1.2 -fsSL --retry 3 "${auth[@]}" \
		-H "Accept: application/vnd.github+json" \
		"https://api.github.com/repos/$REPO/releases/latest" || die "could not read the latest release"
}

# The release tag the formula's url points at; exactly one url line must match.
formula_tag() {
	local tags
	tags="$(sed -n "s|^  url \"https://github.com/$REPO/releases/download/\([^/]*\)/cryptosis-[^/]*\.tar\.gz\"\$|\1|p" "$FORMULA")"
	[[ "$tags" =~ $TAG_RE ]] || die "can't read the release tag from $FORMULA's url"
	echo "$tags"
}

# newer A B: true if version A (X.Y.Z) is greater than B.
newer() {
	local -a a b
	local i
	IFS=. read -ra a <<<"$1"
	IFS=. read -ra b <<<"$2"
	for i in 0 1 2; do
		((a[i] > b[i])) && return 0
		((a[i] < b[i])) && return 1
	done
	return 1
}

main "$@"
