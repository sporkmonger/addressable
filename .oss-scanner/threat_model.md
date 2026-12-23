# Addressable threat model

## What Addressable is

A Ruby library that parses, builds, normalizes, compares and displays URIs and
IRIs, and expands and matches RFC 6570 URI templates. It makes no network
requests, opens no files and runs no commands. Its security impact comes from
what applications do with its results: they pass untrusted URIs to it, then
decide from the answer whether to connect, redirect, route or display.

- `lib/addressable/uri.rb`: `Addressable::URI`
- `lib/addressable/template.rb`: `Addressable::Template`
- `lib/addressable/idna/native.rb`: IDNA through libidn and the `idn-ruby` gem
- `lib/addressable/idna/pure.rb`: IDNA in Ruby, used when `idn-ruby` can't be
  loaded
- `lib/addressable/unicode_normalization.rb`: Unicode normalization

## Who the attacker is

Someone who controls a string that an application passes to Addressable, but
not the application's code. They usually control one of these:

- a whole URI given to `URI.parse`, `.heuristic_parse`, `.join`, `#join` or
  `.normalized_encode`, and everything then called on the result
- a single component given to `URI.new`, `#merge` or a setter such as `#host=`,
  `#password=`, `#query=` or `#query_values=`
- a URI matched against a template with `Template#match` or `#extract`. The
  template usually comes from the application, but the URI often doesn't
- a value given to `Template#expand` or `#partial_expand`

URI templates themselves are usually trusted; see the next section. Input can
be malformed, very long, in any encoding, or full of unusual Unicode.

Addressable doesn't limit the length of its input, but length limits enforced
elsewhere, such as by browsers, HTTP clients and web servers, will usually
constrain how exploitable a problem with long URIs is. Web servers often limit
a request line to about 8 KB, for example. URIs from other sources, such as
request bodies or stored data, may not be limited. For a problem that depends on
length, give the shortest input that has a real effect, and take these limits
into account when rating its severity.

## What is trusted

- URI template patterns, in most uses. The pattern given to `Template.new`
  normally comes from a trusted source, such as the application's own code.
  **The URIs matched against it are not trusted.** The usual case to assess is a
  trusted template with an untrusted URI, so a template that an application
  could reasonably write must be safe to match against any URI. A problem that
  needs an attacker-chosen pattern is still a valid report, but its severity is
  low.
- Template processors, `heuristic_parse` hints, and other arguments that
  aren't URI text.
- Objects loaded with `YAML.unsafe_load` or `Marshal.load`. Loading untrusted
  data with those is unsafe regardless of what Addressable does.

## What matters most

1. **Host, port and userinfo confusion.** Parsing a URI, converting it
   to a string, normalizing it and parsing the result again should all give the
   same host and port, apart from normalization such as lowercasing. If they
   don't, an application that checks one form and connects to another is exposed
   to SSRF or an allowlist bypass.
2. **Denial of service.** Parsing, normalizing, comparing, joining, expanding
   and matching should take time roughly linear in the length of the input.
   Template matching, which builds regular expressions from the pattern, has
   had the most problems.
3. **Component injection.** A value given to a setter or a template variable
   shouldn't be able to add or change a different component, path segment or
   query parameter, except where the API or RFC 6570 says it can, as reserved
   expansion (`{+var}`) does.
4. **Path normalization.** Dot segments and encoded delimiters have to resolve
   as RFC 3986 says, so that a path check can't be bypassed.
5. **Template matching results.** The mapping should only have variables from
   the template, with values from the places the template gives them.
6. **Deceptive display.** `#display_uri` and `IDNA.to_unicode` shouldn't make
   one host look like another through invisible characters, bidirectional
   controls or invalid Punycode.
7. **Differences between the IDNA backends** that give a different host for the
   same URI, either normalized or displayed.

## Supported runtimes

`SECURITY.md` is the policy, and reports it excludes aren't accepted. In short:

- An issue has to affect MRI Ruby 3.4 or later.
- Issues that only affect Ruby 3.3 or earlier, JRuby, TruffleRuby, or a
  combination of them aren't accepted. That includes slow regular expressions
  that Ruby 3.4's memoization makes fast.

The scanner's Docker image, built from `.oss-scanner/Dockerfile`, has Ruby 4.0.
An issue that reproduces there affects a supported runtime.

## How to exercise it

Run these in `/src` in the Docker image:

```sh
bundle exec rspec                                      # native IDNA
IDNA_MODE=pure bundle exec rspec                       # pure-Ruby IDNA
bundle exec rspec spec/addressable/uri_spec.rb         # one file
bundle exec ruby -Ilib poc.rb                          # a script
IDNA_MODE=pure bundle exec ruby -Ilib poc.rb           # the same, pure IDNA
```

Try anything that involves a non-ASCII or `xn--` host with both backends, and
say which are affected.

A good proof of concept can be a short Ruby script that uses only the public API
and prints an incorrect result, or prints timings at multiple input sizes
showing the growth pattern for a denial of service.

## How we rate severity

These follow our published advisories, which use CVSS 3.1.

- **Critical**: code execution, or memory corruption that Addressable's own
  code makes reachable. We don't expect any.
- **High**: works against ordinary use, with no unusual condition in the
  application. For example, a request-sized URI (8 KB or less) that stalls
  `URI.parse`, `#normalize` or matching against commonly used templates for
  seconds, or a URI where `#host` returns a different host from the one in
  `#to_s`.
- **Medium**: potentially serious, but depends on how the application uses
  Addressable. For example, stalling matching for particular template shapes,
  taking seconds for an input of tens of kilobytes, or a host, port, userinfo
  or path that changes when normalized or serialized, which might matter to an
  application that checks one form and uses another.
- **Low**: limited impact or several conditions. For example, a slowdown that
  needs hundreds of kilobytes or an untrusted template pattern, deceptive
  display that misleads a person but not a program, or a result that is only
  dangerous when the application skips its own validation.

Don't report incorrect results as vulnerabilities unless they have a plausible
security impact.

## Out of scope

- Not blocking private, loopback or link-local addresses, or unusual IPv4 forms
  such as `http://2130706433/`. Addressable isn't an SSRF filter.
- Accepting any scheme, including `javascript:` and `data:`. Applications
  choose which schemes to allow.
- Homographs made of visible characters, such as Cyrillic `а` for Latin `a`,
  in `#display_uri`, except where Addressable violates an RFC, such as RFC 3490
  (IDNA), RFC 3491 (Nameprep) or RFC 3492 (Punycode).
- Differences from IDNA2008 (RFC 5890 to 5893) or UTS #46. Addressable currently
  follows IDNA2003.
- `.heuristic_parse` guessing at malformed input, unless the result has
  a host that isn't in the input.
- Differing from another URI parser when Addressable follows RFC 3986.
- Vulnerabilities in dependencies: `public_suffix`, `idn-ruby`, libidn and
  Ruby itself. A problem in how Addressable calls them is in scope.
- `spec/`, `benchmark/`, `tasks/` and `gemfiles/`.
- Behaviour described as a limitation in the README or the API documentation.

## Duplicates

- Compare each finding with the published advisories, `CHANGELOG.md` and the
  git history first. Report a fix that turned out to be incomplete as a new
  issue, and link to the earlier advisory.
- Findings with the same root cause are one report, even when several public
  methods reach it. List the methods in that report.
- Findings with different root causes are separate reports, even when they're
  in the same method.
