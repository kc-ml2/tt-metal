#!/usr/bin/env bash
set -euo pipefail

readonly DEFAULT_VERSION="26.1"
readonly VERSION="${1:-${DEFAULT_VERSION}}"
readonly IMAGE_REPOSITORY="ghcr.io/kc-ml2/ml2-tt-metal-dev"
readonly CONTAINER_ENGINE="${ML2_CONTAINER_ENGINE:-podman}"

if [[ ! "${VERSION}" =~ ^[0-9]{2}\.[0-9]+$ ]]; then
  echo "Version must use the YY.N form (for example: 26.1): ${VERSION}" >&2
  exit 2
fi

if ! command -v "${CONTAINER_ENGINE}" >/dev/null 2>&1; then
  echo "Container engine not found: ${CONTAINER_ENGINE}" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
readonly -a SOURCE_PATHS=(
  "ml2-dev-container"
  "install_dependencies.sh"
  "tt_metal/sfpi-info.sh"
  "tt_metal/sfpi-version"
)
REVISION="$(git -C "${REPO_ROOT}" rev-parse HEAD)"
IMAGE="${IMAGE_REPOSITORY}:${VERSION}"
SOURCE_DIRTY=false

if [[ -n "$(git -C "${REPO_ROOT}" status --porcelain -- "${SOURCE_PATHS[@]}")" ]]; then
  SOURCE_DIRTY=true
fi

echo "Building ${IMAGE}"
echo "tt-metal revision: ${REVISION}"
echo "tt-metal working tree dirty: ${SOURCE_DIRTY}"

"${CONTAINER_ENGINE}" build \
  --format docker \
  --layers \
  --build-arg UBUNTU_VERSION=24.04 \
  --build-arg PYTHON_VERSION=3.12 \
  --ignorefile "${SCRIPT_DIR}/ml2-tt-metal-dev.dockerignore" \
  --label "org.opencontainers.image.title=ml2-tt-metal-dev" \
  --label "org.opencontainers.image.version=${VERSION}" \
  --label "org.opencontainers.image.revision=${REVISION}" \
  --label "io.kc-ml2.source.dirty=${SOURCE_DIRTY}" \
  --label "org.opencontainers.image.description=Source-free TT-Metal development toolchain" \
  --file "${SCRIPT_DIR}/Dockerfile" \
  --tag "${IMAGE}" \
  "${REPO_ROOT}"

echo "Built ${IMAGE}"
