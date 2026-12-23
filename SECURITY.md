# Security Policy

## Reporting a vulnerability

Please report security issues privately through GitHub's private
vulnerability reporting:

https://github.com/sporkmonger/addressable/security/advisories/new

Don't open a public issue or pull request for a security problem.

## Security contact

The security contact is Bob Aman, bob@sporkmonger.com. Always file the report
through GitHub first, as described above. Email isn't a way to report a
vulnerability, and issues sent only by email won't be triaged. Once the report
is filed, you can use email to follow up on it. Include the advisory's ID
(`GHSA-...`), and leave the details of the vulnerability out of the email.

## Supported runtimes

Reports are accepted for supported runtimes only: Ruby 3.3 or later, JRuby
10 or later, and TruffleRuby releases compatible with Ruby 3.3 or later.
Ruby 3.2 and earlier and JRuby 9.4 aren't supported, and reports that only
affect them won't be accepted.

Reports of vulnerabilities that only affect Ruby 3.3, JRuby, TruffleRuby, or
some combination of them won't be accepted either. The README describes
precautions for applications that run Addressable on these runtimes. A
report is accepted if the issue also affects Ruby 3.4 or later.

## One issue per report

Report each distinct security issue separately, even if you found the
issues together or they affect the same part of the code. Don't bundle
several issues into one report. Each issue needs its own triage, severity,
advisory, CVE and fix, and a bundled report makes it hard to accept one
issue while declining another or to fix them on different schedules. If
two issues are related, mention the other report in each one.

## Include a proposed fix

Because of the recent high volume of security reports, please include a
proposed fix with each report. A good fix includes:

- the proposed fix
- basic test coverage for the fix
- adversarial tests that simulate the exploit
- whenever possible, property-based tests that identify one or more
  invariants on the previously vulnerable code
- a changelog entry that identifies the security risk being mitigated with
  a link to the advisory

Please provide any fixes as a pull request in the advisory's temporary
private fork rather than embedding them as a patch file in the report.

## Put everything in the report

Write and make any updates to the details of the issue in the report
itself rather than in later comments on the advisory. Comments aren't
easily accessible through the API, so follow-up comments can be easy to
miss when interacting with a report programmatically. It's okay to use
comments to talk about changes you've made to the report.
