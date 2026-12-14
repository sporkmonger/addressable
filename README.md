# Addressable

<dl>
  <dt>Homepage</dt><dd><a href="https://github.com/sporkmonger/addressable">github.com/sporkmonger/addressable</a></dd>
  <dt>Author</dt><dd><a href="mailto:bob@sporkmonger.com">Bob Aman</a></dd>
  <dt>Copyright</dt><dd>Copyright © Bob Aman</dd>
  <dt>License</dt><dd>Apache 2.0</dd>
</dl>

[![Gem Version](https://img.shields.io/gem/dt/addressable.svg)][gem]
[![Build Status](https://github.com/sporkmonger/addressable/workflows/CI/badge.svg)][actions]
[![Test Coverage Status](https://img.shields.io/coveralls/sporkmonger/addressable.svg)][coveralls]
[![Documentation Coverage Status](https://inch-ci.org/github/sporkmonger/addressable.svg?branch=master)][inch]

[gem]: https://rubygems.org/gems/addressable
[actions]: https://github.com/sporkmonger/addressable/actions
[coveralls]: https://coveralls.io/r/sporkmonger/addressable
[inch]: https://inch-ci.org/github/sporkmonger/addressable

## Description

Addressable is an alternative implementation to the URI implementation
that is part of Ruby's standard library. It is flexible, offers heuristic
parsing, and additionally provides extensive support for IRIs and URI templates.

Addressable closely conforms to RFC 3986, RFC 3987, and RFC 6570 (level 4).

## Reference

- {Addressable::URI}
- {Addressable::Template}

## Example usage

```ruby
require "addressable/uri"

uri = Addressable::URI.parse("http://example.com/path/to/resource/")
uri.scheme
#=> "http"
uri.host
#=> "example.com"
uri.path
#=> "/path/to/resource/"

uri = Addressable::URI.parse("http://www.詹姆斯.com/")
uri.normalize
#=> #<Addressable::URI:0xc9a4c8 URI:http://www.xn--8ws00zhy3a.com/>
```


## URI Templates

For more details, see [RFC 6570](https://www.rfc-editor.org/rfc/rfc6570.txt).


```ruby

require "addressable/template"

template = Addressable::Template.new("http://example.com/{?query*}")
template.expand({
  "query" => {
    'foo' => 'bar',
    'color' => 'red'
  }
})
#=> #<Addressable::URI:0xc9d95c URI:http://example.com/?foo=bar&color=red>

template = Addressable::Template.new("http://example.com/{?one,two,three}")
template.partial_expand({"one" => "1", "three" => 3}).pattern
#=> "http://example.com/?one=1{&two}&three=3"

template = Addressable::Template.new(
  "http://{host}{/segments*}/{?one,two,bogus}{#fragment}"
)
uri = Addressable::URI.parse(
  "http://example.com/a/b/c/?one=1&two=2#foo"
)
template.extract(uri)
#=>
# {
#   "host" => "example.com",
#   "segments" => ["a", "b", "c"],
#   "one" => "1",
#   "two" => "2",
#   "bogus" => nil,
#   "fragment" => "foo"
# }
```

## Install

```console
$ gem install addressable
```

## IDNA support (unicode hostnames)

Addressable converts internationalized hostnames (e.g. `bücher.example`) to
ASCII (`xn--bcher-kva.example`) and back, using one of these backends:

| Backend | Standard | Requires | Used |
|---|---|---|---|
| `Addressable::IDNA::Libidn1` | IDNA2003 | `libidn` and the `idn-ruby` gem | by default, when available |
| `Addressable::IDNA::Pure` | IDNA2003, with some IDNA2008 behavior ([#491](https://github.com/sporkmonger/addressable/issues/491)) | nothing | by default, otherwise |
| `Addressable::IDNA::Libidn2` | IDNA2008 + UTS#46 | `libidn2` (through `ffi`) | only when selected |

`libidn2` is planned to become the default in the next major version.

To install `libidn2` (usually already installed on Linux and macOS):

```console
$ sudo apt-get install libidn2-0 # Debian/Ubuntu
$ brew install libidn2 # macOS
```

To install `libidn` and the `idn-ruby` gem (also add it to your Gemfile):

```console
$ sudo apt-get install libidn11-dev # Debian/Ubuntu
$ brew install libidn # macOS
$ gem install idn-ruby
```

To select a backend, require it and assign it, after requiring Addressable:

```ruby
require "addressable/idna/libidn2"
Addressable::IDNA.backend = Addressable::IDNA::Libidn2

Addressable::IDNA.backend # => Addressable::IDNA::Libidn2
```

By default, a hostname label that can't be converted is kept unchanged. You
can turn on the strict mode to raise an error instead: `Addressable::IDNA`
methods raise `Addressable::IDNA::Error`, and `Addressable::URI` methods raise
`Addressable::URI::InvalidURIError`, with the IDNA error as its `cause`. How
strict this is depends on the backend: `libidn2` rejects more hostnames than
`libidn1`, and the pure Ruby backend rejects only the longest labels.

```ruby
Addressable::IDNA.strict_mode = true # default: false
Addressable::URI.parse("http://xn--zckp1cyg1.sblo.jp/").display_uri
# => Addressable::URI::InvalidURIError (with libidn2)
```

## Supported Ruby versions

Addressable supports Ruby 3.3 or later, JRuby 10 or later, and TruffleRuby
releases compatible with Ruby 3.3 or later. Ruby 3.2 and earlier, and
JRuby 9.4, are no longer supported. Addressable still installs on them for
now, and a future version of Addressable will require Ruby 3.3. On these
environments, Addressable gives a deprecation warning when it's loaded. Like
Ruby's own deprecation warnings, it's only shown when they're turned on,
with `-w`, `-W:deprecated` or `Warning[:deprecated] = true` (only `-w` on
Ruby 2.6 and earlier).

### Untrusted input on Ruby 3.3, JRuby and TruffleRuby

Security reports for issues that only affect Ruby 3.3, JRuby or
TruffleRuby aren't accepted (see [SECURITY.md](SECURITY.md)). If you run
Addressable on one of them and pass it untrusted input, limit how long it
can spend on that input.

On Ruby 3.3 and JRuby, wrap calls that handle untrusted input in a timeout:

```ruby
require "timeout"

uri = Timeout.timeout(1) { Addressable::URI.parse(untrusted_input) }
```

`Timeout.timeout` can interrupt the block at any point, so keep the block
small. On Ruby 3.3, `Regexp.timeout` is an alternative, but it applies to
every regexp in the process.

On TruffleRuby, `Timeout.timeout` can't always interrupt work that's
already in progress. Limit the length of untrusted input instead, for
example by rejecting a URI longer than a few thousand characters before
passing it to Addressable. A length limit works on Ruby 3.3 and JRuby too.

## Semantic Versioning

This project uses [Semantic Versioning](https://semver.org/). You can (and should) specify your
dependency using a pessimistic version constraint covering the major and minor
values:

```ruby
spec.add_dependency 'addressable', '~> 2.7'
```

If you need a specific bug fix, you can also specify minimum tiny versions
without preventing updates to the latest minor release:

```ruby
spec.add_dependency 'addressable', '~> 2.3', '>= 2.3.7'
```
