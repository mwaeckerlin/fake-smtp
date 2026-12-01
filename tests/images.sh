#!/usr/bin/env bash
# The image that the image contract checks. It is built from the project under
# the tag of this checkout (tests/stack.sh), the same tag that the end-to-end
# stack runs, so no other checkout can replace it between its build and its
# check. A run holds the lock of the end-to-end stack of this checkout from the
# build to the removal of the image, so it excludes an end-to-end run of the
# checkout and the other way round.
#
# Usage: tests/images.sh run <contract>   builds the image, runs
#            tests/<contract>.sh with its tag, removes it, and exits with the
#            status of the contract; a failed build or removal fails too
#        tests/images.sh tag              prints the tag of the image
set -euo pipefail

cd "$(dirname "$0")/.."
source tests/stack.sh

case "${1:-}" in
    run)
        contract="${2:?usage: tests/images.sh run <contract>}"
        stack_use fake-smtp-e2e
        status=0
        docker compose -f tests/docker-compose.yml build --quiet fake-smtp > /dev/null || status=$?
        if [[ ${status} -eq 0 ]]; then
            bash "${IMAGES_CONTRACT_DIR:-tests}/${contract}.sh" "${E2E_IMAGE}" || status=$?
        fi
        if ! stack_images_down; then
            echo "FAIL  the test images of this checkout could not be removed" >&2
            if [[ ${status} -eq 0 ]]; then
                status=1
            fi
        fi
        exit "${status}"
        ;;
    tag)
        echo "${E2E_IMAGE}"
        ;;
    *)
        echo "usage: tests/images.sh run <contract> | tag" >&2
        exit 2
        ;;
esac
