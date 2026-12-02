# Tests

Register of all tests, sorted by the [FEATURES.md](FEATURES.md) number each test covers. `npm test` runs everything; the guard `tests/docs-contract.sh` fails when a feature has no test entry here or a test carries a skip marker.

## E2E (`tests/e2e/test_smtp.py` in `tests/docker-compose.yml`)

- **F1** smtplib_mail_accepted_and_stored — Python's `smtplib` sends a mail and it is accepted.
- **F2** stored_mail_has_headers_and_body, file_name_has_timestamp_from_and_to — the file carries headers and body and its name the time, sender and recipient.
- **F2** dot_stuffing_removed — `..` and `..hidden` arrive as `.` and `.hidden`.
- **F2** unstored_mail_answers_451 — on a read-only mail directory the end of `DATA` answers `451`, never `250`.
- **F3** greeting_220, commands_answer_250_and_354, quit_answers_221, unknown_command_500 — the answers of the dialogue.
- **F3** smtplib_mail_accepted_and_stored — `smtplib` sends its commands in lower case (regression: `ehlo` answered 500 and no Python client could send).
- **F4** traffic_logged — `/mails/log` holds the commands and the answers.
- **F4** log_lines_not_mixed — the lines of two parallel connections stay separate lines.
- **F5** address_cannot_leave_the_mail_directory — `MAIL FROM:<../../../tmp/escape>` is stored inside `/mails` (regression: the address was taken into the path as it was).
- **F6** parallel_clients_served — two clients send while a third holds an idle connection (regression: the server served one connection at a time).

## Compose contract

- **F9** `tests/compose-contract.sh` › docker-compose_ports_bind_address, readme_example_ports_bind_address, selftest_fixed_address_detected — every port published in `docker-compose.yml` and in the YAML examples of the README starts with `${BIND_ADDRESS:+${BIND_ADDRESS:-}:}`, and an entry without it or with a fixed default address is detected.
- **F9** `tests/compose-contract.sh` › docker-compose_rendered_every_address, docker-compose_renders_without_warning, docker-compose_rendered_bind_address — `docker compose config` renders without a warning, and it renders every port of `docker-compose.yml` without a host address when `BIND_ADDRESS` is unset or empty, which Docker publishes on every IPv4 and IPv6 address, and with exactly the address that `BIND_ADDRESS` names when it is set.

## Image contract

- **F7** `tests/image-contract.sh` › no sh, no bash, no busybox, no perl — the image is headless.

## Workflow contract

- **F8** `tests/pipeline-contract.sh` › test_reads_built_image — no npm script named `test` or `test:*`, no pre or post script and no script they call with `npm run` builds an image, so the test step of the pipeline tests the image of its build step (regression: `npm run build` inside `test:image` built the image a second time and resolved its parent images again).
- **F8** `tests/workflow-contract.sh` of `mwaeckerlin/scratch` — the reusable workflow selects exactly the images a repository publishes; this repository calls it from `.github/workflows/docker.yml`.

## Runner contracts

These contracts check the test tools with synthetic Docker results; they do not replace the real image and E2E checks. Run them with `npm run test:ownership`.

- `tests/stack-ownership.sh` checks the actual runner and cleanup helpers with a fake Docker command. Failed container, volume or network listings, foreign owners, missing owner labels and mixed ownership leave the stack untouched. The volume/network cases include stacks with no containers and a successful cleanup control for owned resources. A held lock prevents a second invocation from changing the stack.
- `tests/stack-ownership.sh` checks that failed initial cleanup stops startup, successful cleanup preserves a successful result, failed final cleanup makes a successful run fail, and an existing failure keeps its exit status. Image lookup failure is distinct from a successful empty listing; cleanup removes only the test image tags it owns.
- `tests/images.sh` builds private test tags derived from the checkout path, passes those tags to the image contract, and removes them after success or failure. The ownership suite checks the exact image arguments, failed lookup/removal, contract exit status and the lock held through the operation.
- The ownership contract checks that the Python SMTP client image ends with an unprivileged user. The real E2E suite retains its writable and read-only mail-volume cases.
- **F7** `tests/stack-ownership.sh` exercises Docker statuses `127`, `126`, `125` and `0` through the interpreter probes of `tests/image-contract.sh`. Only `127` proves absence; a runnable program or a failed probe fails the headless check.

- `tests/stack-ownership.sh`: `run_stops_before_any_test_when_the_stack_up_fails` and `run_stops_before_any_test_when_the_stack_build_fails` check the actual runner with failed server startup or client compilation. It runs no subsequent test and cleans up its owned stack.

Run the full regression with `npm test`; individual groups have their own package.json scripts.
