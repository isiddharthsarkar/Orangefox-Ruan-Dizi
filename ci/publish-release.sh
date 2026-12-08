#!/usr/bin/env bash
#
# Publish downloaded recovery artifacts as GitHub release assets.
#
# Requires an authenticated gh CLI (GH_TOKEN).
#
# Environment:
#   ARTIFACT_DIR    directory containing *.img / *.sha256   (default: artifacts)
#   RELEASE_TAG     release tag                              (required)
#   RELEASE_TITLE   release title                            (default: tag)
#   PRERELEASE      true / false                             (default: false)
#   GENERATE_NOTES  true / false                             (default: false)
#   RECREATE        true = delete and recreate the release   (default: false)
#
set -euo pipefail

ARTIFACT_DIR="${ARTIFACT_DIR:-artifacts}"
: "${RELEASE_TAG:?RELEASE_TAG is required}"
RELEASE_TITLE="${RELEASE_TITLE:-$RELEASE_TAG}"
PRERELEASE="${PRERELEASE:-false}"
GENERATE_NOTES="${GENERATE_NOTES:-false}"
RECREATE="${RECREATE:-false}"

shopt -s nullglob
files=("$ARTIFACT_DIR"/*.img "$ARTIFACT_DIR"/*.zip "$ARTIFACT_DIR"/*.sha256)
if [ ${#files[@]} -eq 0 ]; then
    echo "I: no artifacts in $ARTIFACT_DIR - nothing to publish"
    exit 0
fi

if [ "$RECREATE" = true ] && gh release view "$RELEASE_TAG" >/dev/null 2>&1; then
    echo "I: recreating release $RELEASE_TAG"
    gh release delete "$RELEASE_TAG" --yes --cleanup-tag
fi

if gh release view "$RELEASE_TAG" >/dev/null 2>&1; then
    echo "I: updating existing release $RELEASE_TAG"
    gh release edit "$RELEASE_TAG" --title "$RELEASE_TITLE" --prerelease="$PRERELEASE"
else
    echo "I: creating release $RELEASE_TAG"
    args=(--title "$RELEASE_TITLE" --prerelease="$PRERELEASE")
    if [ -n "${RELEASE_TARGET:-}" ]; then
        args+=(--target "$RELEASE_TARGET")
    fi
    if [ "$GENERATE_NOTES" = true ]; then
        args+=(--generate-notes)
    else
        args+=(--notes "Automated OrangeFox build. Recovery images and their sha256 sums are attached below.")
    fi
    gh release create "$RELEASE_TAG" "${args[@]}"
fi

echo "I: uploading ${#files[@]} asset(s) to $RELEASE_TAG"
gh release upload "$RELEASE_TAG" "${files[@]}" --clobber
