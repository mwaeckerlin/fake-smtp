#!/usr/bin/env bash
# E2E tests for mwaeckerlin/fake-smtp: start the server, run the Python client
# in the same network, clean up. The stack belongs to the checkout (tests/stack.sh).
# Usage: bash tests/run-e2e.sh
set -uo pipefail

cd "$(dirname "$0")/.."
source tests/stack.sh
stack_use fake-smtp-e2e
COMPOSE=(docker compose -f tests/docker-compose.yml --profile tester)

stack_down || exit 1
# the stack is removed at the end, also when the run failed; a removal that
# fails fails a successful run
trap stack_exit EXIT
if ! UP=$(docker compose -f tests/docker-compose.yml up -d --build fake-smtp 2>&1); then
    echo "${UP}"
    echo "FAIL: the server does not build or start, no test runs"
    exit 1
fi
if ! "${COMPOSE[@]}" build --quiet tester; then
    echo "FAIL: the test client does not build, no test runs"
    exit 1
fi
EXIT=0
"${COMPOSE[@]}" run --rm tester || EXIT=$?
if [[ ${EXIT} -ne 0 ]]; then
    echo "==> fake-smtp log:"
    "${COMPOSE[@]}" logs fake-smtp 2>&1
fi
exit ${EXIT}
