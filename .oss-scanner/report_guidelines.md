# How we would like reports written

## One issue per report

One root cause per report. If two issues are related, mention the other report
in each one. `SECURITY.md` explains why.

## Title

Give the class or method and the effect, without a severity. For example:
"Addressable URI#origin= takes the host from the userinfo".

## Layout

Use Markdown, with these sections in this order. The first four are the ones in
GitHub's form for reporting a vulnerability:

1. **Summary**: a short description of the problem, its impact and its severity.
2. **Details**: the cause, with the file and lines in Addressable and the commit
   they were read at, and which public methods reach it.
3. **Proof of concept**: a short script that needs only Addressable, with the
   output it gave. For a denial of service, show the time at two or more input
   sizes, using a monotonic clock.
4. **Impact**: what goes wrong, what an attacker has to control, and what an
   application has to do to be affected. Say which uses aren't affected.
5. **Affected versions**: the earliest affected release, if it can be told from
   the git tags, and whether the current `main` is affected.
6. **Affected runtimes**: the Ruby versions tested, and whether the native
   IDNA backend, the pure-Ruby one or both are affected. Only list what was
   actually run.
7. **Workarounds**: what an application can do without upgrading, if anything.
8. **References**: the RFC section the behaviour breaks, and the CWE.

Also give a CVSS 3.1 vector and say why the attack complexity is low or high.

## Style

- Be brief and plain. State facts, and say what wasn't checked.
- Put literal URIs, methods and code in backticks. Write invisible or
  non-ASCII characters as `U+XXXX` too, so they can be read.
- Put every detail in the report, and update the report rather than adding
  comments. Comments on an advisory are easy to miss.
