---
name: blackbox-tests
description: Create or extend deterministic black-box tests for a program's public interface, with inputs and explicit expected outcomes together in each case. Use for CLI, HTTP, or other caller-visible behavior, including observable side effects.
---

# Black-box tests

Write each case so someone who uses the program, but hasn't read its source, can tell what action they took, what they expected, and why a difference matters.

## Rules that travel across projects

1. Find the public entry point and the nearest existing test. Exercise the real implementation through that entry point. Keep existing runners, helpers, naming, and invocation conventions when they already express the strategy; don't introduce a parallel suite or migrate unrelated cases.
2. Give the case a stable ID and a name that states the behavior. Put the initial conditions, input, and literal expected result together. Derive the expectation from the promised behavior, not by recording whatever the implementation currently returns. Use a file fixture only when inline data would obscure the case (e.g. binary input).
3. Assert what the caller can observe. If the promise is a file change, inspect the resulting file; if rejection promises no change, check that it stayed unchanged. Don't substitute a success message or an internal mock-call count for the actual outcome.
4. Use a fresh workspace, test credentials, and controlled external dependencies. A loopback service can stand in for a remote provider; the client, request construction, and response handling under test stay real. Make unstable inputs deterministic where possible. If a value must vary, assert the property the interface promises, not a weaker substring of the entire result.
5. Run the focused case and then the relevant suite. A failure should identify the case, input, expected result, and actual difference. Don't update expectations to silence a discrepancy; establish whether the contract changed first.

## Mock infrastructure and external components

Implement every mock that stands in for infrastructure or an external component the program talks to **in Ruby, using only the standard library shipped with the project's supported Ruby versions**. This applies regardless of the program's language and requires no package installation. For example, mock an HTTP provider with Ruby's `socket` library and a `TCPServer` bound to `127.0.0.1` on an OS-assigned port. Point the real client at it; let the fixture check the request and return the scenario's response. The runner and the program under test need not be Ruby.

If a mock genuinely requires another language, a non-standard library, an external service or emulator, or a package installation, **stop and ask the user before proceeding**. Explain what Ruby's standard library cannot cover, propose the smallest exception, and name anything that would need installing. Wait for explicit approval before implementing the exception or installing anything. An existing project dependency or non-Ruby mock is not implicit approval to use it for the requested case; leave unrelated fixtures alone.

## Choose assertions at the public boundary

**CLI:** Build or resolve the real executable once. Pass arguments as arguments. Check exit status and compare stdout and stderr separately, byte for byte, including silence, whitespace, and final newlines. Keep bytes in files, not shell variables. For interactive behavior, drive the terminal when a pipe wouldn't exercise the same interface.

**HTTP:** Send the actual request to a local instance of the service. Put method, path, request body, expected status, relevant headers, and expected body in the same case. For example: after creating item `a`, `GET /items/a` returns `200`, media type `application/json`, and the object `{"id":"a"}`. Compare parsed JSON when formatting and key order aren't part of the promise; compare raw bytes when serialization itself is the behavior. Use the project's HTTP test client; a CLI wrapper isn't required.

**Other interfaces:** Apply the same case shape at the supported boundary: for a public library, call its exported API and compare the returned value or documented error. Don't invent another interface just to fit a runner.

## Starting a CLI suite

For a new shell-driven suite, copy [assets/run.sh](assets/run.sh) to `tests/run.sh` and add numbered POSIX `sh` files such as `tests/001-input.sh`. Set the runner's `APP` to the freshly built executable's absolute path using the project's normal build, or pass `APP` explicitly. Run `sh tests/run.sh` for all files or `sh tests/run.sh tests/001-input.sh` for one. The copied runner has no dependency on this skill.

```sh
expect_process 'T1.1: missing input names the file on stderr' 1 \
    "$APP" show missing.txt <<'STDOUT' 3<<'STDERR'
STDOUT
error: missing.txt not found
STDERR
```

The first heredoc is expected stdout; fd 3 is expected stderr. An empty block means zero bytes. For binary data or an expectation without a final newline, redirect from an exact fixture instead. The program itself reads `/dev/null` unless the case sets `CASE_STDIN` to an input file. Commands run in `TEST_PROJECT` with a disposable home and a small environment. To supply an additional setting, invoke `env NAME=value "$APP" ...` as the command. Cases in one numbered file may share a deliberate sequence of actions; files must pass independently and in the full run.
