# fake-smtp

**Capture application email during development and CI.**

`fake-smtp` accepts SMTP messages, writes them to plain-text files and records the SMTP conversation. Messages remain in the test environment, where developers can inspect recipients, headers and body without a real mail server or external delivery.

## Usage

- Check that an application sends a message to the expected recipient.
- Inspect the complete message, including headers and body.
- Exercise SMTP integrations, including [mailservice](https://github.com/mwaeckerlin/mailservice), through actual SMTP connections.

### Quick start

```bash
npm start
```

Run `npm run start:daemon` for a background service. Send a test message to the default host port:

```bash
swaks --to test@example.com --from sender@example.com --server localhost --port 2525
```

As an alternative, send the SMTP conversation with netcat:

```bash
{ echo -e "EHLO test\r\nMAIL FROM:<a@b.com>\r\nRCPT TO:<x@y.com>\r\nDATA\r\nSubject: hi\r\n\r\nBody\r\n.\r\nQUIT\r\n"; sleep 1; } | nc localhost 2525
```

### Behaviour

- Listens on port **25** inside the container (mapped to `FAKE_SMTP_PORT`, default **2525**, on every address of the host unless `BIND_ADDRESS` names one)
- Accepts every `MAIL FROM` / `RCPT TO` without authentication or TLS
- On `DATA`, writes the complete message to `/mails/<timestamp>-<from>-<to>.txt`; `/` and control characters in addresses become `_`, keeping the file in `/mails`; removes the leading dot from a dot-stuffed line
- Answers `451` when the message cannot be written, for example on a read-only volume; a successful write receives `250`
- Logs every SMTP command and response to `/mails/log` and stderr
- Supports: `EHLO`, `HELO`, `MAIL FROM`, `RCPT TO`, `DATA`, `QUIT`, in upper or lower case
- Serves several clients at the same time
- Does **not** support: `AUTH`, `STARTTLS`, extensions
- The image contains one static program, runs as an unprivileged user and is published for `linux/amd64` and `linux/arm64`; it contains no shell

File names use second-resolution timestamps and the envelope addresses. Messages with the same resulting file name are appended to the same file, so repeated sends within one second can share a file. Stored lines use LF line endings.

### Received messages

Read captured messages through the named volume from a separate container. Follow the service logs with:

```bash
docker compose logs -f fake-smtp
```

List and read files in the volume with:

```bash
docker run --rm --user somebody -v fake-smtp_mails:/mails:ro mwaeckerlin/very-base ls /mails/
docker run --rm --user somebody -v fake-smtp_mails:/mails:ro mwaeckerlin/very-base cat '/mails/<filename>'
```

The volume name is `<project>_mails`, where `<project>` is the name of the compose project.

## Administration

### Configuration

| Variable | Default | Description |
|---|---|---|
| `FAKE_SMTP_PORT` | `2525` | Host port mapped to container port 25 |
| `BIND_ADDRESS` | unset | Address of the host the port is published on; unset or empty publishes it on every address, IPv4 and IPv6, `127.0.0.1` on the local machine alone, an IPv6 address stands in brackets such as `[::1]`, and `0.0.0.0` publishes on every IPv4 address and on no IPv6 address |

### Compose integration

Point any service that sends mail to `fake-smtp:25`:

```yaml
services:
  fake-smtp:
    image: mwaeckerlin/fake-smtp
    ports:
      - "${BIND_ADDRESS:+${BIND_ADDRESS:-}:}${FAKE_SMTP_PORT:-2525}:25"
    volumes:
      - mails:/mails

  myapp:
    image: myapp
    environment:
      SMTP_HOST: fake-smtp
      SMTP_PORT: 25

volumes:
  mails:
```

## Development

### Mailservice tests

Replace the outbound relay with `fake-smtp` to capture mails sent by postfix/mailforward without a real internet connection:

```yaml
services:
  smtp-relay:
    image: mwaeckerlin/fake-smtp
    volumes:
      - mails:/mails
    networks:
      - relay-net

volumes:
  mails:

networks:
  relay-net:
```

Then in your test:

1. Trigger the application action that sends an email.
2. Wait for the message file to appear in `/mails/`.
3. Check the recipient in the filename, the headers and the body.

### Tests

```bash
npm test
```

`npm test` builds its own private test images. `npm run build` separately builds the product image.

`npm test` checks the feature register ([FEATURES.md](FEATURES.md), [TESTS.md](TESTS.md)), that no npm script of the tests builds an image, that every published port lies on every address of the host unless `BIND_ADDRESS` names one, the headless image contract, and runs an SMTP client with Python's `smtplib` and raw sockets against the server (`tests/e2e/`). The image is built and published by the reusable workflow of [mwaeckerlin/scratch](https://github.com/mwaeckerlin/scratch#publishing-on-docker-hub).

[ARCHITECTURE.md](ARCHITECTURE.md) describes the server, SMTP processing and deployment.
