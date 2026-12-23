# How we would like patches made

## Size and scope

- Fix the root cause for every public method that reaches it, not only the call
  in the report. Don't refactor or reformat anything else.
- Prefer a change that can go in a patch release. If the fix has to change a
  returned value that callers may rely on, or raise where a value was returned,
  say so in the report.
- Don't add dependencies.

## Code style

- Follow the surrounding code. Comment only what isn't obvious, and explain why
  rather than what.
- The gemspec allows Ruby 2.2 and CI runs 2.3 and later, JRuby and TruffleRuby.
  Avoid syntax and methods that older Rubies lack, or guard them.
- The specs load each IDNA backend again after removing `Addressable::IDNA`, so
  anything a backend needs has to be defined in that backend's file.
- Regular expressions have to match in linear time without relying on the
  memoization in newer versions of MRI, wherever that's practical.

## Tests

- Add specs to the nearest existing file in `spec/addressable/`, covering every
  changed line and branch.
- Include adversarial specs that simulate the exploit: malformed input, unusual
  encodings, and input built to be slow.
- Where it makes sense, add a property-based spec for the invariant that was
  broken, such as "normalizing twice gives the same URI". Generate the input
  with plain Ruby and a fixed seed.
- Specs have to run quickly and never be flaky, including the ones that check
  timing. A timing spec should use small inputs and leave a wide margin between
  the fixed and the vulnerable behaviour, so that it passes on a slow or busy
  machine.
- The specs have to pass with native IDNA and with `IDNA_MODE=pure`. A warning
  from `lib/` or `spec/` fails the run.
- Don't edit `spec/fixtures/uritemplate-test/`. It's a copy of another project.

## Changelog

Add an entry to `CHANGELOG.md` under the unreleased version, adding that version
if there isn't one, in the format described in `AGENTS.md`. It should say what
risk is being fixed and leave a placeholder for the advisory's link.

## Branch and commit

- Work against `main`.
- Write a short subject line in the imperative, such as "Reject a colon in a
  host outside an IP literal". Describe the change in behaviour, not how to
  exploit the old one.
