# Features

Feature numbers remain stable. [TESTS.md](TESTS.md) maps them to tests; `tests/docs-contract.sh` checks that every feature has a test entry.

- **F1 — Accepts every mail.** Every `MAIL FROM` and `RCPT TO` is accepted on port 25, without authentication and without TLS, so an application under test can send to any address.
- **F2 — Captured message files.** Headers and body are appended to `/mails/<YYYYmmddHHMMSS>-<from>-<to>.txt`, using LF line endings and removing SMTP dot stuffing. The timestamp has second resolution; messages with the same resulting name share one file. A write failure receives `451`; a successful write receives `250`.
- **F3 — Plain SMTP dialogue.** `EHLO`, `HELO`, `MAIL FROM`, `RCPT TO` answer `250 OK`, `DATA` answers `354`, `QUIT` answers `221`; any other command answers `500 ERROR, unknown command: <line>`. Commands are recognised in upper and lower case, as SMTP requires, so clients that send `ehlo` work.
- **F4 — Traffic log.** Every command and answer is written with a timestamp to `/mails/log` and to the container log.
- **F5 — Files stay in /mails.** A `/` or a control character in an address becomes `_` in the file name, so no address can place a file outside `/mails`.
- **F6 — Several clients at once.** Every connection is served on its own, so a client that waits does not block the others.
- **F7 — Headless.** The image contains one static program: no shell, no netcat, no busybox; it runs as the unprivileged user.
- **F8 — Published for amd64 and arm64.** Every push builds the image natively for both architectures and publishes it under one tag on Docker Hub, with the reusable workflow of `mwaeckerlin/scratch`.
- **F9 — Published address chosen by the operator.** The compose file of this repository and the example of the README publish the SMTP port on every address of the host, IPv4 and IPv6, as long as `BIND_ADDRESS` is unset or empty, so an installation that never set it stays reachable as before. `BIND_ADDRESS` limits the port to that one address: `127.0.0.1` for the local machine alone, an IPv6 address in brackets such as `[::1]`; `0.0.0.0` publishes on every IPv4 address and on no IPv6 address. `FAKE_SMTP_PORT` stays the port number on the host.
