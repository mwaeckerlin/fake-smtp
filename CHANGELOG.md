- 2026-12-01 **1.0.4**
    - `npm test` no longer builds the product image before its checks, which build their own private test image; the extra build resolved the parent images again and could build the whole image a second time in the pipeline

- 2026-12-01 **1.0.3**
    - Test cleanup also verifies ownership of idle volumes and networks. Resources without matching ownership are retained and make the test run fail.
    - A failed server start or test-client build stops the E2E runner before the SMTP tests and still performs checked cleanup.
    - Publication diagrams show the run-specific architecture tags and explain that these staging tags remain in the registry. Runtime tags keep their existing names.
    - Test runners use private image tags and ownership-checked stacks, preserve foreign resources and report cleanup failures. The SMTP test client runs without root.
    - Interpreter absence is accepted only on Docker exit `127`; failed probes no longer pass the headless contract.
    - The guide explains capturing and inspecting application mail, configuring the service and integrating it into tests.

- 2026-11-30 **1.0.2**
    - `BIND_ADDRESS` limits the port that the compose file of this repository and the example of the README publish to one address of the host, `127.0.0.1` for the local machine alone; without it the port stays on every address, IPv4 and IPv6, as before
    - The architecture of the image is described in `ARCHITECTURE.md`, with diagrams of its context, its building blocks and its publication

- 2026-09-26 **1.0.1**
    - The image is now headless: one small static program replaces the shell script with netcat, so the image has no shell any more and runs on the runtime base
    - Several clients are served at the same time; before, the server took one connection at a time and refused the next one while it was busy
    - Commands are recognised in lower case as well, so Python's `smtplib` and other clients that send `ehlo` can send mail
    - An address can no longer place a file outside the mail directory: a `/` in it becomes `_`
    - A line starting with a dot is stored with the dot the sender meant, as SMTP requires
    - A mail that cannot be written is answered with an error instead of `250 OK`
    - The image is published for amd64 and arm64 under one tag, built and published automatically on every change and every week

- 2026-05-23 **1.0.0**
    - Fake SMTP server for tests: accepts every mail on port 25, stores it as a file in `/mails` and logs the whole dialogue
