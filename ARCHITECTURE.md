# mwaeckerlin/fake-smtp architecture

| Entry | Value |
| --- | --- |
| Subject | Image `mwaeckerlin/fake-smtp` and its build |
| Reader | Administrator, developer |
| Basis | Source, [FEATURES.md](FEATURES.md) and [TESTS.md](TESTS.md) of this repository |
| Date | 2026-10-30 |

## 1. Introduction and Goals

The image is an SMTP server for tests. It accepts messages, stores their headers and body in files, and performs no onward delivery.

### 1.1 Requirements overview

The server accepts every sender and recipient on port 25 (F1), writes message files in `/mails` (F2), supports the SMTP commands used by clients (F3), logs traffic (F4), sanitises addresses used in file names (F5) and serves concurrent clients (F6). The image is [headless](#headless) (F7), published for amd64 and arm64 (F8), and publishes its port on every host address unless `BIND_ADDRESS` selects one (F9).

### 1.2 Quality goals

| Priority | Goal | Meaning here |
| --- | --- | --- |
| 1 | Inspectable record | Stored headers and body retain the message's lines with LF endings and SMTP dot stuffing removed |
| 2 | Safety | No mail leaves the container, no file leaves `/mails` |
| 3 | Small surface | One static program in the image |

### 1.3 Stakeholders

| Role | Expectation |
| --- | --- |
| Test author | Points the application under test at `fake-smtp:25` and reads the files |
| Application under test | Sends mail over plain SMTP |
| Developer | Changes the image and runs `npm test` |

## 2. Architecture Constraints

The constraints come from the image family.

### 2.1 Technical constraints

The delivered image starts from the [runtime base](#runtime-base) and has no shell, so the server is the static program `fake-smtp`, compiled from `fake-smtp.cpp` with the `g++` of the [package distribution](#package-distribution) in a [build stage](#build-stage). It speaks SMTP without `AUTH`, `STARTTLS` and extensions.

### 2.2 Organisational constraints

The rules of the image family apply to every image of this repository: `master` is the only branch, a version number is never written into a Dockerfile, a setting of the operator is an environment variable with a default, and every image is built and published by the reusable workflow `docker-image.yml` of `mwaeckerlin/scratch`.

## 3. Context and Scope

The image is one container in the stack of the application under test.

### 3.1 Business context

![Business context](architecture-context.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml architecture-context
left to right direction
actor "Test author" as author
package "mwaeckerlin" {
  component "mwaeckerlin/fake-smtp" as smtp
  database "volume /mails" as mails
}
package "Stack under test" {
  node "Application under test" as app
}
package "Container registry" {
  artifact "[[#container-registry mwaeckerlin/fake-smtp]]" as image
}
app --> smtp : SMTP, port 25
smtp --> mails : message files, log
author --> mails : reads the files
image --> smtp : docker pull
@enduml
```

</details>

### 3.2 Technical context

| Interface | Protocol or form | Direction | Features |
| --- | --- | --- | --- |
| Port 25 | SMTP without authentication and TLS | in | F1, F3, F6 |
| Volume `/mails` | `<YYYYmmddHHMMSS>-<from>-<to>.txt` and `log` | out | F2, F4, F5 |
| Standard error | traffic log | out | F4 |
| Host port | `FAKE_SMTP_PORT` on `BIND_ADDRESS` | in | F9 |

## 4. Solution Strategy

- One child process per connection keeps an idle client from blocking other clients.
- The file name is built from the time and the addresses, with `/` and control characters replaced by `_`.
- Files are opened in append mode. Messages whose timestamp and sanitised addresses produce the same name share a file.
- A mail that cannot be written answers `451`, so the client sees the failure.

## 5. Building Block View

The building blocks are the stage of the Dockerfile and what it leaves in the delivered image.

### 5.1 Whitebox of the image

![Building blocks](architecture-building-blocks.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml architecture-building-blocks
package "mwaeckerlin" {
  package "Build stage" {
    component "g++ fake-smtp.cpp" as build
  }
  package "Delivered image" {
    component "/usr/bin/fake-smtp" as server
    database "/mails" as mails
  }
}
build --> server
server --> mails : mail files, log
@enduml
```

</details>

| Block | Responsibility | Source |
| --- | --- | --- |
| `fake-smtp` | Speaks SMTP, writes every mail and the traffic log | `fake-smtp.cpp` |

## 6. Runtime View

The run below is the one the e2e tests walk.

### 6.1 Mail

1. A client connects to port 25 and gets `220`.
2. `EHLO`, `MAIL FROM` and `RCPT TO` answer `250 OK`, `DATA` answers `354`.
3. The lines up to the single dot are appended to the timestamp-and-address file in `/mails`, with dot stuffing removed and LF line endings. The end receives `250 OK`, or `451` on a write failure.
4. `QUIT` answers `221` and closes the connection.

## 7. Deployment View

The image is built and published by the workflow of the family and runs as one container.

### 7.1 Build and publication

A push to `master`, a manual start and the hourly check start `.github/workflows/docker.yml`, which calls the reusable workflow `docker-image.yml` of `mwaeckerlin/scratch`. The workflow builds every image of the compose file on one runner of the [source hosting and CI](#source-hosting) per architecture, amd64 and arm64, runs `npm test` there, pushes the tested image under an architecture tag to the [container registry](#container-registry) and then joins the architectures under the tags `latest`, `YYYYMMDD`, `<version>` and `<version>-YYYYMMDD`, the version read from `package.json`. The hourly check builds only when a parent image or a download changed, or when the published image is a week old.

Architecture tags include the GitHub run ID: `latest-run<run-id>-amd64` and `latest-run<run-id>-arm64`. Other image variants use the same pattern. These staging tags remain in the registry after publication; the published runtime tags keep their existing names.

![Build and publication](architecture-deployment.svg)

<details>
<summary>PlantUML source</summary>

```plantuml
@startuml architecture-deployment
left to right direction
package "mwaeckerlin" {
  artifact "Dockerfile\ndocker-compose.yml" as src
  component "docker-image.yml\nof mwaeckerlin/scratch" as wf
}
package "Source hosting and CI" {
  node "[[#source-hosting runner amd64]]" as amd64
  node "[[#source-hosting runner arm64]]" as arm64
}
package "Container registry" {
  artifact "[[#container-registry mwaeckerlin/fake-smtp]]\nlatest, <version>, YYYYMMDD" as img
}
src --> wf : push to master,\nhourly check
wf --> amd64 : build, npm test
amd64 --> img : latest-run<run-id>-amd64
wf --> arm64 : build, npm test
arm64 --> img : latest-run<run-id>-arm64
@enduml
```

</details>

### 7.2 Operation

| Element | Value |
| --- | --- |
| Port | 25 in the container, published on port `FAKE_SMTP_PORT`, default 2525, of every address of the host, or of `BIND_ADDRESS` where it names one |
| Volume | `/mails` |
| User | `somebody` of the [runtime base](#runtime-base) |
| Network | the network of the application under test |
| Secret | none |

## 8. Cross-cutting Concepts

The concepts below apply to every building block.

### 8.1 Security

An address cannot leave `/mails` (F5). The server delivers nothing, so it can be pointed at by any application without sending real mail.

### 8.2 Tests

`npm test` runs the docs contract, the compose contract, the image contract and the e2e suite: a client image built from `tests/e2e/Dockerfile` speaks SMTP with `smtplib` and raw sockets and reads the files from the shared volume. [TESTS.md](TESTS.md) lists every test with its feature.

## 9. Architecture Decisions

The decisions below shape the program.

### 9.1 Compiled server

The former shell script with netcat needed a shell and served one connection at a time; the compiled server needs neither and serves every connection on its own.

## 10. Quality Requirements

The scenarios below are measured by the tests named.

### 10.1 Quality scenarios

| Scenario | Expected result | Test |
| --- | --- | --- |
| `MAIL FROM:<../../../tmp/escape>` | the file lies in `/mails` | `test_smtp.py` › address_cannot_leave_the_mail_directory |
| A read-only `/mails` | `451` | `test_smtp.py` › unstored_mail_answers_451 |
| A client holds an idle connection | two other clients are served | `test_smtp.py` › parallel_clients_served |

## 11. Risks and Technical Debt

The items below are open in [TODO.md](TODO.md).

### 11.1 Former shell server

`smtp-fake-server.sh`, the server that `fake-smtp.cpp` replaced, is still in the repository and is called by nothing.

## 12. Glossary

The terms of this document and the providers of its external dependencies.

### 12.1 Terms

| Term | Meaning |
| --- | --- |
| <a id="headless"></a>Headless | The delivered image carries no shell, no interpreter and no package manager, only the program it runs and its libraries |
| <a id="build-stage"></a>Build stage | A `FROM` stage of the Dockerfile that compiles or collects files and is not part of the delivered image |
| <a id="runtime-base"></a>Runtime base | `mwaeckerlin/scratch`, the empty image with the users of the family that every delivered image of the family starts from |

### 12.2 Logical designations

The external dependencies stand under their function in this document; the table names who provides them.

| Logical designation | Description | Company in the UK | Company in Switzerland |
| --- | --- | --- | --- |
| <a id="source-hosting"></a>Source hosting and CI | Holds the git repository and runs the workflow on its runners for amd64 and arm64 | GitHub, Inc. | GitHub, Inc. |
| <a id="container-registry"></a>Container registry | Serves the published images and the parent images a build pulls | Docker, Inc. | Docker, Inc. |
| <a id="package-distribution"></a>Package distribution | Delivers the packages that `$PKG_INSTALL` installs in the build stages on `mwaeckerlin/very-base` | Alpine Linux project, no company | Alpine Linux project, no company |
