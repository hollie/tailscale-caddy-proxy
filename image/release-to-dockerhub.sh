#!/usr/bin/env bash
# Build the multi-arch image and push it to Docker Hub.
#
# Usage: ./release-to-dockerhub.sh [--test] [IMAGE_TAG]
#   IMAGE_TAG  Docker Hub tag to push. Default: TAILSCALE_VERSION from the Dockerfile.
#   --test     Push only IMAGE_TAG: no :latest, no git commit, tag or push.
#
# Without --test, :latest is pushed as well and the working tree is committed,
# tagged as dockerhub-IMAGE_TAG and pushed. Normally called by ../test-and-release.sh.
set -euo pipefail
cd "$(dirname "$0")"

# docker hub username
USERNAME=hollie
# image name
IMAGE=tailscale-caddy-proxy
# platforms
PLATFORM=linux/arm64,linux/amd64,linux/arm/v7

TEST_ONLY=0
version=""
for arg in "$@"; do
  case "$arg" in
    --test) TEST_ONLY=1 ;;
    -*)     echo "Unknown option: $arg" >&2; exit 1 ;;
    *)      version="$arg" ;;
  esac
done
[ -n "$version" ] || version=$(awk -F "=" '/TAILSCALE_VERSION=/{print $NF}' Dockerfile)

if [ "$TEST_ONLY" -eq 0 ] && git rev-parse -q --verify "refs/tags/dockerhub-$version" >/dev/null; then
  echo "Git tag dockerhub-$version already exists; use a new revision (-r N)" >&2
  exit 1
fi

TAGS=(-t "$USERNAME/$IMAGE:$version")
[ "$TEST_ONLY" -eq 1 ] || TAGS+=(-t "$USERNAME/$IMAGE:latest")

echo "Building version: $version$([ "$TEST_ONLY" -eq 1 ] && echo ' (test only)')"
set -x
# multi-platform builds need a docker-container builder (the default "docker" driver can't do them)
BUILDER=multiarch
docker buildx inspect $BUILDER >/dev/null 2>&1 || docker buildx create --name $BUILDER --driver docker-container --bootstrap
docker buildx build --builder $BUILDER --platform $PLATFORM "${TAGS[@]}" --push .
set +x

if [ "$TEST_ONLY" -eq 1 ]; then
  echo "Pushed test image $USERNAME/$IMAGE:$version (latest and git untouched)"
  exit 0
fi

set -x
git add -A
git commit -m "Tailscale-Caddy-proxy version $version"
git tag -a "dockerhub-$version" -m "Tailscale-Caddy-proxy version $version"
git push
git push --tags
