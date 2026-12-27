# frozen_string_literal: true

# Copyright (C) Bob Aman
#
#    Licensed under the Apache License, Version 2.0 (the "License");
#    you may not use this file except in compliance with the License.
#    You may obtain a copy of the License at
#
#        http://www.apache.org/licenses/LICENSE-2.0
#
#    Unless required by applicable law or agreed to in writing, software
#    distributed under the License is distributed on an "AS IS" BASIS,
#    WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
#    See the License for the specific language governing permissions and
#    limitations under the License.


require "spec_helper"

require "addressable/uri"
require "uri"
require "ipaddr"
require "yaml"

if !"".respond_to?("force_encoding")
  class String
    def force_encoding(encoding)
      @encoding = encoding
    end

    def encoding
      @encoding ||= Encoding::ASCII_8BIT
    end
  end

  class Encoding
    def initialize(name)
      @name = name
    end

    def to_s
      return @name
    end

    UTF_8 = Encoding.new("UTF-8")
    ASCII_8BIT = Encoding.new("US-ASCII")
  end
end

module Fake
  module URI
    class HTTP
      def initialize(uri)
        @uri = uri
      end

      def to_s
        return @uri.to_s
      end

      alias :to_str :to_s
    end
  end
end

describe Addressable::URI, "when created with a non-numeric port number" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:port => "bogus")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with a invalid encoded port number" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:port => "%eb")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with a port number with a " +
    "line break" do
  ["8080\n", "\n8080", "80\nx"].each do |port|
    it "should raise an error for #{port.inspect}" do
      expect do
        Addressable::URI.new(:host => "example.com", :port => port)
      end.to raise_error(Addressable::URI::InvalidURIError)
    end
  end
end

describe Addressable::URI, "when assigned a port number with a line break" do
  before do
    @uri = Addressable::URI.parse("http://example.com:8080/")
  end

  ["81\n", "\n81", "81\nx", "x\n81", ":\n81", "81\r\n", "%0A81"].each do |port|
    it "should raise an error for #{port.inspect}" do
      expect do
        @uri.port = port
      end.to raise_error(Addressable::URI::InvalidURIError)
      expect(@uri.port).to eq(8080)
      expect(@uri.to_s).to eq("http://example.com:8080/")
    end
  end

  it "should still accept a port number without one" do
    @uri.port = "81"
    expect(@uri.port).to eq(81)
  end
end

describe Addressable::URI, "when created with a non-string scheme" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:scheme => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string user" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:user => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string password" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:password => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string userinfo" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:userinfo => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string host" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:host => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string authority" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:authority => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string path" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:path => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string query" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:query => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a non-string fragment" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:fragment => :bogus)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when created with a scheme but no hierarchical " +
    "segment" do
  it "should raise an error" do
    expect do
      Addressable::URI.parse("http:")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "quote handling" do
  describe 'in host name' do
    it "should raise an error for single quote" do
      expect do
        Addressable::URI.parse("http://local\"host/")
      end.to raise_error(Addressable::URI::InvalidURIError)
    end
  end
end

describe Addressable::URI, "newline normalization" do
  it "should not accept newlines in scheme" do
    expect do
      Addressable::URI.parse("ht%0atp://localhost/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should not unescape newline in path" do
    uri = Addressable::URI.parse("http://localhost/%0a").normalize
    expect(uri.to_s).to eq("http://localhost/%0A")
  end

  it "should not unescape newline in hostname" do
    uri = Addressable::URI.parse("http://local%0ahost/").normalize
    expect(uri.to_s).to eq("http://local%0Ahost/")
  end

  it "should not unescape newline in username" do
    uri = Addressable::URI.parse("http://foo%0abar@localhost/").normalize
    expect(uri.to_s).to eq("http://foo%0Abar@localhost/")
  end

  it "should not unescape newline in username" do
    uri = Addressable::URI.parse("http://example:foo%0abar@example/").normalize
    expect(uri.to_s).to eq("http://example:foo%0Abar@example/")
  end

  it "should not accept newline in hostname" do
    uri = Addressable::URI.parse("http://localhost/")
    expect do
      uri.host = "local\nhost"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with ambiguous path" do
  it "should raise an error" do
    expect do
      Addressable::URI.parse("::http")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with an invalid host" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:host => "<invalid>")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with a host consisting of " +
    "sub-delims characters" do
  it "should not raise an error" do
    expect do
      Addressable::URI.new(
        :host => Addressable::URI::CharacterClasses::SUB_DELIMS.gsub(/\\/, '')
      )
    end.not_to raise_error
  end
end

describe Addressable::URI, "when created with a host consisting of " +
    "unreserved characters" do
  it "should not raise an error" do
    expect do
      Addressable::URI.new(
        :host => Addressable::URI::CharacterClasses::UNRESERVED.gsub(/\\/, '')
      )
    end.not_to raise_error
  end
end

describe Addressable::URI, "when created from nil components" do
  before do
    @uri = Addressable::URI.new
  end

  it "should have a nil site value" do
    expect(@uri.site).to eq(nil)
  end

  it "should have an empty path" do
    expect(@uri.path).to eq("")
  end

  it "should be an empty uri" do
    expect(@uri.to_s).to eq("")
  end

  it "should have a nil default port" do
    expect(@uri.default_port).to eq(nil)
  end

  it "should be empty" do
    expect(@uri).to be_empty
  end

  it "should raise an error if the scheme is set to whitespace" do
    expect do
      @uri.scheme = "\t \n"
    end.to raise_error(Addressable::URI::InvalidURIError, /'\t \n'/)
  end

  it "should raise an error if the scheme is set to all digits" do
    expect do
      @uri.scheme = "123"
    end.to raise_error(Addressable::URI::InvalidURIError, /'123'/)
  end

  it "should raise an error if the scheme begins with a digit" do
    expect do
      @uri.scheme = "1scheme"
    end.to raise_error(Addressable::URI::InvalidURIError, /'1scheme'/)
  end

  it "should raise an error if the scheme begins with a plus" do
    expect do
      @uri.scheme = "+scheme"
    end.to raise_error(Addressable::URI::InvalidURIError, /'\+scheme'/)
  end

  it "should raise an error if the scheme begins with a dot" do
    expect do
      @uri.scheme = ".scheme"
    end.to raise_error(Addressable::URI::InvalidURIError, /'\.scheme'/)
  end

  it "should raise an error if the scheme begins with a dash" do
    expect do
      @uri.scheme = "-scheme"
    end.to raise_error(Addressable::URI::InvalidURIError, /'-scheme'/)
  end

  it "should raise an error if the scheme contains an illegal character" do
    expect do
      @uri.scheme = "scheme!"
    end.to raise_error(Addressable::URI::InvalidURIError, /'scheme!'/)
  end

  it "should raise an error if the scheme contains whitespace" do
    expect do
      @uri.scheme = "sch eme"
    end.to raise_error(Addressable::URI::InvalidURIError, /'sch eme'/)
  end

  it "should raise an error if the scheme contains a newline" do
    expect do
      @uri.scheme = "sch\neme"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  [true, false].each do |value|
    ["", "/path", "http://example.com/path?q#f"].each do |uri|
      it "should raise a TypeError when the scheme of '#{uri}' is set to " +
          "#{value}" do
        target = Addressable::URI.parse(uri)
        expect do
          target.scheme = value
        end.to raise_error(
          TypeError, "Can't convert #{value.class} into String."
        )
        expect(target.to_s).to eq(uri)
      end
    end
  end

  it "should raise an error if set into an invalid state" do
    expect do
      @uri.user = "user"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should raise an error if set into an invalid state" do
    expect do
      @uri.password = "pass"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should raise an error if set into an invalid state" do
    expect do
      @uri.scheme = "http"
      @uri.fragment = "fragment"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should raise an error if set into an invalid state" do
    expect do
      @uri.fragment = "fragment"
      @uri.scheme = "http"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when initialized from individual components" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http",
      :user => "user",
      :password => "password",
      :host => "example.com",
      :port => 8080,
      :path => "/path",
      :query => "query=value",
      :fragment => "fragment"
    )
  end

  it "returns 'http' for #scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "returns 'http' for #normalized_scheme" do
    expect(@uri.normalized_scheme).to eq("http")
  end

  it "returns 'user' for #user" do
    expect(@uri.user).to eq("user")
  end

  it "returns 'user' for #normalized_user" do
    expect(@uri.normalized_user).to eq("user")
  end

  it "returns 'password' for #password" do
    expect(@uri.password).to eq("password")
  end

  it "returns 'password' for #normalized_password" do
    expect(@uri.normalized_password).to eq("password")
  end

  it "returns 'user:password' for #userinfo" do
    expect(@uri.userinfo).to eq("user:password")
  end

  it "returns 'user:password' for #normalized_userinfo" do
    expect(@uri.normalized_userinfo).to eq("user:password")
  end

  it "returns 'example.com' for #host" do
    expect(@uri.host).to eq("example.com")
  end

  it "returns 'example.com' for #normalized_host" do
    expect(@uri.normalized_host).to eq("example.com")
  end

  it "returns 'com' for #tld" do
    expect(@uri.tld).to eq("com")
  end

  it "returns 'user:password@example.com:8080' for #authority" do
    expect(@uri.authority).to eq("user:password@example.com:8080")
  end

  it "returns 'user:password@example.com:8080' for #normalized_authority" do
    expect(@uri.normalized_authority).to eq("user:password@example.com:8080")
  end

  it "returns 8080 for #port" do
    expect(@uri.port).to eq(8080)
  end

  it "returns 8080 for #normalized_port" do
    expect(@uri.normalized_port).to eq(8080)
  end

  it "returns 80 for #default_port" do
    expect(@uri.default_port).to eq(80)
  end

  it "returns 'http://user:password@example.com:8080' for #site" do
    expect(@uri.site).to eq("http://user:password@example.com:8080")
  end

  it "returns 'http://user:password@example.com:8080' for #normalized_site" do
    expect(@uri.normalized_site).to eq("http://user:password@example.com:8080")
  end

  it "returns '/path' for #path" do
    expect(@uri.path).to eq("/path")
  end

  it "returns '/path' for #normalized_path" do
    expect(@uri.normalized_path).to eq("/path")
  end

  it "returns 'query=value' for #query" do
    expect(@uri.query).to eq("query=value")
  end

  it "returns 'query=value' for #normalized_query" do
    expect(@uri.normalized_query).to eq("query=value")
  end

  it "returns 'fragment' for #fragment" do
    expect(@uri.fragment).to eq("fragment")
  end

  it "returns 'fragment' for #normalized_fragment" do
    expect(@uri.normalized_fragment).to eq("fragment")
  end

  it "returns #hash" do
    expect(@uri.hash).not_to be nil
  end

  it "returns #to_s" do
    expect(@uri.to_s).to eq(
      "http://user:password@example.com:8080/path?query=value#fragment"
    )
  end

  it "should not be empty" do
    expect(@uri).not_to be_empty
  end

  it "should not be frozen" do
    expect(@uri).not_to be_frozen
  end

  it "should allow destructive operations" do
    expect { @uri.normalize! }.not_to raise_error
  end
end

describe Addressable::URI, "when initialized from " +
    "frozen individual components" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http".freeze,
      :user => "user".freeze,
      :password => "password".freeze,
      :host => "example.com".freeze,
      :port => "8080".freeze,
      :path => "/path".freeze,
      :query => "query=value".freeze,
      :fragment => "fragment".freeze
    )
  end

  it "returns 'http' for #scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "returns 'http' for #normalized_scheme" do
    expect(@uri.normalized_scheme).to eq("http")
  end

  it "returns 'user' for #user" do
    expect(@uri.user).to eq("user")
  end

  it "returns 'user' for #normalized_user" do
    expect(@uri.normalized_user).to eq("user")
  end

  it "returns 'password' for #password" do
    expect(@uri.password).to eq("password")
  end

  it "returns 'password' for #normalized_password" do
    expect(@uri.normalized_password).to eq("password")
  end

  it "returns 'user:password' for #userinfo" do
    expect(@uri.userinfo).to eq("user:password")
  end

  it "returns 'user:password' for #normalized_userinfo" do
    expect(@uri.normalized_userinfo).to eq("user:password")
  end

  it "returns 'example.com' for #host" do
    expect(@uri.host).to eq("example.com")
  end

  it "returns 'example.com' for #normalized_host" do
    expect(@uri.normalized_host).to eq("example.com")
  end

  it "returns 'user:password@example.com:8080' for #authority" do
    expect(@uri.authority).to eq("user:password@example.com:8080")
  end

  it "returns 'user:password@example.com:8080' for #normalized_authority" do
    expect(@uri.normalized_authority).to eq("user:password@example.com:8080")
  end

  it "returns 8080 for #port" do
    expect(@uri.port).to eq(8080)
  end

  it "returns 8080 for #normalized_port" do
    expect(@uri.normalized_port).to eq(8080)
  end

  it "returns 80 for #default_port" do
    expect(@uri.default_port).to eq(80)
  end

  it "returns 'http://user:password@example.com:8080' for #site" do
    expect(@uri.site).to eq("http://user:password@example.com:8080")
  end

  it "returns 'http://user:password@example.com:8080' for #normalized_site" do
    expect(@uri.normalized_site).to eq("http://user:password@example.com:8080")
  end

  it "returns '/path' for #path" do
    expect(@uri.path).to eq("/path")
  end

  it "returns '/path' for #normalized_path" do
    expect(@uri.normalized_path).to eq("/path")
  end

  it "returns 'query=value' for #query" do
    expect(@uri.query).to eq("query=value")
  end

  it "returns 'query=value' for #normalized_query" do
    expect(@uri.normalized_query).to eq("query=value")
  end

  it "returns 'fragment' for #fragment" do
    expect(@uri.fragment).to eq("fragment")
  end

  it "returns 'fragment' for #normalized_fragment" do
    expect(@uri.normalized_fragment).to eq("fragment")
  end

  it "returns #hash" do
    expect(@uri.hash).not_to be nil
  end

  it "returns #to_s" do
    expect(@uri.to_s).to eq(
      "http://user:password@example.com:8080/path?query=value#fragment"
    )
  end

  it "should not be empty" do
    expect(@uri).not_to be_empty
  end

  it "should not be frozen" do
    expect(@uri).not_to be_frozen
  end

  it "should allow destructive operations" do
    expect { @uri.normalize! }.not_to raise_error
  end
end

describe Addressable::URI, "when parsed from a frozen string" do
  before do
    @uri = Addressable::URI.parse(
      "http://user:password@example.com:8080/path?query=value#fragment".freeze
    )
  end

  it "returns 'http' for #scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "returns 'http' for #normalized_scheme" do
    expect(@uri.normalized_scheme).to eq("http")
  end

  it "returns 'user' for #user" do
    expect(@uri.user).to eq("user")
  end

  it "returns 'user' for #normalized_user" do
    expect(@uri.normalized_user).to eq("user")
  end

  it "returns 'password' for #password" do
    expect(@uri.password).to eq("password")
  end

  it "returns 'password' for #normalized_password" do
    expect(@uri.normalized_password).to eq("password")
  end

  it "returns 'user:password' for #userinfo" do
    expect(@uri.userinfo).to eq("user:password")
  end

  it "returns 'user:password' for #normalized_userinfo" do
    expect(@uri.normalized_userinfo).to eq("user:password")
  end

  it "returns 'example.com' for #host" do
    expect(@uri.host).to eq("example.com")
  end

  it "returns 'example.com' for #normalized_host" do
    expect(@uri.normalized_host).to eq("example.com")
  end

  it "returns 'user:password@example.com:8080' for #authority" do
    expect(@uri.authority).to eq("user:password@example.com:8080")
  end

  it "returns 'user:password@example.com:8080' for #normalized_authority" do
    expect(@uri.normalized_authority).to eq("user:password@example.com:8080")
  end

  it "returns 8080 for #port" do
    expect(@uri.port).to eq(8080)
  end

  it "returns 8080 for #normalized_port" do
    expect(@uri.normalized_port).to eq(8080)
  end

  it "returns 80 for #default_port" do
    expect(@uri.default_port).to eq(80)
  end

  it "returns 'http://user:password@example.com:8080' for #site" do
    expect(@uri.site).to eq("http://user:password@example.com:8080")
  end

  it "returns 'http://user:password@example.com:8080' for #normalized_site" do
    expect(@uri.normalized_site).to eq("http://user:password@example.com:8080")
  end

  it "returns '/path' for #path" do
    expect(@uri.path).to eq("/path")
  end

  it "returns '/path' for #normalized_path" do
    expect(@uri.normalized_path).to eq("/path")
  end

  it "returns 'query=value' for #query" do
    expect(@uri.query).to eq("query=value")
  end

  it "returns 'query=value' for #normalized_query" do
    expect(@uri.normalized_query).to eq("query=value")
  end

  it "returns 'fragment' for #fragment" do
    expect(@uri.fragment).to eq("fragment")
  end

  it "returns 'fragment' for #normalized_fragment" do
    expect(@uri.normalized_fragment).to eq("fragment")
  end

  it "returns #hash" do
    expect(@uri.hash).not_to be nil
  end

  it "returns #to_s" do
    expect(@uri.to_s).to eq(
      "http://user:password@example.com:8080/path?query=value#fragment"
    )
  end

  it "should not be empty" do
    expect(@uri).not_to be_empty
  end

  it "should not be frozen" do
    expect(@uri).not_to be_frozen
  end

  it "should allow destructive operations" do
    expect { @uri.normalize! }.not_to raise_error
  end
end

describe Addressable::URI, "when frozen" do
  before do
    @uri = Addressable::URI.new.freeze
  end

  it "returns nil for #scheme" do
    expect(@uri.scheme).to eq(nil)
  end

  it "returns nil for #normalized_scheme" do
    expect(@uri.normalized_scheme).to eq(nil)
  end

  it "returns nil for #user" do
    expect(@uri.user).to eq(nil)
  end

  it "returns nil for #normalized_user" do
    expect(@uri.normalized_user).to eq(nil)
  end

  it "returns nil for #password" do
    expect(@uri.password).to eq(nil)
  end

  it "returns nil for #normalized_password" do
    expect(@uri.normalized_password).to eq(nil)
  end

  it "returns nil for #userinfo" do
    expect(@uri.userinfo).to eq(nil)
  end

  it "returns nil for #normalized_userinfo" do
    expect(@uri.normalized_userinfo).to eq(nil)
  end

  it "returns nil for #host" do
    expect(@uri.host).to eq(nil)
  end

  it "returns nil for #normalized_host" do
    expect(@uri.normalized_host).to eq(nil)
  end

  it "returns nil for #authority" do
    expect(@uri.authority).to eq(nil)
  end

  it "returns nil for #normalized_authority" do
    expect(@uri.normalized_authority).to eq(nil)
  end

  it "returns nil for #port" do
    expect(@uri.port).to eq(nil)
  end

  it "returns nil for #normalized_port" do
    expect(@uri.normalized_port).to eq(nil)
  end

  it "returns nil for #default_port" do
    expect(@uri.default_port).to eq(nil)
  end

  it "returns nil for #site" do
    expect(@uri.site).to eq(nil)
  end

  it "returns nil for #normalized_site" do
    expect(@uri.normalized_site).to eq(nil)
  end

  it "returns '' for #path" do
    expect(@uri.path).to eq('')
  end

  it "returns '' for #normalized_path" do
    expect(@uri.normalized_path).to eq('')
  end

  it "returns nil for #query" do
    expect(@uri.query).to eq(nil)
  end

  it "returns nil for #normalized_query" do
    expect(@uri.normalized_query).to eq(nil)
  end

  it "returns nil for #fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "returns nil for #normalized_fragment" do
    expect(@uri.normalized_fragment).to eq(nil)
  end

  it "returns #hash" do
    expect(@uri.hash).not_to be nil
  end

  it "returns #to_s" do
    expect(@uri.to_s).to eq('')
  end

  it "should be empty" do
    expect(@uri).to be_empty
  end

  it "should be frozen" do
    expect(@uri).to be_frozen
  end

  it "should not be frozen after duping" do
    expect(@uri.dup).not_to be_frozen
  end

  it "should not allow destructive operations" do
    expect { @uri.normalize! }.to raise_error { |error|
      expect(error.message).to match(/can't modify frozen/)
      expect(error).to satisfy { |e| RuntimeError === e || TypeError === e }
    }
  end
end

describe Addressable::URI, "when frozen" do
  before do
    @uri = Addressable::URI.parse(
      "HTTP://example.com.:%38%30/%70a%74%68?a=%31#1%323"
    ).freeze
  end

  it "returns 'HTTP' for #scheme" do
    expect(@uri.scheme).to eq("HTTP")
  end

  it "returns 'http' for #normalized_scheme" do
    expect(@uri.normalized_scheme).to eq("http")
    expect(@uri.normalize.scheme).to eq("http")
  end

  it "returns nil for #user" do
    expect(@uri.user).to eq(nil)
  end

  it "returns nil for #normalized_user" do
    expect(@uri.normalized_user).to eq(nil)
  end

  it "returns nil for #password" do
    expect(@uri.password).to eq(nil)
  end

  it "returns nil for #normalized_password" do
    expect(@uri.normalized_password).to eq(nil)
  end

  it "returns nil for #userinfo" do
    expect(@uri.userinfo).to eq(nil)
  end

  it "returns nil for #normalized_userinfo" do
    expect(@uri.normalized_userinfo).to eq(nil)
  end

  it "returns 'example.com.' for #host" do
    expect(@uri.host).to eq("example.com.")
  end

  it "returns nil for #normalized_host" do
    expect(@uri.normalized_host).to eq("example.com")
    expect(@uri.normalize.host).to eq("example.com")
  end

  it "returns 'example.com.:80' for #authority" do
    expect(@uri.authority).to eq("example.com.:80")
  end

  it "returns 'example.com:80' for #normalized_authority" do
    expect(@uri.normalized_authority).to eq("example.com")
    expect(@uri.normalize.authority).to eq("example.com")
  end

  it "returns 80 for #port" do
    expect(@uri.port).to eq(80)
  end

  it "returns nil for #normalized_port" do
    expect(@uri.normalized_port).to eq(nil)
    expect(@uri.normalize.port).to eq(nil)
  end

  it "returns 80 for #default_port" do
    expect(@uri.default_port).to eq(80)
  end

  it "returns 'HTTP://example.com.:80' for #site" do
    expect(@uri.site).to eq("HTTP://example.com.:80")
  end

  it "returns 'http://example.com' for #normalized_site" do
    expect(@uri.normalized_site).to eq("http://example.com")
    expect(@uri.normalize.site).to eq("http://example.com")
  end

  it "returns '/%70a%74%68' for #path" do
    expect(@uri.path).to eq("/%70a%74%68")
  end

  it "returns '/path' for #normalized_path" do
    expect(@uri.normalized_path).to eq("/path")
    expect(@uri.normalize.path).to eq("/path")
  end

  it "returns 'a=%31' for #query" do
    expect(@uri.query).to eq("a=%31")
  end

  it "returns 'a=1' for #normalized_query" do
    expect(@uri.normalized_query).to eq("a=1")
    expect(@uri.normalize.query).to eq("a=1")
  end

  it "returns '/%70a%74%68?a=%31' for #request_uri" do
    expect(@uri.request_uri).to eq("/%70a%74%68?a=%31")
  end

  it "returns '1%323' for #fragment" do
    expect(@uri.fragment).to eq("1%323")
  end

  it "returns '123' for #normalized_fragment" do
    expect(@uri.normalized_fragment).to eq("123")
    expect(@uri.normalize.fragment).to eq("123")
  end

  it "returns #hash" do
    expect(@uri.hash).not_to be nil
  end

  it "returns #to_s" do
    expect(@uri.to_s).to eq('HTTP://example.com.:80/%70a%74%68?a=%31#1%323')
    expect(@uri.normalize.to_s).to eq('http://example.com/path?a=1#123')
  end

  it "should not be empty" do
    expect(@uri).not_to be_empty
  end

  it "should be frozen" do
    expect(@uri).to be_frozen
  end

  it "should not be frozen after duping" do
    expect(@uri.dup).not_to be_frozen
  end

  it "should not allow destructive operations" do
    expect { @uri.normalize! }.to raise_error { |error|
      expect(error.message).to match(/can't modify frozen/)
      expect(error).to satisfy { |e| RuntimeError === e || TypeError === e }
    }
  end
end

describe Addressable::URI, "when normalized and then deeply frozen" do
  before do
    @uri = Addressable::URI.parse(
      "http://user:password@example.com:8080/path?query=value#fragment"
    ).normalize!

    @uri.instance_variables.each do |var|
      @uri.instance_variable_set(var, @uri.instance_variable_get(var).freeze)
    end

    @uri.freeze
  end

  it "#normalized_scheme should not error" do
    expect { @uri.normalized_scheme }.not_to raise_error
  end

  it "#normalized_user should not error" do
    expect { @uri.normalized_user }.not_to raise_error
  end

  it "#normalized_password should not error" do
    expect { @uri.normalized_password }.not_to raise_error
  end

  it "#normalized_userinfo should not error" do
    expect { @uri.normalized_userinfo }.not_to raise_error
  end

  it "#normalized_host should not error" do
    expect { @uri.normalized_host }.not_to raise_error
  end

  it "#normalized_authority should not error" do
    expect { @uri.normalized_authority }.not_to raise_error
  end

  it "#normalized_port should not error" do
    expect { @uri.normalized_port }.not_to raise_error
  end

  it "#normalized_site should not error" do
    expect { @uri.normalized_site }.not_to raise_error
  end

  it "#normalized_path should not error" do
    expect { @uri.normalized_path }.not_to raise_error
  end

  it "#normalized_query should not error" do
    expect { @uri.normalized_query }.not_to raise_error
  end

  it "#normalized_fragment should not error" do
    expect { @uri.normalized_fragment }.not_to raise_error
  end

  it "should be frozen" do
    expect(@uri).to be_frozen
  end

  it "should not allow destructive operations" do
    expect { @uri.normalize! }.to raise_error(RuntimeError)
  end
end

describe Addressable::URI, "when created from string components" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http", :host => "example.com"
    )
  end

  it "should have a site value of 'http://example.com'" do
    expect(@uri.site).to eq("http://example.com")
  end

  it "should be equal to the equivalent parsed URI" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  it "should raise an error if invalid components omitted" do
    expect do
      @uri.omit(:bogus)
    end.to raise_error(ArgumentError)
    expect do
      @uri.omit(:scheme, :bogus, :path)
    end.to raise_error(ArgumentError)
  end
end

describe Addressable::URI, "when created with a nil host but " +
    "non-nil authority components" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:user => "user", :password => "pass", :port => 80)
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with both an authority and a user" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(
        :user => "user", :authority => "user@example.com:80"
      )
    end.to raise_error(ArgumentError)
  end
end

describe Addressable::URI, "when created with an authority and no port" do
  before do
    @uri = Addressable::URI.new(:authority => "user@example.com")
  end

  it "should not infer a port" do
    expect(@uri.port).to eq(nil)
    expect(@uri.default_port).to eq(nil)
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should have a site value of '//user@example.com'" do
    expect(@uri.site).to eq("//user@example.com")
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when created with a host with trailing dots" do
  before do
    @uri = Addressable::URI.new(:authority => "example...")
  end

  it "should have a stable normalized form" do
    expect(@uri.normalize.normalize.normalize.host).to eq(
      @uri.normalize.host
    )
  end
end

describe Addressable::URI, "when parsed with an internationalized host " +
    "with trailing dots" do
  it "should keep the dots when normalized and displayed" do
    uri = Addressable::URI.parse("http://bücher.example../")
    expect(uri.normalize.to_s).to eq("http://xn--bcher-kva.example../")
    expect(uri.display_uri.to_s).to eq("http://bücher.example../")
  end

  it "should keep the dots when an A-label host is displayed" do
    uri = Addressable::URI.parse("http://xn--bcher-kva.example../")
    expect(uri.display_uri.to_s).to eq("http://bücher.example../")
  end

  it "should drop a single trailing dot when normalized" do
    uri = Addressable::URI.parse("http://bücher.example./")
    expect(uri.normalize.to_s).to eq("http://xn--bcher-kva.example/")
  end
end

describe Addressable::URI, "when parsed with a host with characters " +
    "nameprep maps to nothing" do
  it "should drop them when normalized" do
    uri = Addressable::URI.parse("http://in%C2%ADter%E2%80%8Bnal.example/")
    expect(uri.normalized_host).to eq("internal.example")
    expect(uri).to eq(Addressable::URI.parse("http://internal.example/"))
  end

  it "should display an A-label of only such characters as it is" do
    uri = Addressable::URI.parse("http://xn--zug.example/")
    expect(uri.display_uri.to_s).to eq("http://xn--zug.example/")
  end

  [
    "http://%E2%80%8B/",
    "http://%E2%80%8B.internal.example/",
    "http://%C2%AD%E2%80%8D/x"
  ].each do |input|
    it "should not normalize #{input} to an empty label" do
      expect(Addressable::URI.parse(input).normalize.to_s).to eq(input)
    end
  end
end

describe Addressable::URI, "when parsed with a host IDNA rejects" do
  # Rejected by every backend: a label is empty after nameprep. The rejected
  # label stays pct-encoded. libidn1 and libidn2 still convert the others,
  # the pure-Ruby backend keeps the whole host (unless
  # Addressable::IDNA.strict_mode is on).
  per_label = Addressable::IDNA.backend != Addressable::IDNA::Pure
  [
    ["http://%E2%80%8B.example/", "%E2%80%8B.example"],
    ["http://\u200B.example/", "%E2%80%8B.example"],
    ["http://b%C3%BCcher.%E2%80%8B.example/",
      per_label ? "xn--bcher-kva.%E2%80%8B.example" : "b%C3%BCcher.%E2%80%8B.example"],
    ["http://%E2%80%8B.EXAMPLE:8080/", "%E2%80%8B.example"],
    ["http://%e2%80%8b.\u00C4/",
      per_label ? "%E2%80%8B.xn--4ca" : "%E2%80%8B.%C3%A4"]
  ].each do |input, host|
    it "keeps the host of #{input.inspect} pct-encoded" do
      uri = Addressable::URI.parse(input)
      expect(uri.normalized_host).to eq(host)
      expect(uri.normalize.host).to eq(host)
    end

    it "keeps the rejected label of #{input.inspect} pct-encoded in #display_uri" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to start_with("%E2%80%8B.").or include(".%E2%80%8B.")
    end

    it "compares #{input.inspect} without raising" do
      uri = Addressable::URI.parse(input)
      expect(uri === input).to eq(true)
      expect(uri === "http://example/").to eq(false)
      expect(Addressable::URI.parse("http://example/") === input).to eq(false)
      expect(uri).to eq(Addressable::URI.parse(uri.normalize.to_s))
    end
  end

  # Each backend rejects some hosts the other accepts.
  [
    "http://a\uFFFD.example/",
    "http://a\uE000.example/",
    "http://xn--\u00E9.example/",
    "http://%D7%90a%D7%91.example/",
    "http://x" + ("\u4E00" * 300) + ".example/",
    "foo://a\uFFFD.example/"
  ].each do |input|
    it "normalizes #{input[0, 40].inspect} without raising" do
      uri = Addressable::URI.parse(input)
      decoded = Addressable::URI.unencode_component(uri.host.downcase)
      rejected = begin
        Addressable::IDNA.to_ascii(decoded)
        false
      rescue *Addressable::IDNA::CONVERSION_ERRORS
        true
      end
      expect { uri.normalize }.not_to raise_error
      if rejected
        expect(uri.normalized_host).to eq(
          Addressable::URI.encode_component(decoded, /[^a-z0-9\-.]/)
        )
        expect(uri.display_uri.to_s).to eq(uri.normalize.to_s)
      end
    end
  end
end

describe Addressable::URI, "when parsed with a host with a label that " +
    "breaks the bidi rule" do
  it "should keep it pct-encoded when normalized" do
    [
      "http://example%D7%90.test/",
      "http://example%d7%90.TEST/",
      "http://example" + [0x5D0].pack("U") + ".test/"
    ].each do |input|
      uri = Addressable::URI.parse(input)
      expect(uri.normalized_host).to eq("example%D7%90.test")
      expect(uri.normalize.to_s).to eq("http://example%D7%90.test/")
      expect(uri.display_uri.to_s).to eq("http://example%D7%90.test/")
    end
  end

  it "should display its A-label as it is" do
    uri = Addressable::URI.parse("http://xn--example-c5i.test/")
    expect(uri.display_uri.to_s).to eq("http://xn--example-c5i.test/")
  end
end

describe Addressable::URI, "when parsed with a host whose pct-encoded " +
    "bytes aren't valid UTF-8" do
  [
    ["http://%c3.%a9/", "%C3.%A9", "http://%C3.%A9/"],
    ["http://a%A9b/x", "a%A9b", "http://a%A9b/x"],
    ["//%FF%FE", "%FF%FE", "//%FF%FE"]
  ].each do |input, host, normalized|
    it "keeps the bytes pct-encoded in #normalized_host for #{input}" do
      expect(Addressable::URI.parse(input).normalized_host).to eq(host)
    end

    it "keeps the bytes pct-encoded in #normalize for #{input}" do
      expect(Addressable::URI.parse(input).normalize.to_s).to eq(normalized)
    end

    it "keeps the bytes pct-encoded in #display_uri for #{input}" do
      expect(Addressable::URI.parse(input).display_uri.to_s).to eq(normalized)
    end

    it "can be frozen for #{input}" do
      uri = Addressable::URI.parse(input)
      expect(uri.freeze).to be_frozen
      expect(uri.normalized_host).to eq(host)
    end
  end

  it "still converts a host that is valid UTF-8" do
    uri = Addressable::URI.parse("http://%C3%A9.example/")
    expect(uri.normalized_host).to eq("xn--9ca.example")
  end
end

describe Addressable::URI, "when created with a host with a backslash" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:authority => "example\\example")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with a host with a slash" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:authority => "example/example")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with a host with a space" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:authority => "example example")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when created with both a userinfo and a user" do
  it "should raise an error" do
    expect do
      Addressable::URI.new(:user => "user", :userinfo => "user:pass")
    end.to raise_error(ArgumentError)
  end
end

describe Addressable::URI, "when created with a path that hasn't been " +
    "prefixed with a '/' but a host specified" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http", :host => "example.com", :path => "path"
    )
  end

  it "should prefix a '/' to the path" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/path"))
  end

  it "should have a site value of 'http://example.com'" do
    expect(@uri.site).to eq("http://example.com")
  end

  it "should have an origin of 'http://example.com" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when created with a path that hasn't been " +
    "prefixed with a '/' but no host specified" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http", :path => "path"
    )
  end

  it "should not prefix a '/' to the path" do
    expect(@uri).to eq(Addressable::URI.parse("http:path"))
  end

  it "should have a site value of 'http:'" do
    expect(@uri.site).to eq("http:")
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from an Addressable::URI object" do
  it "should not have unexpected side-effects" do
    original_uri = Addressable::URI.parse("http://example.com/")
    new_uri = Addressable::URI.parse(original_uri)
    new_uri.host = 'www.example.com'
    expect(new_uri.host).to eq('www.example.com')
    expect(new_uri.to_s).to eq('http://www.example.com/')
    expect(original_uri.host).to eq('example.com')
    expect(original_uri.to_s).to eq('http://example.com/')
  end

  it "should not have unexpected side-effects" do
    original_uri = Addressable::URI.parse("http://example.com/")
    new_uri = Addressable::URI.heuristic_parse(original_uri)
    new_uri.host = 'www.example.com'
    expect(new_uri.host).to eq('www.example.com')
    expect(new_uri.to_s).to eq('http://www.example.com/')
    expect(original_uri.host).to eq('example.com')
    expect(original_uri.to_s).to eq('http://example.com/')
  end

  it "should not have unexpected side-effects" do
    original_uri = Addressable::URI.parse("http://example.com/")
    new_uri = Addressable::URI.parse(original_uri)
    new_uri.origin = 'https://www.example.com:8080'
    expect(new_uri.host).to eq('www.example.com')
    expect(new_uri.to_s).to eq('https://www.example.com:8080/')
    expect(original_uri.host).to eq('example.com')
    expect(original_uri.to_s).to eq('http://example.com/')
  end

  it "should not have unexpected side-effects" do
    original_uri = Addressable::URI.parse("http://example.com/")
    new_uri = Addressable::URI.heuristic_parse(original_uri)
    new_uri.origin = 'https://www.example.com:8080'
    expect(new_uri.host).to eq('www.example.com')
    expect(new_uri.to_s).to eq('https://www.example.com:8080/')
    expect(original_uri.host).to eq('example.com')
    expect(original_uri.to_s).to eq('http://example.com/')
  end
end

describe Addressable::URI, "when parsed from something that looks " +
    "like a URI object" do
  it "should parse without error" do
    uri = Addressable::URI.parse(Fake::URI::HTTP.new("http://example.com/"))
    expect do
      Addressable::URI.parse(uri)
    end.not_to raise_error
  end
end

describe Addressable::URI, "when parsed from a standard library URI object" do
  it "should parse without error" do
    uri = Addressable::URI.parse(URI.parse("http://example.com/"))
    expect do
      Addressable::URI.parse(uri)
    end.not_to raise_error
  end
end

describe Addressable::URI, "when parsed from ''" do
  before do
    @uri = Addressable::URI.parse("")
  end

  it "should have no scheme" do
    expect(@uri.scheme).to eq(nil)
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of ''" do
    expect(@uri.path).to eq("")
  end

  it "should have a request URI of '/'" do
    expect(@uri.request_uri).to eq("/")
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'ftp://ftp.is.co.za/rfc/rfc1808.txt'" do
  before do
    @uri = Addressable::URI.parse("ftp://ftp.is.co.za/rfc/rfc1808.txt")
  end

  it "should use the 'ftp' scheme" do
    expect(@uri.scheme).to eq("ftp")
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a host of 'ftp.is.co.za'" do
    expect(@uri.host).to eq("ftp.is.co.za")
  end

  it "should have inferred_port of 21" do
    expect(@uri.inferred_port).to eq(21)
  end

  it "should have a path of '/rfc/rfc1808.txt'" do
    expect(@uri.path).to eq("/rfc/rfc1808.txt")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have an origin of 'ftp://ftp.is.co.za'" do
    expect(@uri.origin).to eq('ftp://ftp.is.co.za')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'http://www.ietf.org/rfc/rfc2396.txt'" do
  before do
    @uri = Addressable::URI.parse("http://www.ietf.org/rfc/rfc2396.txt")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a host of 'www.ietf.org'" do
    expect(@uri.host).to eq("www.ietf.org")
  end

  it "should have inferred_port of 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/rfc/rfc2396.txt'" do
    expect(@uri.path).to eq("/rfc/rfc2396.txt")
  end

  it "should have a request URI of '/rfc/rfc2396.txt'" do
    expect(@uri.request_uri).to eq("/rfc/rfc2396.txt")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should correctly omit components" do
    expect(@uri.omit(:scheme).to_s).to eq("//www.ietf.org/rfc/rfc2396.txt")
    expect(@uri.omit(:path).to_s).to eq("http://www.ietf.org")
  end

  it "should correctly omit components destructively" do
    @uri.omit!(:scheme)
    expect(@uri.to_s).to eq("//www.ietf.org/rfc/rfc2396.txt")
  end

  it "should have an origin of 'http://www.ietf.org'" do
    expect(@uri.origin).to eq('http://www.ietf.org')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'ldap://[2001:db8::7]/c=GB?objectClass?one'" do
  before do
    @uri = Addressable::URI.parse("ldap://[2001:db8::7]/c=GB?objectClass?one")
  end

  it "should use the 'ldap' scheme" do
    expect(@uri.scheme).to eq("ldap")
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a host of '[2001:db8::7]'" do
    expect(@uri.host).to eq("[2001:db8::7]")
  end

  it "should have inferred_port of 389" do
    expect(@uri.inferred_port).to eq(389)
  end

  it "should have a path of '/c=GB'" do
    expect(@uri.path).to eq("/c=GB")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should not allow request URI assignment" do
    expect do
      @uri.request_uri = "/"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should have a query of 'objectClass?one'" do
    expect(@uri.query).to eq("objectClass?one")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should correctly omit components" do
    expect(@uri.omit(:scheme, :authority).to_s).to eq("/c=GB?objectClass?one")
    expect(@uri.omit(:path).to_s).to eq("ldap://[2001:db8::7]?objectClass?one")
  end

  it "should correctly omit components destructively" do
    @uri.omit!(:scheme, :authority)
    expect(@uri.to_s).to eq("/c=GB?objectClass?one")
  end

  it "should raise an error if omission would create an invalid URI" do
    expect do
      @uri.omit(:authority, :path)
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should have an origin of 'ldap://[2001:db8::7]'" do
    expect(@uri.origin).to eq('ldap://[2001:db8::7]')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'mailto:John.Doe@example.com'" do
  before do
    @uri = Addressable::URI.parse("mailto:John.Doe@example.com")
  end

  it "should use the 'mailto' scheme" do
    expect(@uri.scheme).to eq("mailto")
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should not have an inferred_port" do
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should have a path of 'John.Doe@example.com'" do
    expect(@uri.path).to eq("John.Doe@example.com")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

# Section 2 of RFC 6068
describe Addressable::URI, "when parsed from " +
    "'mailto:?to=addr1@an.example,addr2@an.example'" do
  before do
    @uri = Addressable::URI.parse(
      "mailto:?to=addr1@an.example,addr2@an.example"
    )
  end

  it "should use the 'mailto' scheme" do
    expect(@uri.scheme).to eq("mailto")
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should not have an inferred_port" do
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should have a path of ''" do
    expect(@uri.path).to eq("")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should have the To: field value parameterized" do
    expect(@uri.query_values(Hash)["to"]).to eq(
      "addr1@an.example,addr2@an.example"
    )
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'news:comp.infosystems.www.servers.unix'" do
  before do
    @uri = Addressable::URI.parse("news:comp.infosystems.www.servers.unix")
  end

  it "should use the 'news' scheme" do
    expect(@uri.scheme).to eq("news")
  end

  it "should not have an inferred_port" do
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of 'comp.infosystems.www.servers.unix'" do
    expect(@uri.path).to eq("comp.infosystems.www.servers.unix")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'tel:+1-816-555-1212'" do
  before do
    @uri = Addressable::URI.parse("tel:+1-816-555-1212")
  end

  it "should use the 'tel' scheme" do
    expect(@uri.scheme).to eq("tel")
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should not have an inferred_port" do
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should have a path of '+1-816-555-1212'" do
    expect(@uri.path).to eq("+1-816-555-1212")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'telnet://192.0.2.16:80/'" do
  before do
    @uri = Addressable::URI.parse("telnet://192.0.2.16:80/")
  end

  it "should use the 'telnet' scheme" do
    expect(@uri.scheme).to eq("telnet")
  end

  it "should have a host of '192.0.2.16'" do
    expect(@uri.host).to eq("192.0.2.16")
  end

  it "should have a port of 80" do
    expect(@uri.port).to eq(80)
  end

  it "should have a inferred_port of 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a default_port of 23" do
    expect(@uri.default_port).to eq(23)
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a path of '/'" do
    expect(@uri.path).to eq("/")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have an origin of 'telnet://192.0.2.16:80'" do
    expect(@uri.origin).to eq('telnet://192.0.2.16:80')
  end
end

# Section 1.1.2 of RFC 3986
describe Addressable::URI, "when parsed from " +
    "'urn:oasis:names:specification:docbook:dtd:xml:4.1.2'" do
  before do
    @uri = Addressable::URI.parse(
      "urn:oasis:names:specification:docbook:dtd:xml:4.1.2")
  end

  it "should use the 'urn' scheme" do
    expect(@uri.scheme).to eq("urn")
  end

  it "should not have an inferred_port" do
    expect(@uri.inferred_port).to eq(nil)
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of " +
      "'oasis:names:specification:docbook:dtd:xml:4.1.2'" do
    expect(@uri.path).to eq("oasis:names:specification:docbook:dtd:xml:4.1.2")
  end

  it "should not have a request URI" do
    expect(@uri.request_uri).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when heuristically parsed from " +
    "'192.0.2.16:8000/path'" do
  before do
    @uri = Addressable::URI.heuristic_parse("192.0.2.16:8000/path")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a host of '192.0.2.16'" do
    expect(@uri.host).to eq("192.0.2.16")
  end

  it "should have a port of '8000'" do
    expect(@uri.port).to eq(8000)
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a path of '/path'" do
    expect(@uri.path).to eq("/path")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have an origin of 'http://192.0.2.16:8000'" do
    expect(@uri.origin).to eq('http://192.0.2.16:8000')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com'" do
  before do
    @uri = Addressable::URI.parse("http://example.com")
  end

  it "when inspected, should have the correct URI" do
    expect(@uri.inspect).to include("http://example.com")
  end

  it "when inspected, should have the correct class name" do
    expect(@uri.inspect).to include("Addressable::URI")
  end

  it "when inspected, should have the correct object id" do
    expect(@uri.inspect).to include("%#0x" % @uri.object_id)
  end

  context "when Addressable::URI has been sub-classed" do
    class CustomURIClass < Addressable::URI
    end

    before do
      @uri = CustomURIClass.parse("http://example.com")
    end

    it "when inspected, should have the sub-classes name" do
      expect(@uri.inspect).to include("CustomURIClass")
    end
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should be considered ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not have a specified port" do
    expect(@uri.port).to eq(nil)
  end

  it "should have an empty path" do
    expect(@uri.path).to eq("")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
    expect(@uri.query_values).to eq(nil)
  end

  it "should have a request URI of '/'" do
    expect(@uri.request_uri).to eq("/")
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should not be considered relative" do
    expect(@uri).not_to be_relative
  end

  it "should not be exactly equal to 42" do
    expect(@uri.eql?(42)).to eq(false)
  end

  it "should not be equal to 42" do
    expect(@uri == 42).to eq(false)
  end

  it "should not be roughly equal to 42" do
    expect(@uri === 42).to eq(false)
  end

  it "should be exactly equal to http://example.com" do
    expect(@uri.eql?(Addressable::URI.parse("http://example.com"))).to eq(true)
  end

  it "should be roughly equal to http://example.com/" do
    expect(@uri === Addressable::URI.parse("http://example.com/")).to eq(true)
  end

  it "should be roughly equal to the string 'http://example.com/'" do
    expect(@uri === "http://example.com/").to eq(true)
  end

  it "should not be roughly equal to the string " +
      "'http://example.com:bogus/'" do
    expect do
      expect(@uri === "http://example.com:bogus/").to eq(false)
    end.not_to raise_error
  end

  it "should result in itself when joined with itself" do
    expect(@uri.join(@uri).to_s).to eq("http://example.com")
    expect(@uri.join!(@uri).to_s).to eq("http://example.com")
  end

  it "should be equivalent to http://EXAMPLE.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.com"))
  end

  it "should be equivalent to http://EXAMPLE.com:80/" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.com:80/"))
  end

  it "should have the same hash as http://example.com" do
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com").hash)
  end

  it "should have the same hash as http://EXAMPLE.com after assignment" do
    @uri.origin = "http://EXAMPLE.com"
    expect(@uri.hash).to eq(Addressable::URI.parse("http://EXAMPLE.com").hash)
  end

  it "should have a different hash from http://EXAMPLE.com" do
    expect(@uri.hash).not_to eq(Addressable::URI.parse("http://EXAMPLE.com").hash)
  end

  it "should not allow origin assignment without scheme" do
    expect do
      @uri.origin = "example.com"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should not allow origin assignment without host" do
    expect do
      @uri.origin = "http://"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should not allow origin assignment with bogus type" do
    expect do
      @uri.origin = :bogus
    end.to raise_error(TypeError)
  end

  # Section 6.2.3 of RFC 3986
  it "should be equivalent to http://example.com/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/"))
  end

  # Section 6.2.3 of RFC 3986
  it "should be equivalent to http://example.com:/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:/"))
  end

  # Section 6.2.3 of RFC 3986
  it "should be equivalent to http://example.com:80/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:80/"))
  end

  # Section 6.2.2.1 of RFC 3986
  it "should be equivalent to http://EXAMPLE.COM/" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.COM/"))
  end

  it "should have a route of '/path/' to 'http://example.com/path/'" do
    expect(@uri.route_to("http://example.com/path/")).to eq(
      Addressable::URI.parse("/path/")
    )
  end

  it "should have a route of '..' from 'http://example.com/path/'" do
    expect(@uri.route_from("http://example.com/path/")).to eq(
      Addressable::URI.parse("..")
    )
  end

  it "should have a route of '#' to 'http://example.com/'" do
    expect(@uri.route_to("http://example.com/")).to eq(
      Addressable::URI.parse("#")
    )
  end

  it "should have a route of 'http://elsewhere.com/' to " +
      "'http://elsewhere.com/'" do
    expect(@uri.route_to("http://elsewhere.com/")).to eq(
      Addressable::URI.parse("http://elsewhere.com/")
    )
  end

  it "when joined with 'relative/path' should be " +
      "'http://example.com/relative/path'" do
    expect(@uri.join('relative/path')).to eq(
      Addressable::URI.parse("http://example.com/relative/path")
    )
  end

  it "when joined with a bogus object a TypeError should be raised" do
    expect do
      @uri.join(42)
    end.to raise_error(TypeError)
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq(nil)
    expect(@uri.to_s).to eq("http://newuser@example.com")
  end

  it "should have the correct username after assignment" do
    @uri.user = "user@123!"
    expect(@uri.user).to eq("user@123!")
    expect(@uri.normalized_user).to eq("user%40123%21")
    expect(@uri.password).to eq(nil)
    expect(@uri.normalize.to_s).to eq("http://user%40123%21@example.com/")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.user).to eq("")
    expect(@uri.to_s).to eq("http://:newpass@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "%23secret@123!"
    expect(@uri.password).to eq("%23secret@123!")
    expect(@uri.normalized_password).to eq("%23secret%40123%21")
    expect(@uri.user).to eq("")
    expect(@uri.normalize.to_s).to eq("http://:%23secret%40123%21@example.com/")
    expect(@uri.omit(:password).to_s).to eq("http://example.com")
  end

  it "should have the correct user/pass after repeated assignment" do
    @uri.user = nil
    expect(@uri.user).to eq(nil)
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    # Username cannot be nil if the password is set
    expect(@uri.user).to eq("")
    expect(@uri.to_s).to eq("http://:newpass@example.com")
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    @uri.password = nil
    expect(@uri.password).to eq(nil)
    expect(@uri.to_s).to eq("http://newuser@example.com")
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    @uri.password = ""
    expect(@uri.password).to eq("")
    expect(@uri.to_s).to eq("http://newuser:@example.com")
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    @uri.user = nil
    # Username cannot be nil if the password is set
    expect(@uri.user).to eq("")
    expect(@uri.to_s).to eq("http://:newpass@example.com")
  end

  it "should have the correct user/pass after userinfo assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    @uri.userinfo = nil
    expect(@uri.userinfo).to eq(nil)
    expect(@uri.user).to eq(nil)
    expect(@uri.password).to eq(nil)
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => nil,
      :path => "",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

# An empty port is the same as no port (Section 3.2.3 of RFC 3986).
describe Addressable::URI, "when frozen with components it holds" do
  readers = Addressable::URI.public_instance_methods(false).select do |name|
    !name.to_s.end_with?("!", "=") &&
      ![:display, :freeze, :defer_validation, :dup, :clone].include?(name) &&
      [0, -1].include?(Addressable::URI.instance_method(name).arity)
  end

  [
    "", "/p", "p?q", "http://user:pw@example.com:8080/p?q=1#f",
    "HTTP://EXAMPLE.com.:%38%30/%70a%74%68?a=%31#1%323",
    "https://[::1]:443/", "http://www.詹姆斯.com/caf%C3%A9?é#é",
    "mailto:x@y", "//example.com"
  ].each do |input|
    it "returns only frozen strings it holds for '#{input}'" do
      uri = Addressable::URI.parse(input).freeze
      unfrozen = readers.select do |name|
        begin
          first = uri.public_send(name)
        rescue StandardError
          next false
        end
        first.is_a?(String) && first.equal?(uri.public_send(name)) &&
          !first.frozen?
      end
      expect(unfrozen).to be_empty
    end

    it "answers every reader without a FrozenError for '#{input}'" do
      uri = Addressable::URI.parse(input).freeze
      frozen_error = defined?(FrozenError) ? FrozenError : RuntimeError
      raising = readers.select do |name|
        begin
          uri.public_send(name)
          false
        rescue frozen_error => error
          error.message =~ /frozen/
        rescue StandardError
          false
        end
      end
      expect(raising).to be_empty
    end
  end

  [:to_s, :to_str].each do |name|
    it "returns a mutable copy from ##{name} for each call" do
      uri = Addressable::URI.parse("http://example.com/a?b#c").freeze
      string = uri.public_send(name)
      expect(string).to eq("http://example.com/a?b#c")
      expect(string).not_to be_frozen
      expect(string.encoding).to eq(Encoding::UTF_8)
      expect(string).not_to equal(uri.public_send(name))
      string.force_encoding(Encoding::BINARY) << "x"
      expect(uri.public_send(name)).to eq("http://example.com/a?b#c")
      expect(uri.public_send(name).encoding).to eq(Encoding::UTF_8)
      expect(uri.hash).to eq(
        Addressable::URI.parse("http://example.com/a?b#c").hash
      )
    end
  end

  it "keeps returning its cached string from #to_s when not frozen" do
    uri = Addressable::URI.parse("http://example.com/")
    expect(uri.to_s).to equal(uri.to_s)
    expect(uri.to_s).not_to be_frozen
  end

  it "checks enough readers to be meaningful" do
    expect(readers).to include(:host, :normalized_host, :to_s, :authority)
    expect(readers.size).to be > 30
  end

  it "doesn't freeze the strings it was given" do
    components = {
      :scheme => "http".dup, :user => "user".dup, :password => "pw".dup,
      :host => "example.com".dup, :path => "/p".dup, :query => "q".dup,
      :fragment => "f".dup
    }
    uri = Addressable::URI.new(components).freeze
    components.each_value { |string| expect(string).not_to be_frozen }
    expect(uri.host).to eq("example.com")
    expect(uri.host).to be_frozen
  end
end

describe Addressable::URI, "when given false for a component" do
  # Every public setter, including ones added later. URI.new and #merge take
  # the same names as keys, and ignore the ones they don't support.
  setters = Addressable::URI.public_instance_methods.grep(/\A[a-z_]+=\z/).sort
  keys = setters.map { |setter| setter.to_s.chomp("=").to_sym }

  def self.random_uris(count, seed)
    random = Random.new(seed)
    pick = lambda { |values| values[random.rand(values.size)] }
    Array.new(count) do
      scheme = pick.call([nil, "http", "https", "mailto", "foo"])
      authority = pick.call(
        [nil, "", "example.com", "a:b@example.com:8080", "[::1]", "u@h"]
      )
      path = pick.call(["", "/", "/p", "p", "x@y", "/a/b"])
      query = pick.call([nil, "", "q=1", "a=b&c"])
      fragment = pick.call([nil, "", "f"])
      uri = "".dup
      uri << "#{scheme}:" if scheme
      uri << "//#{authority}" if authority
      uri << path
      uri << "?#{query}" if query
      uri << "##{fragment}" if fragment
      uri
    end.select do |uri|
      begin
        Addressable::URI.parse(uri).to_s
        true
      rescue Addressable::URI::InvalidURIError
        false
      end
    end
  end

  uris = [
    "", "/p", "p?q", "?q", "#f", "//example.com", "mailto:x@y",
    "https://[::1]/", "http://a:b@example.com:8080/p?q=1#f"
  ] + random_uris(50, 3986)

  def outcome
    result = yield
    [:ok, result.to_s]
  rescue StandardError => error
    message = error.message.gsub(/TrueClass|FalseClass/, "Boolean").
      gsub(/\b(?:true|false)\b/, "boolean")
    [:raise, error.class, message]
  end

  it "covers enough URIs and setters to be meaningful" do
    expect(uris.uniq.size).to be > 25
    expect(setters).to include(:scheme=, :host=, :path=, :query_values=)
    expect(setters.size).to be >= 16
  end

  it "makes every setter treat false as it treats true" do
    failures = []
    uris.uniq.each do |uri|
      setters.each do |setter|
        results = [true, false].map do |value|
          target = Addressable::URI.parse(uri)
          outcome { target.send(setter, value) } + [target.to_s]
        end
        failures << [uri, setter, *results] if results[0] != results[1]
      end
    end
    expect(failures).to be_empty, lambda {
      "#{failures.size} setters treated false differently " +
      "(uri, setter, true, false):\n" +
      failures.first(10).map { |failure| "  #{failure.inspect}" }.join("\n")
    }
  end

  it "makes URI.new and #merge treat false as they treat true" do
    failures = []
    keys.each do |key|
      results = [true, false].map do |value|
        outcome { Addressable::URI.new(key => value) }
      end
      failures << ["new", key, *results] if results[0] != results[1]
    end
    uris.uniq.each do |uri|
      keys.each do |key|
        results = [true, false].map do |value|
          outcome { Addressable::URI.parse(uri).merge(key => value) }
        end
        failures << [uri, key, *results] if results[0] != results[1]
      end
    end
    expect(failures).to be_empty, lambda {
      "#{failures.size} calls treated false differently " +
      "(uri, key, true, false):\n" +
      failures.first(10).map { |failure| "  #{failure.inspect}" }.join("\n")
    }
  end
end

describe Addressable::URI, "when a setter raises an error" do
  def snapshot(uri)
    components = [
      :scheme, :user, :password, :userinfo, :host, :port, :authority, :path,
      :query, :fragment, :site, :origin, :to_s
    ]
    state = components.map { |component| uri.send(component) }
    state << uri.normalize.to_s << uri.hash
  end

  [
    ["mailto:x@y", :origin=, "https://o.example"],
    ["http://example.com/", :origin=, "ftp://exa mple.com"],
    ["http://example.com/", :host=, "evil.example/@"],
    ["http://example.com", :host=, nil],
    ["http://user@example.com/", :host=, nil],
    ["http://example.com/", :hostname=, "a b"],
    ["http://example.com/", :tld=, "a b"],
    ["http://example.com/", :authority=, "exa mple.com"],
    ["http://example.com/", :site=, "http://a b"],
    ["http://example.com/a", :scheme=, "1http"],
    ["/path", :user=, "alice"],
    ["/path", :password=, "secret"],
    ["/path", :userinfo=, "alice:secret"],
    ["/path", :port=, 8080],
    ["/a", :path=, "//b"],
    ["http://example.com/?q=1#f", :port=, "bogus"]
  ].each do |uri, setter, value|
    it "should leave '#{uri}' unchanged when #{setter} #{value.inspect} raises" do
      fresh = Addressable::URI.parse(uri)
      expected = snapshot(fresh)
      [false, true].each do |warm|
        target = Addressable::URI.parse(uri)
        snapshot(target) if warm
        expect do
          target.send(setter, value)
        end.to raise_error(Addressable::URI::InvalidURIError)
        expect(snapshot(target)).to eq(expected)
        expect(target).to eq(fresh)
      end
    end
  end

  it "should leave the URI unchanged when validation raises at the end " +
      "of defer_validation" do
    uri = Addressable::URI.parse("http://example.com/")
    expected = snapshot(uri)
    expect do
      uri.defer_validation do
        uri.user = "alice"
        uri.host = nil
      end
    end.to raise_error(Addressable::URI::InvalidURIError)
    expect(snapshot(uri)).to eq(expected)
  end

  it "should leave the URI unchanged when the defer_validation block raises" do
    uri = Addressable::URI.parse("http://example.com/")
    expected = snapshot(uri)
    expect do
      uri.defer_validation do
        uri.host = "other.example"
        raise ArgumentError, "stop"
      end
    end.to raise_error(ArgumentError)
    expect(snapshot(uri)).to eq(expected)
  end

  it "should restore the URI from the outermost defer_validation block" do
    uri = Addressable::URI.parse("http://example.com/")
    expected = snapshot(uri)
    expect do
      uri.defer_validation do
        uri.host = "other.example"
        uri.defer_validation do
          uri.user = "alice"
        end
        uri.host = nil
      end
    end.to raise_error(Addressable::URI::InvalidURIError)
    expect(snapshot(uri)).to eq(expected)
  end

  it "should keep the changes of setters that succeed" do
    uri = Addressable::URI.parse("http://example.com/")
    uri.host = "other.example"
    expect { uri.port = "bogus" }.to raise_error(Addressable::URI::InvalidURIError)
    expect(uri.to_s).to eq("http://other.example/")
  end

  it "should still raise FrozenError from a frozen URI's setters" do
    uri = Addressable::URI.parse("http://example.com/").freeze
    expect { uri.host = "other.example" }.to raise_error(
      defined?(FrozenError) ? FrozenError : RuntimeError
    )
    expect(uri.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when assigned an origin with an empty port" do
  before do
    @uri = Addressable::URI.parse("http://placeholder.example/p?q=1#f")
  end

  {
    "http://example.com:" => "http://example.com",
    "HTTPS://EXAMPLE.org:" => "https://example.org",
    "ws://192.0.2.1:" => "ws://192.0.2.1",
    "foo://a-b.example:" => "foo://a-b.example",
    "http://%65xample.com:" => "http://example.com",
    "http://[::1]:" => "http://[::1]",
    "http://[v1.fe80::a]:" => "http://[v1.fe80::a]"
  }.each do |origin, expected|
    it "should treat '#{origin}' as having no port" do
      @uri.origin = origin
      expect(@uri.origin).to eq(expected)
      expect(@uri.port).to eq(nil)
      expect(@uri.to_s).to eq("#{origin.sub(/:\z/, "")}/p?q=1#f")
      expect(@uri.origin).to eq(Addressable::URI.parse(origin).origin)
    end
  end

  [
    "http://u:p@example.com:",
    "http://user:secret@example.com:",
    "http://example.com:8080/a:",
    "http://example.com/a:",
    "http://example.com:?a:"
  ].each do |origin|
    it "should raise for '#{origin}', which isn't an origin" do
      expect do
        @uri.origin = origin
      end.to raise_error(Addressable::URI::InvalidURIError)
      expect(@uri.to_s).to eq("http://placeholder.example/p?q=1#f")
    end
  end
end

# A serialized origin is a scheme, host and port (Section 6.2 of RFC 6454).
describe Addressable::URI, "when assigned an origin" do
  before do
    @uri = Addressable::URI.parse("http://placeholder.example/p?q=1#f")
  end

  {
    "http://[::1]" => ["[::1]", nil],
    "http://[::1]:8080" => ["[::1]", 8080],
    "https://[2001:db8::7]:443" => ["[2001:db8::7]", 443],
    "http://[2001:DB8:0:0:8:800:200C:417A]:81" =>
      ["[2001:DB8:0:0:8:800:200C:417A]", 81],
    "http://[v1.fe80::a]:8080" => ["[v1.fe80::a]", 8080],
    "http://192.0.2.1:8080" => ["192.0.2.1", 8080],
    "http://example.com:80" => ["example.com", 80]
  }.each do |origin, (host, port)|
    it "should take the host and port from '#{origin}'" do
      @uri.origin = origin
      expect(@uri.host).to eq(host)
      expect(@uri.port).to eq(port)
      expect(@uri.path).to eq("/p")
      expect(@uri.query).to eq("q=1")
      expect(@uri.fragment).to eq("f")
      expect(@uri.origin).to eq(Addressable::URI.parse(origin).origin)
    end
  end

  {
    "http://user@example.com" => "userinfo",
    "http://example.com/" => "a path",
    "http://example.com:8080/a" => "a path",
    "http://[::1]/" => "a path",
    "http://example.com?q" => "a query",
    "http://example.com#f" => "a fragment"
  }.each do |origin, part|
    it "should raise for '#{origin}', which has #{part}" do
      expect do
        @uri.origin = origin
      end.to raise_error(
        Addressable::URI::InvalidURIError,
        "An origin cannot include userinfo, a path, query, or fragment."
      )
      expect(@uri.to_s).to eq("http://placeholder.example/p?q=1#f")
    end
  end

  [
    "http://user:secret@example.com",
    "http://user:8080@example.com",
    "http://[::1]@example.com"
  ].each do |origin|
    it "should raise for '#{origin}', which has userinfo" do
      expect do
        @uri.origin = origin
      end.to raise_error(
        Addressable::URI::InvalidURIError,
        "An origin cannot include userinfo, a path, query, or fragment."
      )
      expect(@uri.to_s).to eq("http://placeholder.example/p?q=1#f")
    end
  end

  {
    "http://example.com:http" => "http",
    "http://example.com:8080:8081" => "8080:8081",
    "http://[::1]:8080]" => "8080]",
    "http://example.com:8080\n" => "8080\n",
    "http://example.com:\n8080" => "\n8080",
    "http://[::1]::\n8080" => ":\n8080"
  }.each do |origin, port|
    it "should raise for '#{origin.inspect}', which has an invalid port" do
      expect do
        @uri.origin = origin
      end.to raise_error(
        Addressable::URI::InvalidURIError,
        "Invalid port number: #{port.inspect}"
      )
      expect(@uri.to_s).to eq("http://placeholder.example/p?q=1#f")
    end
  end

  it "should raise for an origin with an unclosed IPv6 host" do
    expect do
      @uri.origin = "http://[::1"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should name the missing scheme" do
    expect do
      @uri.origin = "//example.com"
    end.to raise_error(
      Addressable::URI::InvalidURIError, "An origin cannot omit the scheme."
    )
  end

  it "should name the missing host" do
    expect do
      @uri.origin = "http://"
    end.to raise_error(
      Addressable::URI::InvalidURIError, "An origin cannot omit the host."
    )
  end
end

describe Addressable::URI, "#request_uri" do
  it "percent-encodes line breaks and spaces" do
    uri = Addressable::URI.parse("http://example.com/a b?q=x\r\nX-Injected: 1")
    expect(uri.request_uri).to eq("/a%20b?q=x%0D%0AX-Injected:%201")
  end

  it "percent-encodes other control characters" do
    uri = Addressable::URI.parse("http://example.com/a\x00\tb?c\x1Fd\x7F")
    expect(uri.request_uri).to eq("/a%00%09b?c%1Fd%7F")
  end

  it "percent-encodes control characters set through the setters" do
    uri = Addressable::URI.parse("http://example.com/")
    uri.path = "/a\nb"
    uri.query = "x y"
    expect(uri.request_uri).to eq("/a%0Ab?x%20y")
  end

  it "leaves the path and query unchanged" do
    uri = Addressable::URI.parse("http://example.com/a b?q=x\r\ny")
    uri.request_uri
    expect(uri.path).to eq("/a b")
    expect(uri.query).to eq("q=x\r\ny")
  end

  it "leaves every other character as written" do
    target = "/~user/%7euser/a/../b/./caf%C3%A9/caf\u00E9/cafe\u0301/a|b{c}^d" \
      "?ids[]=1&t=01%3A00&a=%2C+b&q=%zz&r=\"x\""
    uri = Addressable::URI.parse("http://example.com#{target}")
    expect(uri.request_uri).to eq(target)
  end

  it "keeps bytes that aren't valid UTF-8" do
    uri = Addressable::URI.parse("http://example.com/a b?\xFF x".b)
    expect(uri.request_uri).to eq("/a%20b?\xFF%20x".b)
    expect(uri.request_uri.encoding).to eq(Encoding::BINARY)
  end
end

# Section 3.2.1 of RFC 9112
describe Addressable::URI, "when parsed from " +
    "'HTTP://www.w3.org/pub/WWW/TheProject.html'" do
  before do
    @uri = Addressable::URI.parse("HTTP://www.w3.org/pub/WWW/TheProject.html")
  end

  it "should have the correct request URI" do
    expect(@uri.request_uri).to eq("/pub/WWW/TheProject.html")
  end

  it "should have the correct request URI after assignment" do
    @uri.request_uri = "/pub/WWW/TheProject.html?"
    expect(@uri.request_uri).to eq("/pub/WWW/TheProject.html?")
    expect(@uri.path).to eq("/pub/WWW/TheProject.html")
    expect(@uri.query).to eq("")
  end

  it "should have the correct request URI after assignment" do
    @uri.request_uri = "/some/where/else.html"
    expect(@uri.request_uri).to eq("/some/where/else.html")
    expect(@uri.path).to eq("/some/where/else.html")
    expect(@uri.query).to eq(nil)
  end

  it "should have the correct request URI after assignment" do
    @uri.request_uri = "/some/where/else.html?query?string"
    expect(@uri.request_uri).to eq("/some/where/else.html?query?string")
    expect(@uri.path).to eq("/some/where/else.html")
    expect(@uri.query).to eq("query?string")
  end

  it "should have the correct request URI after assignment" do
    @uri.request_uri = "?x=y"
    expect(@uri.request_uri).to eq("/?x=y")
    expect(@uri.path).to eq("/")
    expect(@uri.query).to eq("x=y")
  end

  it "should raise an error if the site value is set to something bogus" do
    expect do
      @uri.site = 42
    end.to raise_error(TypeError)
  end

  it "should raise an error if the request URI is set to something bogus" do
    expect do
      @uri.request_uri = 42
    end.to raise_error(TypeError)
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "HTTP",
      :user => nil,
      :password => nil,
      :host => "www.w3.org",
      :port => nil,
      :path => "/pub/WWW/TheProject.html",
      :query => nil,
      :fragment => nil
    })
  end

  it "should have an origin of 'http://www.w3.org'" do
    expect(@uri.origin).to eq('http://www.w3.org')
  end
end

describe Addressable::URI, "when parsing IPv6 addresses" do
  it "should not raise an error for " +
      "'http://[3ffe:1900:4545:3:200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[3ffe:1900:4545:3:200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[fe80:0:0:0:200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[fe80:0:0:0:200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[fe80::200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[fe80::200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[::1]/'" do
    Addressable::URI.parse("http://[::1]/")
  end

  it "should not raise an error for " +
      "'http://[fe80::1]/'" do
    Addressable::URI.parse("http://[fe80::1]/")
  end

  it "should raise an error for " +
      "'http://[<invalid>]/'" do
    expect do
      Addressable::URI.parse("http://[<invalid>]/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when parsing IPv6 address" do
  subject { Addressable::URI.parse("http://[3ffe:1900:4545:3:200:f8ff:fe21:67cf]/") }
  its(:host) { should == '[3ffe:1900:4545:3:200:f8ff:fe21:67cf]' }
  its(:hostname) { should == '3ffe:1900:4545:3:200:f8ff:fe21:67cf' }
end

describe Addressable::URI, "when assigning IPv6 address" do
  it "should allow to set bare IPv6 address as hostname" do
    uri = Addressable::URI.parse("http://[::1]/")
    uri.hostname = '3ffe:1900:4545:3:200:f8ff:fe21:67cf'
    expect(uri.to_s).to eq('http://[3ffe:1900:4545:3:200:f8ff:fe21:67cf]/')
  end

  it "should allow to set bare IPv6 address as hostname with IPAddr object" do
    uri = Addressable::URI.parse("http://[::1]/")
    uri.hostname = IPAddr.new('3ffe:1900:4545:3:200:f8ff:fe21:67cf')
    expect(uri.to_s).to eq('http://[3ffe:1900:4545:3:200:f8ff:fe21:67cf]/')
  end

  it "should not allow to set bare IPv6 address as host" do
    uri = Addressable::URI.parse("http://[::1]/")
    expect do
      uri.host = '3ffe:1900:4545:3:200:f8ff:fe21:67cf'
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when parsing IPvFuture addresses" do
  it "should not raise an error for " +
      "'http://[v9.3ffe:1900:4545:3:200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[v9.3ffe:1900:4545:3:200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[vff.fe80:0:0:0:200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[vff.fe80:0:0:0:200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[v12.fe80::200:f8ff:fe21:67cf]/'" do
    Addressable::URI.parse("http://[v12.fe80::200:f8ff:fe21:67cf]/")
  end

  it "should not raise an error for " +
      "'http://[va0.::1]/'" do
    Addressable::URI.parse("http://[va0.::1]/")
  end

  it "should not raise an error for " +
      "'http://[v255.fe80::1]/'" do
    Addressable::URI.parse("http://[v255.fe80::1]/")
  end

  it "should raise an error for " +
      "'http://[v0.<invalid>]/'" do
    expect do
      Addressable::URI.parse("http://[v0.<invalid>]/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when parsing a host in brackets" do
  [
    "::", "::1", "1::", "1:2:3:4:5:6:7:8", "1:2:3:4:5:6:7::",
    "::2:3:4:5:6:7:8", "1::8", "FE80::A", "fe80::200:f8ff:fe21:67cf",
    "::ffff:127.0.0.1", "::1.2.3.4", "1:2:3:4:5:6:1.2.3.4",
    "64:ff9b::192.0.2.33", "::255.255.255.255",
    "v1.x", "V1.x", "vF.fe80::a", "v1.a-._~!$&'()*+,;=:"
  ].each do |literal|
    it "accepts the IP literal [#{literal}] and strips the brackets in " +
        "#hostname" do
      uri = Addressable::URI.parse("http://[#{literal}]:8080/")
      expect(uri.host).to eq("[#{literal}]")
      expect(uri.hostname).to eq(literal)
      expect(uri.port).to eq(8080)
    end
  end

  [
    # Names and IPv4 addresses, which RFC 3986 doesn't allow in brackets
    "127.0.0.1", "localhost", "example.com", "127.1", "2130706433",
    "0x7f.1", "",
    # Malformed IPv6 addresses
    "1:2:3:4:5:6:7", "1:2:3:4:5:6:7:8:9", "1:2:3:4:5:6:7:8::",
    "::1:2:3:4:5:6:7:8", "1::2::3", ":::", ":1", "1:", "1:::2",
    "12345::", "::g", "::1.2.3", "::1.2.3.256", "::01.2.3.4",
    "1.2.3.4::", "1:2:3:4:5:6:7:1.2.3.4", "::1.2.3.4:1",
    # Malformed IPvFuture literals
    "v.x", "v1.", "v1x", "vg.x", "v1.x/y", "v1.%41",
    # Zone identifiers, from RFC 6874, which isn't supported
    "fe80::1%25en0"
  ].each do |literal|
    it "raises for [#{literal}], which isn't an IP literal" do
      expect do
        Addressable::URI.parse("http://[#{literal}]/")
      end.to raise_error(Addressable::URI::InvalidURIError)
    end
  end

  [
    "example[.]com", "[::1]x", "x[::1]", "[::1", "::1]", "[[::1]]",
    "[::1][::2]"
  ].each do |host|
    it "raises for brackets that don't enclose the whole host, " +
        "as in #{host}" do
      expect do
        Addressable::URI.new(scheme: "http", host: host)
      end.to raise_error(Addressable::URI::InvalidURIError)
    end
  end

  it "raises when parsing a URI whose host is a name in brackets" do
    expect do
      Addressable::URI.parse("http://[localhost]:8080/path")
    end.to raise_error(Addressable::URI::InvalidURIError, /\[localhost\]/)
  end

  it "raises when setting the host to a name in brackets, and leaves the " +
      "URI unchanged" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.host = "[127.0.0.1]"
    end.to raise_error(Addressable::URI::InvalidURIError)
    expect(uri.to_s).to eq("http://example.com/")
  end

  it "raises when setting the hostname to a name in brackets" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.hostname = "[localhost]"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when setting the hostname to a value with a colon that " +
      "isn't an IPv6 address" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.hostname = "example.com:8080"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when setting the authority to one with a name in brackets" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.authority = "user@[127.0.0.1]:8080"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when joining a reference whose host is a name in brackets" do
    expect do
      Addressable::URI.join("http://example.com/", "//[localhost]/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "still normalizes an IPv6 host" do
    uri = Addressable::URI.parse("HTTP://[FE80::A]:80/")
    expect(uri.normalize.to_s).to eq("http://[fe80::a]/")
  end

  # A pct-encoded bracket in a registered name is part of the name, so it
  # stays pct-encoded: decoded, it would make the normalized host a
  # malformed IP literal.
  {
    "http://a%5Db.example/" => "http://a%5Db.example/",
    "http://a%5Bb%5D.example/" => "http://a%5Bb%5D.example/",
    "http://A%5bB%5d.example/" => "http://a%5Bb%5D.example/",
    "http://xn--mn%5Dchen-n2a.example/" => "http://xn--mn%5Dchen-n2a.example/"
  }.each do |input, normalized|
    it "keeps the brackets in #{input} pct-encoded when normalizing" do
      uri = Addressable::URI.parse(input)
      expect(uri.normalize.to_s).to eq(normalized)
      expect(uri.display_uri.to_s).to eq(normalized)
      expect(Addressable::URI.parse(normalized).normalize.to_s).to eq(
        normalized
      )
    end
  end

  it "checks a long host in brackets in linear time" do
    [
      "[" + "1:" * 50_000 + "1]", "[" + "a" * 100_000 + "]",
      "[v1." + "a" * 100_000 + "/]", "[" + "::" * 50_000 + "]",
      "[::" + "1." * 50_000 + "]"
    ].each do |host|
      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      expect do
        Addressable::URI.new(scheme: "http", host: host)
      end.to raise_error(Addressable::URI::InvalidURIError)
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      expect(elapsed).to be < 1
    end
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/")
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://example.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to HTTP://example.com/" do
    expect(@uri).to eq(Addressable::URI.parse("HTTP://example.com/"))
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://example.com:/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:/"))
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://example.com:80/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:80/"))
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://Example.com/" do
    expect(@uri).to eq(Addressable::URI.parse("http://Example.com/"))
  end

  it "should have the correct username after assignment" do
    @uri.user = nil
    expect(@uri.user).to eq(nil)
    expect(@uri.password).to eq(nil)
    expect(@uri.to_s).to eq("http://example.com/")
  end

  it "should have the correct password after assignment" do
    @uri.password = nil
    expect(@uri.password).to eq(nil)
    expect(@uri.user).to eq(nil)
    expect(@uri.to_s).to eq("http://example.com/")
  end

  it "should have a request URI of '/'" do
    expect(@uri.request_uri).to eq("/")
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => nil,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have the same hash as its duplicate" do
    expect(@uri.hash).to eq(@uri.dup.hash)
  end

  it "should have a different hash from its equivalent String value" do
    expect(@uri.hash).not_to eq(@uri.to_s.hash)
  end

  it "should have the same hash as an equal URI" do
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com/").hash)
  end

  it "should be equivalent to http://EXAMPLE.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.com"))
  end

  it "should be equivalent to http://EXAMPLE.com:80/" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.com:80/"))
  end

  it "should have the same hash as http://example.com/" do
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com/").hash)
  end

  it "should have the same hash as http://example.com after assignment" do
    @uri.path = ""
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com").hash)
  end

  it "should have the same hash as http://example.com/? after assignment" do
    @uri.query = ""
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com/?").hash)
  end

  it "should have the same hash as http://example.com/? after assignment" do
    @uri.query_values = {}
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com/?").hash)
  end

  it "should have the same hash as http://example.com/# after assignment" do
    @uri.fragment = ""
    expect(@uri.hash).to eq(Addressable::URI.parse("http://example.com/#").hash)
  end

  it "should have a different hash from http://example.com" do
    expect(@uri.hash).not_to eq(Addressable::URI.parse("http://example.com").hash)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com?#'" do
  before do
    @uri = Addressable::URI.parse("http://example.com?#")
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => nil,
      :path => "",
      :query => "",
      :fragment => ""
    })
  end

  it "should have a request URI of '/?'" do
    expect(@uri.request_uri).to eq("/?")
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq("http://example.com")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://@example.com/'" do
  before do
    @uri = Addressable::URI.parse("http://@example.com/")
  end

  it "should be equivalent to http://example.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => "",
      :password => nil,
      :host => "example.com",
      :port => nil,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com./'" do
  before do
    @uri = Addressable::URI.parse("http://example.com./")
  end

  it "should be equivalent to http://example.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://:@example.com/'" do
  before do
    @uri = Addressable::URI.parse("http://:@example.com/")
  end

  it "should be equivalent to http://example.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => "",
      :password => "",
      :host => "example.com",
      :port => nil,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'HTTP://EXAMPLE.COM/'" do
  before do
    @uri = Addressable::URI.parse("HTTP://EXAMPLE.COM/")
  end

  it "should be equivalent to http://example.com" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com"))
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "HTTP",
      :user => nil,
      :password => nil,
      :host => "EXAMPLE.COM",
      :port => nil,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end

  it "should have a tld of 'com'" do
    expect(@uri.tld).to eq('com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.example.co.uk/'" do
  before do
    @uri = Addressable::URI.parse("http://www.example.co.uk/")
  end

  it "should have an origin of 'http://www.example.co.uk'" do
    expect(@uri.origin).to eq('http://www.example.co.uk')
  end

  it "should have a tld of 'co.uk'" do
    expect(@uri.tld).to eq('co.uk')
  end

  it "should have a domain of 'example.co.uk'" do
    expect(@uri.domain).to eq('example.co.uk')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://sub_domain.blogspot.com/'" do
  before do
    @uri = Addressable::URI.parse("http://sub_domain.blogspot.com/")
  end

  it "should have an origin of 'http://sub_domain.blogspot.com'" do
    expect(@uri.origin).to eq('http://sub_domain.blogspot.com')
  end

  it "should have a tld of 'com'" do
    expect(@uri.tld).to eq('com')
  end

  it "should have a domain of 'blogspot.com'" do
    expect(@uri.domain).to eq('blogspot.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/~smith/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/~smith/")
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://example.com/%7Esmith/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/%7Esmith/"))
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to http://example.com/%7esmith/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/%7esmith/"))
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/%E8'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/%E8")
  end

  it "should not raise an exception when normalized" do
    expect do
      @uri.normalize
    end.not_to raise_error
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com/%E8"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com/%E8"
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/path%2Fsegment/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/path%2Fsegment/")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should be equal to 'http://example.com/path%2Fsegment/'" do
    expect(@uri.normalize).to be_eql(
      Addressable::URI.parse("http://example.com/path%2Fsegment/")
    )
  end

  it "should not be equal to 'http://example.com/path/segment/'" do
    expect(@uri).not_to eq(
      Addressable::URI.parse("http://example.com/path/segment/")
    )
  end

  it "should not be equal to 'http://example.com/path/segment/'" do
    expect(@uri.normalize).not_to be_eql(
      Addressable::URI.parse("http://example.com/path/segment/")
    )
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?%F6'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?%F6")
  end

  it "should not raise an exception when normalized" do
    expect do
      @uri.normalize
    end.not_to raise_error
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com/?%F6"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com/?%F6"
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/#%F6'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/#%F6")
  end

  it "should not raise an exception when normalized" do
    expect do
      @uri.normalize
    end.not_to raise_error
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com/#%F6"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com/#%F6"
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/%C3%87'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/%C3%87")
  end

  # Based on http://intertwingly.net/blog/2004/07/31/URI-Equivalence
  it "should be equivalent to 'http://example.com/C%CC%A7'" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/C%CC%A7"))
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com/%C3%87"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com/%C3%87"
  end

  it "should raise an error if encoding with an unexpected return type" do
    expect do
      Addressable::URI.normalized_encode(@uri, Integer)
    end.to raise_error(TypeError)
  end

  it "if percent encoded should be 'http://example.com/C%25CC%25A7'" do
    expect(Addressable::URI.encode(@uri).to_s).to eq(
      "http://example.com/%25C3%2587"
    )
  end

  it "if percent encoded should be 'http://example.com/C%25CC%25A7'" do
    expect(Addressable::URI.encode(@uri, Addressable::URI)).to eq(
      Addressable::URI.parse("http://example.com/%25C3%2587")
    )
  end

  it "should raise an error if encoding with an unexpected return type" do
    expect do
      Addressable::URI.encode(@uri, Integer)
    end.to raise_error(TypeError)
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end
end

# RFC 3986, section 6.2.2.2: only unreserved characters may be decoded during normalization
describe Addressable::URI, "when normalizing pct-encoded reserved characters" do
  def self.it_normalizes(input, expected, encoded = expected)
    it "normalizes #{input.inspect} to #{expected.inspect}" do
      expect(Addressable::URI.parse(input).normalize.to_s).to eq(expected)
      expect(Addressable::URI.normalized_encode(input)).to eq(encoded)
    end
  end

  # A reserved character is decoded unless it's a delimiter where it
  # appears. One that isn't allowed in the component is encoded again.
  it_normalizes(
    "http://example.com/%3A%2F%3F%23%5B%5D%40%21%24%26%27%28%29%2A%2B%2C%3B%3D/:@!$&'()*+,;=",
    "http://example.com/:%2F%3F%23%5B%5D@!$&'()*+,;=/:@!$&'()*+,;="
  )
  it_normalizes(
    "http://example.com/?%3A%2F%3F%23%5B%5D%40%21%24%26%27%28%29%2A%2B%2C%3B%3D=" \
      "%3A%2F%3F%23%5B%5D%40%21%24%26%27%28%29%2A%2B%2C%3B%3D&raw=:/?@!$'()*+,=",
    "http://example.com/?:/?%23%5B%5D@!$%26'()*%2B,%3B%3D=" \
      ":/?%23%5B%5D@!$%26'()*%2B,%3B=&raw=:/?@!$'()*+,="
  )
  it_normalizes(
    "http://example.com/#%3A%2F%3F%23%5B%5D%40%21%24%26%27%28%29%2A%2B%2C%3B%3D/raw=:/?@!$&'()*+,;=",
    "http://example.com/#:/?%23%5B%5D@!$&'()*+,;=/raw=:/?@!$&'()*+,;="
  )

  it_normalizes("http://example.com/%41%42%43", "http://example.com/ABC")
  it_normalizes("http://example.com/a%3ab%2fc", "http://example.com/a:b%2Fc")
  it_normalizes("http://example.com/sound%2bvision", "http://example.com/sound+vision")
  it_normalizes("http://example.com/a%23b?c#d", "http://example.com/a%23b?c#d")
  it_normalizes("mailto:a%40b.example", "mailto:a@b.example")
  it_normalizes(
    "http://example.com/?redirect_uri=https%3A%2F%2Fx.example%2Fcb%3Fa%3D1%26b%3D2",
    "http://example.com/?redirect_uri=https://x.example/cb?a=1%26b=2"
  )
  it_normalizes("http://example.com/?a=1%262&b=%3D", "http://example.com/?a=1%262&b==")
  it_normalizes("http://example.com/?a=1%2B2&b=1%3B2", "http://example.com/?a=1%2B2&b=1%3B2")
  it_normalizes("http://example.com/?a%3Db=1&c%3Dd", "http://example.com/?a%3Db=1&c%3Dd")
  it_normalizes("http://example.com/?a=%2B%FF", "http://example.com/?a=%2B%FF")
  it_normalizes("http://example.com/%2B%FF#%2B%FF", "http://example.com/+%FF#+%FF")
  it_normalizes("http://example.com/#a%2Fb%23c", "http://example.com/#a/b%23c")

  # A ";" in a query is a pair separator for #normalize, as it was before.
  it_normalizes("http://example.com/?a=1;b=2", "http://example.com/?a=1%3Bb=2",
    "http://example.com/?a=1;b=2")

  it "keeps a query name's \"=\" when NFC would compose it with a mark" do
    uri = Addressable::URI.parse("http://example.com/?a≠")
    expect(uri.normalize.to_s).to eq("http://example.com/?a=%CC%B8")
    expect(Addressable::URI.normalized_encode(uri.to_s)).to eq(
      "http://example.com/?a=%CC%B8"
    )
  end

  it "keeps a query's delimiters encoded around invalid UTF-8" do
    input = "http://example.com/?a=\xFF%3D&b%3D=%26".b
    expect(Addressable::URI.normalized_encode(input)).to eq(
      "http://example.com/?a=%FF=&b%3D=%26"
    )
    expect(Addressable::URI.parse(input).normalize.to_s).to eq(
      "http://example.com/?a=%FF=&b%3D=%26"
    )
  end

  it "keeps a colon encoded in the first segment of a relative path" do
    expect(Addressable::URI.parse("a%3Ab/c%3Ad").normalize.to_s).to eq("a%3Ab/c:d")
    expect(Addressable::URI.parse("./a%3Ab").normalize.to_s).to eq("a%3Ab")
    expect(Addressable::URI.parse("../a%3Ab").normalize.to_s).to eq("a%3Ab")
    expect(Addressable::URI.new(:path => "./a:b").normalize.to_s).to eq("a%3Ab")
    expect(Addressable::URI.normalized_encode("a%3Ab/c%3Ad")).to eq("a%3Ab/c:d")
    expect(Addressable::URI.parse("/a%3Ab").normalize.to_s).to eq("/a:b")
    expect(Addressable::URI.parse("x:a%3Ab").normalize.to_s).to eq("x:a:b")
  end

  # A relative path's first segment can hold a colon, though to_s refuses to
  # assemble it.
  it "encodes a literal colon in the first segment of a relative path" do
    uri = Addressable::URI.new
    uri.path = "a:b:c/d:e"
    expect { uri.to_s }.to raise_error(Addressable::URI::InvalidURIError)
    expect(uri.normalized_path).to eq("a%3Ab%3Ac/d:e")
    expect(uri.normalize.to_s).to eq("a%3Ab%3Ac/d:e")
  end

  # Removing the dot segment exposes the colon after parsing has accepted it.
  ["./folder:2/readme.md", "../folder:2/readme.md"].each do |input|
    it "encodes a colon exposed by removing the dot segment from #{input}" do
      uri = Addressable::URI.parse(input)
      expect(uri.normalized_path).to eq("folder%3A2/readme.md")
      expect(uri.normalize.to_s).to eq("folder%3A2/readme.md")
      expect(uri.normalize!.to_s).to eq("folder%3A2/readme.md")
    end
  end

  it "keeps encoded delimiters in a sorted query" do
    uri = Addressable::URI.parse("http://example.com/?b=%26%3d&a%3d=%2B%FF")
    expect(uri.normalized_query(:sorted)).to eq("a%3D=%2B%FF&b=%26=")
  end

  it "treats an encoded slash as part of a path segment" do
    uri = Addressable::URI.parse("http://example.com/a%2Fb/../c")
    expect(uri.normalize.to_s).to eq("http://example.com/c")
  end

  it "treats a character and its encoding as equal unless it's a delimiter" do
    expect(Addressable::URI.parse("http://example.com/a%3Ab")).to eq(
      Addressable::URI.parse("http://example.com/a:b")
    )
    expect(Addressable::URI.parse("http://example.com/?a=%3D")).to eq(
      Addressable::URI.parse("http://example.com/?a==")
    )
    expect(Addressable::URI.parse("http://example.com/a%2Fb")).not_to eq(
      Addressable::URI.parse("http://example.com/a/b")
    )
    expect(Addressable::URI.parse("http://example.com/?a%3D=1")).not_to eq(
      Addressable::URI.parse("http://example.com/?a==1")
    )
    expect(Addressable::URI.parse("http://example.com/?a=1%262")).not_to eq(
      Addressable::URI.parse("http://example.com/?a=1&2")
    )
    expect(Addressable::URI.parse("http://example.com/?a=%2B")).not_to eq(
      Addressable::URI.parse("http://example.com/?a=+")
    )
  end

  it "keeps the normalize character classes" do
    expect(Addressable::URI::NormalizeCharacterClasses::PCHAR).to be_a(Regexp)
    expect(Addressable::URI::NormalizeCharacterClasses::FRAGMENT).to be_a(Regexp)
    expect(Addressable::URI::NormalizeCharacterClasses::QUERY).to be_a(Regexp)
  end

  it_normalizes("http://example.com/a%252Fb", "http://example.com/a%252Fb")
  it_normalizes("http://example.com/?q=%2526x", "http://example.com/?q=%2526x")
  it_normalizes("http://example.com/?q=%252B", "http://example.com/?q=%252B")
  it_normalizes("http://example.com/#%2523", "http://example.com/#%2523")
  it_normalizes("http://example.com/%25%32%46", "http://example.com/%252F")
  it_normalizes("http://example.com/100%/a%zz", "http://example.com/100%25/a%25zz")
  it_normalizes("http://example.com/a%%32%46b", "http://example.com/a%252Fb")
  it_normalizes("http://example.com/?q=%%32%42", "http://example.com/?q=%252B")
  it_normalizes("http://example.com/#%%32%33", "http://example.com/#%2523")

  it "doesn't decode a triplet twice when leaving characters encoded" do
    expect(Addressable::URI.normalize_component(
      "a%252Bb%2B", Addressable::URI::CharacterClasses::QUERY, "+"
    )).to eq("a%252Bb%2B")
  end

  it_normalizes("http://example.com/a%2A\u0301", "http://example.com/a*%CC%81")
  it_normalizes("http://example.com/a%2F%CC%81", "http://example.com/a%2F%CC%81")
  it_normalizes("http://example.com/?q=%2B\u0307", "http://example.com/?q=%2B%CC%87")
  it_normalizes("http://example.com/?q%3D\u0338", "http://example.com/?q%3D%CC%B8")
  it_normalizes("http://example.com/e%CC%81%2F\u00E9", "http://example.com/%C3%A9%2F%C3%A9")

  # NFC would turn U+037E GREEK QUESTION MARK into ";", a delimiter, so
  # U+037E is left as it is.
  it_normalizes(
    "http://example.com/a%CD%BEb?c=1%CD%BEd=2#e%CD%BEf",
    "http://example.com/a%CD%BEb?c=1%CD%BEd=2#e%CD%BEf"
  )
  it_normalizes(
    "http://example.com/a\u037Eb?c=1\u037Ed=2#e\u037Ef",
    "http://example.com/a%CD%BEb?c=1%CD%BEd=2#e%CD%BEf"
  )
  it_normalizes("http://example.com/?a=%CD%BE;", "http://example.com/?a=%CD%BE%3B",
    "http://example.com/?a=%CD%BE;")
  it_normalizes("http://example.com/%CD%BE\u0301", "http://example.com/%CD%BE%CC%81")
  it_normalizes("http://example.com/a%CD%BE%FF", "http://example.com/a%CD%BE%FF")
  it_normalizes("http://example.com/\u1FEF\u212A", "http://example.com/%60K")

  it "leaves U+037E out of NFC with any character class" do
    expect(Addressable::URI.normalize_component("a%CD%BEb", "a-z;")).to eq(
      "a%CD%BEb"
    )
    expect(Addressable::URI.normalize_component("a%CD%BEb", "a-z;", "/")).to eq(
      "a%CD%BEb"
    )
    expect(Addressable::URI.normalize_component("a\u037E%41", /[^a-zA-Z;%]/, "%")).to eq(
      "a%CD%BEA"
    )
  end

  it "makes no reserved character with NFC" do
    reserved = ":/?#[]@!$&'()*+,;="
    made = (0x80..0x10FFFF).reject { |c| (0xD800..0xDFFF).cover?(c) }.
      map { |c| c.chr(Encoding::UTF_8) }.
      reject { |c| c.unicode_normalized?(:nfc) }.
      select { |c| reserved.include?(c.unicode_normalize(:nfc)) }
    expect(made).not_to be_empty
    made.each do |c|
      encoded = c.bytes.map { |byte| "%%%02X" % byte }.join
      uri = Addressable::URI.parse("http://example.com/a#{c}?b#{c}#c#{c}")
      expect(uri.normalize.to_s).to eq(
        "http://example.com/a#{encoded}?b#{encoded}#c#{encoded}"
      )
    end
  end

  # Decodes a triplet unless its character is in kept or is "%", encodes a
  # character that isn't allowed, and applies NFC to the text between the
  # triplets it keeps.
  def self.reference_normalize(component, allowed, kept)
    unreserved = "A-Za-z0-9\\-._~"
    items = component.scan(/%[0-9A-Fa-f]{2}|./m).map do |token|
      if token =~ /\A%[0-9A-Fa-f]{2}\z/
        byte = token[1..2].hex
        if (kept + "%").bytes.include?(byte)
          [:kept, token.upcase]
        else
          [:text, byte.chr.b]
        end
      else
        [:text, token.b]
      end
    end
    runs = items.chunk_while { |a, b| a[0] == :text && b[0] == :text }.map do |group|
      [group[0][0], group.map { |item| item[1] }.join]
    end
    valid = runs.all? do |kind, text|
      kind == :kept || text.dup.force_encoding(Encoding::UTF_8).valid_encoding?
    end
    runs.map do |kind, text|
      next text if kind == :kept
      characters = if valid
        # NFC would make ";" of U+037E, so it's left as it is.
        text.force_encoding(Encoding::UTF_8).split(/(\u037E)/).
          each_with_index.flat_map do |part, index|
          index.odd? ? [part] : part.unicode_normalize(:nfc).chars
        end
      else
        text.bytes.map { |byte| byte.chr.b }
      end
      characters.map do |character|
        if character =~ /\A[#{unreserved}#{allowed}]\z/
          character
        else
          character.bytes.map { |byte| "%%%02X" % byte }.join
        end
      end.join
    end.join
  end

  def self.reference_query(query, allowed)
    query.split("&", -1).map do |pair|
      name, separator, value = pair.partition("=")
      reference_normalize(name, allowed, "&;+=") +
        (separator.empty? ? "" : "=" + reference_normalize(value, allowed, "&;+"))
    end.join("&")
  end

  it "normalizes like a single pass that keeps only delimiters encoded" do
    rng = Random.new(589)
    reserved = ":/?#[]@!$&'()*+,;=".chars
    pieces = reserved + %w(a Z 0 - _ ~ e) +
      reserved.map { |c| "%%%02X" % c.ord } +
      reserved.map { |c| "%%%02x" % c.ord } +
      %w(%41 %7a %30 %2D %5F %7E %25 2F 3a 41 26 % %G1 %FF %C3%A9) +
      %w(%32 %46 %33 %42 %36 %61 %65 %CC%81) +
      ["é", "\"", "<", "|", "́", "̧", "̸", "̇", "%CD%BE", "\u037E"]
    sub_delims = Regexp.escape("!$&'()*+,;=")
    path_chars = sub_delims + ":@/"
    query_chars = sub_delims + ":@/?"
    pair_chars = Regexp.escape("!$'()*+,=") + ":@/?"
    wrong = []
    2000.times do
      part = lambda do
        Array.new(rng.rand(0..6)) { pieces.sample(random: rng) }.join
      end
      path = part.call.delete("?#")
      query = part.call.delete("#")
      fragment = part.call
      input = "http://example.com/#{path}?#{query}##{fragment}"
      begin
        uri = Addressable::URI.parse(input)
      rescue Addressable::URI::InvalidURIError
        next
      end
      path_part = self.class.reference_normalize(path, path_chars, "/")
      fragment_part = self.class.reference_normalize(fragment, query_chars, "")
      pairs = self.class.reference_query(query, pair_chars)
      normalized = "http://example.com/" + path_part +
        (pairs.empty? ? "" : "?" + pairs) +
        (fragment_part.empty? ? "" : "#" + fragment_part)
      encoded = "http://example.com/" + path_part +
        "?" + self.class.reference_query(query, query_chars) +
        "#" + fragment_part
      if uri.normalize.to_s != normalized
        wrong << [input, uri.normalize.to_s, normalized]
      end
      if Addressable::URI.normalized_encode(input) != encoded
        wrong << [input, Addressable::URI.normalized_encode(input), encoded]
      end
    end
    expect(wrong.first(5)).to eq([])
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q=string'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q=string")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/'" do
    expect(@uri.path).to eq("/")
  end

  it "should have a query string of 'q=string'" do
    expect(@uri.query).to eq("q=string")
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should not be considered relative" do
    expect(@uri).not_to be_relative
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com:80/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com:80/")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com:80'" do
    expect(@uri.authority).to eq("example.com:80")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have explicit port 80" do
    expect(@uri.port).to eq(80)
  end

  it "should have a path of '/'" do
    expect(@uri.path).to eq("/")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should not be considered relative" do
    expect(@uri).not_to be_relative
  end

  it "should be exactly equal to http://example.com:80/" do
    expect(@uri.eql?(Addressable::URI.parse("http://example.com:80/"))).to eq(true)
  end

  it "should be roughly equal to http://example.com/" do
    expect(@uri === Addressable::URI.parse("http://example.com/")).to eq(true)
  end

  it "should be roughly equal to the string 'http://example.com/'" do
    expect(@uri === "http://example.com/").to eq(true)
  end

  it "should not be roughly equal to the string " +
      "'http://example.com:bogus/'" do
    expect do
      expect(@uri === "http://example.com:bogus/").to eq(false)
    end.not_to raise_error
  end

  it "should result in itself when joined with itself" do
    expect(@uri.join(@uri).to_s).to eq("http://example.com:80/")
    expect(@uri.join!(@uri).to_s).to eq("http://example.com:80/")
  end

  # Section 6.2.3 of RFC 3986
  it "should be equal to http://example.com/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com/"))
  end

  # Section 6.2.3 of RFC 3986
  it "should be equal to http://example.com:/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:/"))
  end

  # Section 6.2.3 of RFC 3986
  it "should be equal to http://example.com:80/" do
    expect(@uri).to eq(Addressable::URI.parse("http://example.com:80/"))
  end

  # Section 6.2.2.1 of RFC 3986
  it "should be equal to http://EXAMPLE.COM/" do
    expect(@uri).to eq(Addressable::URI.parse("http://EXAMPLE.COM/"))
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => 80,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com:80/"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com:80/"
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com:8080/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com:8080/")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com:8080'" do
    expect(@uri.authority).to eq("example.com:8080")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 8080" do
    expect(@uri.inferred_port).to eq(8080)
  end

  it "should have explicit port 8080" do
    expect(@uri.port).to eq(8080)
  end

  it "should have default port 80" do
    expect(@uri.default_port).to eq(80)
  end

  it "should have a path of '/'" do
    expect(@uri.path).to eq("/")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should not be considered relative" do
    expect(@uri).not_to be_relative
  end

  it "should be exactly equal to http://example.com:8080/" do
    expect(@uri.eql?(Addressable::URI.parse(
      "http://example.com:8080/"))).to eq(true)
  end

  it "should have a route of 'http://example.com:8080/' from " +
      "'http://example.com/path/to/'" do
    expect(@uri.route_from("http://example.com/path/to/")).to eq(
      Addressable::URI.parse("http://example.com:8080/")
    )
  end

  it "should have a route of 'http://example.com:8080/' from " +
      "'http://example.com:80/path/to/'" do
    expect(@uri.route_from("http://example.com:80/path/to/")).to eq(
      Addressable::URI.parse("http://example.com:8080/")
    )
  end

  it "should have a route of '../../' from " +
      "'http://example.com:8080/path/to/'" do
    expect(@uri.route_from("http://example.com:8080/path/to/")).to eq(
      Addressable::URI.parse("../../")
    )
  end

  it "should have a route of 'http://example.com:8080/' from " +
      "'http://user:pass@example.com/path/to/'" do
    expect(@uri.route_from("http://user:pass@example.com/path/to/")).to eq(
      Addressable::URI.parse("http://example.com:8080/")
    )
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => 8080,
      :path => "/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com:8080'" do
    expect(@uri.origin).to eq('http://example.com:8080')
  end

  it "should not change if encoded with the normalizing algorithm" do
    expect(Addressable::URI.normalized_encode(@uri).to_s).to eq(
      "http://example.com:8080/"
    )
    expect(Addressable::URI.normalized_encode(@uri, Addressable::URI).to_s).to be ===
      "http://example.com:8080/"
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com:%38%30/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com:%38%30/")
  end

  it "should have the correct port" do
    expect(@uri.port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

describe Addressable::URI, "when parsed with empty port" do
  subject(:uri) do
    Addressable::URI.parse("//example.com:")
  end

  it "should not infer a port" do
    expect(uri.port).to be(nil)
  end

  it "should have a site value of '//example.com'" do
    expect(uri.site).to eq("//example.com")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/%2E/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/%2E/")
  end

  it "should be considered to be in normal form" do
    skip(
      'path segment normalization should happen before ' +
      'percent escaping normalization'
    )
    @uri.normalize.should be_eql(@uri)
  end

  it "should normalize to 'http://example.com/%2E/'" do
    skip(
      'path segment normalization should happen before ' +
      'percent escaping normalization'
    )
    expect(@uri.normalize).to eq("http://example.com/%2E/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/..'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/..")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/../..'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/../..")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/path(/..'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/path(/..")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/(path)/..'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/(path)/..")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/path(/../'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/path(/../")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/(path)/../'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/(path)/../")
  end

  it "should have the correct port" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'/..//example.com'" do
  before do
    @uri = Addressable::URI.parse("/..//example.com")
  end

  it "should become invalid when normalized" do
    expect do
      @uri.normalize
    end.to raise_error(Addressable::URI::InvalidURIError, /authority/)
  end

  it "should have a path of '/..//example.com'" do
    expect(@uri.path).to eq("/..//example.com")
  end
end

describe Addressable::URI, "when parsed from '/a/b/c/./../../g'" do
  before do
    @uri = Addressable::URI.parse("/a/b/c/./../../g")
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  # Section 5.2.4 of RFC 3986
  it "should normalize to '/a/g'" do
    expect(@uri.normalize.to_s).to eq("/a/g")
  end
end

describe Addressable::URI, "when parsed from 'mid/content=5/../6'" do
  before do
    @uri = Addressable::URI.parse("mid/content=5/../6")
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  # Section 5.2.4 of RFC 3986
  it "should normalize to 'mid/6'" do
    expect(@uri.normalize.to_s).to eq("mid/6")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.example.com///../'" do
  before do
    @uri = Addressable::URI.parse('http://www.example.com///../')
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end

  it "should normalize to 'http://www.example.com//'" do
    expect(@uri.normalize.to_s).to eq("http://www.example.com//")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/path/to/resource/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/path/to/resource/")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/path/to/resource/'" do
    expect(@uri.path).to eq("/path/to/resource/")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should not be considered relative" do
    expect(@uri).not_to be_relative
  end

  it "should be exactly equal to http://example.com:8080/" do
    expect(@uri.eql?(Addressable::URI.parse(
      "http://example.com/path/to/resource/"))).to eq(true)
  end

  it "should have a route of 'resource/' from " +
      "'http://example.com/path/to/'" do
    expect(@uri.route_from("http://example.com/path/to/")).to eq(
      Addressable::URI.parse("resource/")
    )
  end

  it "should have a route of '../' from " +
    "'http://example.com/path/to/resource/sub'" do
    expect(@uri.route_from("http://example.com/path/to/resource/sub")).to eq(
      Addressable::URI.parse("../")
    )
  end


  it "should have a route of 'resource/' from " +
    "'http://example.com/path/to/another'" do
    expect(@uri.route_from("http://example.com/path/to/another")).to eq(
      Addressable::URI.parse("resource/")
    )
  end

  it "should have a route of 'resource/' from " +
      "'http://example.com/path/to/res'" do
    expect(@uri.route_from("http://example.com/path/to/res")).to eq(
      Addressable::URI.parse("resource/")
    )
  end

  it "should have a route of 'resource/' from " +
      "'http://example.com:80/path/to/'" do
    expect(@uri.route_from("http://example.com:80/path/to/")).to eq(
      Addressable::URI.parse("resource/")
    )
  end

  it "should have a route of 'http://example.com/path/to/' from " +
      "'http://example.com:8080/path/to/'" do
    expect(@uri.route_from("http://example.com:8080/path/to/")).to eq(
      Addressable::URI.parse("http://example.com/path/to/resource/")
    )
  end

  it "should have a route of 'http://example.com/path/to/' from " +
      "'http://user:pass@example.com/path/to/'" do
    expect(@uri.route_from("http://user:pass@example.com/path/to/")).to eq(
      Addressable::URI.parse("http://example.com/path/to/resource/")
    )
  end

  it "should have a route of '../../path/to/resource/' from " +
      "'http://example.com/to/resource/'" do
    expect(@uri.route_from("http://example.com/to/resource/")).to eq(
      Addressable::URI.parse("../../path/to/resource/")
    )
  end

  it "should have a route of './' from " +
      "'http://example.com/path/to/resource/?query=x'" do
    expect(
      @uri.route_from("http://example.com/path/to/resource/?query=x").to_s
    ).to eq("./")
  end

  it "should correctly convert to a hash" do
    expect(@uri.to_hash).to eq({
      :scheme => "http",
      :user => nil,
      :password => nil,
      :host => "example.com",
      :port => nil,
      :path => "/path/to/resource/",
      :query => nil,
      :fragment => nil
    })
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end
end

describe Addressable::URI, "when parsed from " +
    "'relative/path/to/resource'" do
  before do
    @uri = Addressable::URI.parse("relative/path/to/resource")
  end

  it "should not have a scheme" do
    expect(@uri.scheme).to eq(nil)
  end

  it "should not be considered ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should not have an authority segment" do
    expect(@uri.authority).to eq(nil)
  end

  it "should not have a host" do
    expect(@uri.host).to eq(nil)
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should not have a port" do
    expect(@uri.port).to eq(nil)
  end

  it "should have a path of 'relative/path/to/resource'" do
    expect(@uri.path).to eq("relative/path/to/resource")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should not be considered absolute" do
    expect(@uri).not_to be_absolute
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "should raise an error if routing is attempted" do
    expect do
      @uri.route_to("http://example.com/")
    end.to raise_error(ArgumentError, /relative\/path\/to\/resource/)
    expect do
      @uri.route_from("http://example.com/")
    end.to raise_error(ArgumentError, /relative\/path\/to\/resource/)
  end

  it "when joined with 'another/relative/path' should be " +
      "'relative/path/to/another/relative/path'" do
    expect(@uri.join('another/relative/path')).to eq(
      Addressable::URI.parse("relative/path/to/another/relative/path")
    )
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end
end

describe Addressable::URI, "when parsed from " +
    "'relative_path_with_no_slashes'" do
  before do
    @uri = Addressable::URI.parse("relative_path_with_no_slashes")
  end

  it "should not have a scheme" do
    expect(@uri.scheme).to eq(nil)
  end

  it "should not be considered ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should not have an authority segment" do
    expect(@uri.authority).to eq(nil)
  end

  it "should not have a host" do
    expect(@uri.host).to eq(nil)
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should not have a port" do
    expect(@uri.port).to eq(nil)
  end

  it "should have a path of 'relative_path_with_no_slashes'" do
    expect(@uri.path).to eq("relative_path_with_no_slashes")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should not be considered absolute" do
    expect(@uri).not_to be_absolute
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "when joined with 'another_relative_path' should be " +
      "'another_relative_path'" do
    expect(@uri.join('another_relative_path')).to eq(
      Addressable::URI.parse("another_relative_path")
    )
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/file.txt'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/file.txt")
  end

  it "should have a scheme of 'http'" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/file.txt'" do
    expect(@uri.path).to eq("/file.txt")
  end

  it "should have a basename of 'file.txt'" do
    expect(@uri.basename).to eq("file.txt")
  end

  it "should have an extname of '.txt'" do
    expect(@uri.extname).to eq(".txt")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should have a route of 'file.txt' from " +
      "'http://example.com/file.txt?x=1'" do
    expect(@uri.route_from("http://example.com/file.txt?x=1")).to eq(
      Addressable::URI.parse("file.txt")
    )
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/a:b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/a:b")
  end

  it "should have a route of './a:b' from " +
      "'http://example.com/a:b?x=1'" do
    expect(@uri.route_from("http://example.com/a:b?x=1").to_s).to eq("./a:b")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/file.txt;parameter'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/file.txt;parameter")
  end

  it "should have a scheme of 'http'" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/file.txt;parameter'" do
    expect(@uri.path).to eq("/file.txt;parameter")
  end

  it "should have a basename of 'file.txt'" do
    expect(@uri.basename).to eq("file.txt")
  end

  it "should have an extname of '.txt'" do
    expect(@uri.extname).to eq(".txt")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/file.txt;x=y'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/file.txt;x=y")
  end

  it "should have a scheme of 'http'" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a scheme of 'http'" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'example.com'" do
    expect(@uri.authority).to eq("example.com")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have no username" do
    expect(@uri.user).to eq(nil)
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/file.txt;x=y'" do
    expect(@uri.path).to eq("/file.txt;x=y")
  end

  it "should have an extname of '.txt'" do
    expect(@uri.extname).to eq(".txt")
  end

  it "should have no query string" do
    expect(@uri.query).to eq(nil)
  end

  it "should have no fragment" do
    expect(@uri.fragment).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'svn+ssh://developername@rubyforge.org/var/svn/project'" do
  before do
    @uri = Addressable::URI.parse(
      "svn+ssh://developername@rubyforge.org/var/svn/project"
    )
  end

  it "should have a scheme of 'svn+ssh'" do
    expect(@uri.scheme).to eq("svn+ssh")
  end

  it "should be considered to be ip-based" do
    expect(@uri).to be_ip_based
  end

  it "should have a path of '/var/svn/project'" do
    expect(@uri.path).to eq("/var/svn/project")
  end

  it "should have a username of 'developername'" do
    expect(@uri.user).to eq("developername")
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'ssh+svn://developername@RUBYFORGE.ORG/var/svn/project'" do
  before do
    @uri = Addressable::URI.parse(
      "ssh+svn://developername@RUBYFORGE.ORG/var/svn/project"
    )
  end

  it "should have a scheme of 'ssh+svn'" do
    expect(@uri.scheme).to eq("ssh+svn")
  end

  it "should have a normalized scheme of 'svn+ssh'" do
    expect(@uri.normalized_scheme).to eq("svn+ssh")
  end

  it "should have a normalized site of 'svn+ssh'" do
    expect(@uri.normalized_site).to eq("svn+ssh://developername@rubyforge.org")
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of '/var/svn/project'" do
    expect(@uri.path).to eq("/var/svn/project")
  end

  it "should have a username of 'developername'" do
    expect(@uri.user).to eq("developername")
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should not be considered to be in normal form" do
    expect(@uri.normalize).not_to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'mailto:user@example.com'" do
  before do
    @uri = Addressable::URI.parse("mailto:user@example.com")
  end

  it "should have a scheme of 'mailto'" do
    expect(@uri.scheme).to eq("mailto")
  end

  it "should not be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of 'user@example.com'" do
    expect(@uri.path).to eq("user@example.com")
  end

  it "should have no user" do
    expect(@uri.user).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'tag:example.com,2006-08-18:/path/to/something'" do
  before do
    @uri = Addressable::URI.parse(
      "tag:example.com,2006-08-18:/path/to/something")
  end

  it "should have a scheme of 'tag'" do
    expect(@uri.scheme).to eq("tag")
  end

  it "should be considered to be ip-based" do
    expect(@uri).not_to be_ip_based
  end

  it "should have a path of " +
      "'example.com,2006-08-18:/path/to/something'" do
    expect(@uri.path).to eq("example.com,2006-08-18:/path/to/something")
  end

  it "should have no user" do
    expect(@uri.user).to eq(nil)
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/x;y/'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/x;y/")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?x=1&y=2'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?x=1&y=2")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end
end

describe Addressable::URI, "when parsed from " +
    "'view-source:http://example.com/'" do
  before do
    @uri = Addressable::URI.parse("view-source:http://example.com/")
  end

  it "should have a scheme of 'view-source'" do
    expect(@uri.scheme).to eq("view-source")
  end

  it "should have a path of 'http://example.com/'" do
    expect(@uri.path).to eq("http://example.com/")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://user:pass@example.com/path/to/resource?query=x#fragment'" do
  before do
    @uri = Addressable::URI.parse(
      "http://user:pass@example.com/path/to/resource?query=x#fragment")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have an authority segment of 'user:pass@example.com'" do
    expect(@uri.authority).to eq("user:pass@example.com")
  end

  it "should have a username of 'user'" do
    expect(@uri.user).to eq("user")
  end

  it "should have a password of 'pass'" do
    expect(@uri.password).to eq("pass")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/path/to/resource'" do
    expect(@uri.path).to eq("/path/to/resource")
  end

  it "should have a query string of 'query=x'" do
    expect(@uri.query).to eq("query=x")
  end

  it "should have a fragment of 'fragment'" do
    expect(@uri.fragment).to eq("fragment")
  end

  it "should be considered to be in normal form" do
    expect(@uri.normalize).to be_eql(@uri)
  end

  it "should have a route of '../../' to " +
      "'http://user:pass@example.com/path/'" do
    expect(@uri.route_to("http://user:pass@example.com/path/")).to eq(
      Addressable::URI.parse("../../")
    )
  end

  it "should have a route of 'to/resource?query=x#fragment' " +
      "from 'http://user:pass@example.com/path/'" do
    expect(@uri.route_from("http://user:pass@example.com/path/")).to eq(
      Addressable::URI.parse("to/resource?query=x#fragment")
    )
  end

  it "should have a route of '?query=x#fragment' " +
      "from 'http://user:pass@example.com/path/to/resource'" do
    expect(@uri.route_from("http://user:pass@example.com/path/to/resource")).to eq(
      Addressable::URI.parse("?query=x#fragment")
    )
  end

  it "should have a route of '#fragment' " +
      "from 'http://user:pass@example.com/path/to/resource?query=x'" do
    expect(@uri.route_from(
      "http://user:pass@example.com/path/to/resource?query=x")).to eq(
        Addressable::URI.parse("#fragment")
    )
  end

  it "should have a route of '#fragment' from " +
      "'http://user:pass@example.com/path/to/resource?query=x#fragment'" do
    expect(@uri.route_from(
      "http://user:pass@example.com/path/to/resource?query=x#fragment"
    )).to eq(Addressable::URI.parse("#fragment"))
  end

  it "should have a route of 'http://elsewhere.com/' to " +
      "'http://elsewhere.com/'" do
    expect(@uri.route_to("http://elsewhere.com/")).to eq(
      Addressable::URI.parse("http://elsewhere.com/")
    )
  end

  it "should have a route of " +
      "'http://user:pass@example.com/path/to/resource?query=x#fragment' " +
      "from 'http://example.com/path/to/'" do
    expect(@uri.route_from("http://elsewhere.com/path/to/")).to eq(
      Addressable::URI.parse(
        "http://user:pass@example.com/path/to/resource?query=x#fragment")
    )
  end

  it "should have the correct scheme after assignment" do
    @uri.scheme = "ftp"
    expect(@uri.scheme).to eq("ftp")
    expect(@uri.to_s).to eq(
      "ftp://user:pass@example.com/path/to/resource?query=x#fragment"
    )
    expect(@uri.to_str).to eq(
      "ftp://user:pass@example.com/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct site segment after assignment" do
    @uri.site = "https://newuser:newpass@example.com:443"
    expect(@uri.scheme).to eq("https")
    expect(@uri.authority).to eq("newuser:newpass@example.com:443")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("newpass")
    expect(@uri.userinfo).to eq("newuser:newpass")
    expect(@uri.normalized_userinfo).to eq("newuser:newpass")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(443)
    expect(@uri.inferred_port).to eq(443)
    expect(@uri.to_s).to eq(
      "https://newuser:newpass@example.com:443" +
      "/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct authority segment after assignment" do
    @uri.authority = "newuser:newpass@example.com:80"
    expect(@uri.authority).to eq("newuser:newpass@example.com:80")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("newpass")
    expect(@uri.userinfo).to eq("newuser:newpass")
    expect(@uri.normalized_userinfo).to eq("newuser:newpass")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(80)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq(
      "http://newuser:newpass@example.com:80" +
      "/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct userinfo segment after assignment" do
    @uri.userinfo = "newuser:newpass"
    expect(@uri.userinfo).to eq("newuser:newpass")
    expect(@uri.authority).to eq("newuser:newpass@example.com")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("newpass")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq(
      "http://newuser:newpass@example.com" +
      "/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.authority).to eq("newuser:pass@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.authority).to eq("user:newpass@example.com")
  end

  it "should have the correct host after assignment" do
    @uri.host = "newexample.com"
    expect(@uri.host).to eq("newexample.com")
    expect(@uri.authority).to eq("user:pass@newexample.com")
  end

  it "should have the correct host after assignment" do
    @uri.hostname = "newexample.com"
    expect(@uri.host).to eq("newexample.com")
    expect(@uri.hostname).to eq("newexample.com")
    expect(@uri.authority).to eq("user:pass@newexample.com")
  end

  it "should raise an error if assigning a bogus object to the hostname" do
    expect do
      @uri.hostname = Object.new
    end.to raise_error(TypeError)
  end

  it "should have the correct port after assignment" do
    @uri.port = 8080
    expect(@uri.port).to eq(8080)
    expect(@uri.authority).to eq("user:pass@example.com:8080")
  end

  it "should have the correct origin after assignment" do
    @uri.origin = "http://newexample.com"
    expect(@uri.host).to eq("newexample.com")
    expect(@uri.authority).to eq("newexample.com")
  end

  it "should have the correct path after assignment" do
    @uri.path = "/newpath/to/resource"
    expect(@uri.path).to eq("/newpath/to/resource")
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/newpath/to/resource?query=x#fragment"
    )
  end

  it "should have the correct scheme and authority after nil assignment" do
    @uri.site = nil
    expect(@uri.scheme).to eq(nil)
    expect(@uri.authority).to eq(nil)
    expect(@uri.to_s).to eq("/path/to/resource?query=x#fragment")
  end

  it "should have the correct scheme and authority after assignment" do
    @uri.site = "file://"
    expect(@uri.scheme).to eq("file")
    expect(@uri.authority).to eq("")
    expect(@uri.to_s).to eq("file:///path/to/resource?query=x#fragment")
  end

  it "should have the correct path after nil assignment" do
    @uri.path = nil
    expect(@uri.path).to eq("")
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com?query=x#fragment"
    )
  end

  it "should have the correct query string after assignment" do
    @uri.query = "newquery=x"
    expect(@uri.query).to eq("newquery=x")
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/path/to/resource?newquery=x#fragment"
    )
    @uri.query = nil
    expect(@uri.query).to eq(nil)
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/path/to/resource#fragment"
    )
  end

  it "should have the correct query string after hash assignment" do
    @uri.query_values = {"?uestion mark" => "=sign", "hello" => "g\xC3\xBCnther"}
    expect(@uri.query.split("&")).to include("%3Fuestion%20mark=%3Dsign")
    expect(@uri.query.split("&")).to include("hello=g%C3%BCnther")
    expect(@uri.query_values).to eq({
      "?uestion mark" => "=sign", "hello" => "g\xC3\xBCnther"
    })
  end

  it "should have the correct query string after flag hash assignment" do
    @uri.query_values = {'flag?1' => nil, 'fl=ag2' => nil, 'flag3' => nil}
    expect(@uri.query.split("&")).to include("flag%3F1")
    expect(@uri.query.split("&")).to include("fl%3Dag2")
    expect(@uri.query.split("&")).to include("flag3")
    expect(@uri.query_values(Array).sort).to eq([["fl=ag2"], ["flag3"], ["flag?1"]])
    expect(@uri.query_values(Hash)).to eq({
      'flag?1' => nil, 'fl=ag2' => nil, 'flag3' => nil
    })
  end

  it "should raise an error if query values are set to a bogus type" do
    expect do
      @uri.query_values = "bogus"
    end.to raise_error(TypeError)
  end

  it "should have the correct fragment after assignment" do
    @uri.fragment = "newfragment"
    expect(@uri.fragment).to eq("newfragment")
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/path/to/resource?query=x#newfragment"
    )

    @uri.fragment = nil
    expect(@uri.fragment).to eq(nil)
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/path/to/resource?query=x"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:fragment => "newfragment").to_s).to eq(
      "http://user:pass@example.com/path/to/resource?query=x#newfragment"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:fragment => nil).to_s).to eq(
      "http://user:pass@example.com/path/to/resource?query=x"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:userinfo => "newuser:newpass").to_s).to eq(
      "http://newuser:newpass@example.com/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:userinfo => nil).to_s).to eq(
      "http://example.com/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:path => "newpath").to_s).to eq(
      "http://user:pass@example.com/newpath?query=x#fragment"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:port => "42", :path => "newpath", :query => "").to_s).to eq(
      "http://user:pass@example.com:42/newpath?#fragment"
    )
  end

  it "should have the correct values after a merge" do
    expect(@uri.merge(:authority => "foo:bar@baz:42").to_s).to eq(
      "http://foo:bar@baz:42/path/to/resource?query=x#fragment"
    )
    # Ensure the operation was not destructive
    expect(@uri.to_s).to eq(
      "http://user:pass@example.com/path/to/resource?query=x#fragment"
    )
  end

  it "should have the correct values after a destructive merge" do
    @uri.merge!(:authority => "foo:bar@baz:42")
    # Ensure the operation was destructive
    expect(@uri.to_s).to eq(
      "http://foo:bar@baz:42/path/to/resource?query=x#fragment"
    )
  end

  it "should fail to merge with bogus values" do
    expect do
      @uri.merge(:port => "bogus")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should fail to merge with bogus values" do
    expect do
      @uri.merge(:authority => "bar@baz:bogus")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should fail to merge with bogus parameters" do
    expect do
      @uri.merge(42)
    end.to raise_error(TypeError)
  end

  it "should fail to merge with bogus parameters" do
    expect do
      @uri.merge("http://example.com/")
    end.to raise_error(TypeError)
  end

  it "should fail to merge with both authority and subcomponents" do
    expect do
      @uri.merge(:authority => "foo:bar@baz:42", :port => "42")
    end.to raise_error(ArgumentError)
  end

  it "should fail to merge with both userinfo and subcomponents" do
    expect do
      @uri.merge(:userinfo => "foo:bar", :user => "foo")
    end.to raise_error(ArgumentError)
  end

  it "should be identical to its duplicate" do
    expect(@uri).to eq(@uri.dup)
  end

  it "should have an origin of 'http://example.com'" do
    expect(@uri.origin).to eq('http://example.com')
  end
end

# A relative-path reference can't start with a segment containing a colon,
# because it would be read as a scheme. Such a segment must be preceded by a
# dot-segment (Section 4.2 of RFC 3986).
describe Addressable::URI, "when routing to a segment containing a colon" do
  {
    ["http://example.com/a:b", "http://example.com/a"] => "./a:b",
    ["http://example.com/a:b?q#f", "http://example.com/x"] => "./a:b?q#f",
    ["http://example.com/x/a:b/c", "http://example.com/x/y"] => "./a:b/c",
    ["http://example.com/a:b", "http://example.com/a:c"] => "./a:b",
    ["http://example.com/b:", "http://example.com/a"] => "./b:",
    ["foo:a:b", "foo:c"] => "./a:b",
    ["http://example.com/x/a:b", "http://example.com/x/y/z"] => "../a:b",
    ["http://example.com/a/a:b", "http://example.com/b/c"] => "../a/a:b",
    ["http://example.com/a:b", "http://example.com/"] => "/a:b",
    ["https://example.com/a:b", "http://example.com/a"] =>
      "https://example.com/a:b"
  }.each do |(target, base), route|
    it "should have a route of '#{route}' to '#{target}' from '#{base}'" do
      uri = Addressable::URI.parse(target)
      expect(uri.route_from(base).to_s).to eq(route)
      expect(Addressable::URI.parse(base).route_to(target).to_s).to eq(route)
      expect(Addressable::URI.join(base, uri.route_from(base))).to eq(uri)
    end
  end
end

# A route resolves to its target against the normalized base (Section 5.2 of
# RFC 3986). An empty path keeps the base's query, a path starting with "//"
# would be read as an authority, and without an authority a path can't be
# reached from a base path with a different kind of start.
describe Addressable::URI, "when routing between URIs" do
  {
    ["http://example.com/a/", "http://example.com/a/b"] => "./",
    ["http://example.com/a/", "http://example.com/a/b?x=1"] => "./",
    ["http://example.com/a/?q", "http://example.com/a/b?x=1"] => "./?q",
    ["http://example.com/a/#f", "http://example.com/a/b?q"] => "./#f",
    ["http://example.com/x//", "http://example.com/x//y"] => "./",
    ["http://example.com/", "http://example.com/a"] => "./",
    ["http://example.com/?q", "http://example.com/a/b"] => "../?q",
    ["http://example.com/a/b/", "http://example.com/a/b/c/d"] => "../",
    ["http://example.com/a/b", "http://example.com/a/b#f"] => "b",
    ["http://example.com/a/b?q", "http://example.com/a/b?q#f"] => "?q",
    ["http://example.com/a/b#f", "http://example.com/a/b#g"] => "#f",
    ["http://example.com/a//b", "http://example.com/a/b"] => ".//b",
    ["http://example.com//b", "http://example.com/a"] => ".//b",
    ["http://example.com//b", "http://example.com/"] => ".//b",
    ["http://example.com/a//b/c", "http://example.com/x/y/z"] =>
      "../../a//b/c",
    ["foo://example.com", "foo://example.com/a"] => "foo://example.com",
    ["foo://example.com?q", "foo://example.com/?q"] => "foo://example.com?q",
    ["foo://example.com/", "foo://example.com?q"] => "./",
    ["foo://example.com/a", "foo://example.com"] => "/a",
    ["foo:x", "foo://example.com/a"] => "foo:x",
    ["foo:/x", "foo://example.com/a"] => "foo:/x",
    ["foo:/a", "foo:b"] => "/a",
    ["foo:", "foo:a"] => "./",
    ["foo:", "foo:a/b"] => "foo:",
    ["foo:a", "foo:b/c"] => "foo:a",
    ["foo:b/a", "foo:b/c"] => "a",
    ["foo:a?q", "foo:/b"] => "foo:a?q",
    ["foo:a:b/..", "foo:b"] => "foo:a:b/.."
  }.each do |(target, base), route|
    it "should have a route of '#{route}' to '#{target}' from '#{base}'" do
      uri = Addressable::URI.parse(target)
      expect(uri.route_from(base).to_s).to eq(route)
      expect(Addressable::URI.parse(base).route_to(target).to_s).to eq(route)
      expect(Addressable::URI.parse(base).normalize.join(route)).to eq(uri)
    end
  end

  it "should have routes that resolve to their targets" do
    random = Random.new(623)
    segments = ["a", "b", "", ".", "..", "a:b", "%7E", "x y", "%2E", "%2e%2E"]
    pick = lambda { |values| values[random.rand(values.size)] }
    build = lambda do |scheme, authority|
      path = case random.rand(10)
      when 0 then ""
      when 1 then "/"
      else
        Array.new(random.rand(1..4)) { pick.call(segments) }.join("/")
      end
      path = "/" + path if authority || random.rand(2) == 0
      uri = authority ? "#{scheme}://#{authority}#{path}" : "#{scheme}:#{path}"
      query = pick.call([nil, "", "q", "x=1", "a:b"])
      fragment = pick.call([nil, "", "f"])
      uri += "?#{query}" if query
      uri += "##{fragment}" if fragment
      uri
    end
    authorities = [nil, "example.com", "other.example", "u@example.com:81"]
    wrong = []
    3000.times do
      scheme = pick.call(["http", "foo"])
      authority = pick.call(authorities)
      base = build.call(scheme, authority)
      target = case random.rand(10)
      when 0 then base
      when 1 then build.call(pick.call(["http", "foo"]), pick.call(authorities))
      else build.call(scheme, authority)
      end
      begin
        base = Addressable::URI.parse(base).normalize
        target = Addressable::URI.parse(target).normalize
      rescue Addressable::URI::InvalidURIError
        next
      end
      begin
        route = target.route_from(base)
        resolved = base.join(route)
        unless resolved == target &&
            base.route_to(target).to_s == route.to_s
          wrong << [base.to_s, target.to_s, route.to_s]
        end
      rescue Addressable::URI::InvalidURIError => error
        wrong << [base.to_s, target.to_s, error.message]
      end
    end
    expect(wrong.first(5)).to eq([])
  end
end

# The user name ends at the first colon, and the rest is the password
# (Section 3.2.1 of RFC 3986). An empty user name differs from no user name,
# so its delimiter is kept (Section 6.2.3 of RFC 3986).
describe Addressable::URI, "when assigning userinfo" do
  {
    "alice:one:two" => ["alice", "one:two", "http://alice:one:two@example.com"],
    "alice" => ["alice", nil, "http://alice@example.com"],
    "alice:" => ["alice", "", "http://alice:@example.com"],
    ":secret" => ["", "secret", "http://:secret@example.com"],
    "" => ["", nil, "http://@example.com"],
    "%3A:x:y" => ["%3A", "x:y", "http://%3A:x:y@example.com"]
  }.each do |userinfo, (user, password, uri_string)|
    it "should split '#{userinfo}' at its first colon" do
      uri = Addressable::URI.parse("http://example.com")
      uri.userinfo = userinfo
      expect([uri.user, uri.password]).to eq([user, password])
      expect(uri.userinfo).to eq(userinfo)
      expect(uri.to_s).to eq(uri_string)
    end

    it "should split '#{userinfo}' as parsing and authority= do" do
      uri = Addressable::URI.parse("http://example.com")
      uri.userinfo = userinfo
      parsed = Addressable::URI.parse("http://#{userinfo}@example.com")
      expect([uri.user, uri.password]).to eq([parsed.user, parsed.password])
      uri.authority = "#{userinfo}@example.com"
      expect([uri.user, uri.password]).to eq([parsed.user, parsed.password])
    end
  end

  it "should give back any userinfo it was assigned" do
    random = Random.new(606)
    characters = ["a", "b", ":", "%3A", "~", "!"]
    wrong = []
    1000.times do
      userinfo = Array.new(random.rand(0..6)) do
        characters[random.rand(characters.size)]
      end.join
      uri = Addressable::URI.parse("http://example.com")
      uri.userinfo = userinfo
      parsed = Addressable::URI.parse("http://#{userinfo}@example.com")
      unless uri.userinfo == userinfo &&
          [uri.user, uri.password] == [parsed.user, parsed.password]
        wrong << [userinfo, uri.user, uri.password]
      end
    end
    expect(wrong.first(5)).to eq([])
  end
end

describe Addressable::URI, "when parsed from " +
  "'http://example.com/search?q=Q%26A'" do

  before do
    @uri = Addressable::URI.parse("http://example.com/search?q=Q%26A")
  end

  it "should have a query of 'q=Q%26A'" do
    expect(@uri.query).to eq("q=Q%26A")
  end

  it "should have query_values of {'q' => 'Q&A'}" do
    expect(@uri.query_values).to eq({ 'q' => 'Q&A' })
  end

  it "should normalize to the original uri " +
      "(with the ampersand properly percent-encoded)" do
    expect(@uri.normalize.to_s).to eq("http://example.com/search?q=Q%26A")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?&x=b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?&x=b")
  end

  it "should have a query of '&x=b'" do
    expect(@uri.query).to eq("&x=b")
  end

  it "should have query_values of {'x' => 'b'}" do
    expect(@uri.query_values).to eq({'x' => 'b'})
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q='one;two'&x=1'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q='one;two'&x=1")
  end

  it "should have a query of 'q='one;two'&x=1'" do
    expect(@uri.query).to eq("q='one;two'&x=1")
  end

  it "should have query_values of {\"q\" => \"'one;two'\", \"x\" => \"1\"}" do
    expect(@uri.query_values).to eq({"q" => "'one;two'", "x" => "1"})
  end

  it "should escape the ';' character when normalizing to avoid ambiguity " +
      "with the W3C HTML 4.01 specification" do
    # HTML 4.01 Section B.2.2
    expect(@uri.normalize.query).to eq("q='one%3Btwo'&x=1")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?&&x=b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?&&x=b")
  end

  it "should have a query of '&&x=b'" do
    expect(@uri.query).to eq("&&x=b")
  end

  it "should have query_values of {'x' => 'b'}" do
    expect(@uri.query_values).to eq({'x' => 'b'})
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q=a&&x=b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q=a&&x=b")
  end

  it "should have a query of 'q=a&&x=b'" do
    expect(@uri.query).to eq("q=a&&x=b")
  end

  it "should have query_values of {'q' => 'a, 'x' => 'b'}" do
    expect(@uri.query_values).to eq({'q' => 'a', 'x' => 'b'})
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q&&x=b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q&&x=b")
  end

  it "should have a query of 'q&&x=b'" do
    expect(@uri.query).to eq("q&&x=b")
  end

  it "should have query_values of {'q' => true, 'x' => 'b'}" do
    expect(@uri.query_values).to eq({'q' => nil, 'x' => 'b'})
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q=a+b'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q=a+b")
  end

  it "should have a query of 'q=a+b'" do
    expect(@uri.query).to eq("q=a+b")
  end

  it "should have query_values of {'q' => 'a b'}" do
    expect(@uri.query_values).to eq({'q' => 'a b'})
  end

  it "should have a normalized query of 'q=a+b'" do
    expect(@uri.normalized_query).to eq("q=a+b")
  end
end

describe Addressable::URI, "when parsed from 'https://example.com/?q=a+b'" do
  before do
    @uri = Addressable::URI.parse("https://example.com/?q=a+b")
  end

  it "should have query_values of {'q' => 'a b'}" do
    expect(@uri.query_values).to eq("q" => "a b")
  end
end

describe Addressable::URI, "when parsed from 'example.com?q=a+b'" do
  before do
    @uri = Addressable::URI.parse("example.com?q=a+b")
  end

  it "should have query_values of {'q' => 'a b'}" do
    expect(@uri.query_values).to eq("q" => "a b")
  end
end

describe Addressable::URI, "when parsed from 'mailto:?q=a+b'" do
  before do
    @uri = Addressable::URI.parse("mailto:?q=a+b")
  end

  it "should have query_values of {'q' => 'a+b'}" do
    expect(@uri.query_values).to eq("q" => "a+b")
  end
end

# In a form-encoded query, "+" is a space in names as well as values, and
# "%2B" is a plus (Section 5.1 of the WHATWG URL Standard).
describe Addressable::URI, "when reading form-encoded query names" do
  {
    "http://example.com/?a+b=c+d" => [["a b", "c d"]],
    "https://example.com/?a+b=c+d" => [["a b", "c d"]],
    "/path?a+b=c+d" => [["a b", "c d"]],
    "HTTP://example.com/?a+b=c+d" => [["a b", "c d"]],
    "HttpS://example.com/?a+b=c+d" => [["a b", "c d"]],
    "http://example.com/?a%2Bb=c%2Bd" => [["a+b", "c+d"]],
    "http://example.com/?a+%2B+b=1&+" => [["a + b", "1"], [" "]],
    "mailto:?a+b=c+d" => [["a+b", "c+d"]],
    "ftp://example.com/?a+b=c+d" => [["a+b", "c+d"]]
  }.each do |uri, values|
    it "should have query_values of #{values.inspect} for '#{uri}'" do
      expect(Addressable::URI.parse(uri).query_values(Array)).to eq(values)
    end
  end

  it "should give back any query_values it was assigned" do
    random = Random.new(607)
    characters = ["a", "+", " ", "%", "=", "&", "%2B", "\u00E9", "~"]
    starts = ["http://example.com/", "HTTP://example.com/", "/path",
      "mailto:a@example.com", "ftp://example.com/"]
    text = lambda do |range|
      Array.new(random.rand(range)) do
        characters[random.rand(characters.size)]
      end.join
    end
    wrong = []
    1000.times do
      values = {}
      random.rand(1..3).times { values[text.call(1..4)] = text.call(0..4) }
      uri = Addressable::URI.parse(starts[random.rand(starts.size)])
      uri.query_values = values
      wrong << [uri.to_s, values] unless uri.query_values == values
    end
    expect(wrong.first(5)).to eq([])
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q=a%2bb'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q=a%2bb")
  end

  it "should have a query of 'q=a+b'" do
    expect(@uri.query).to eq("q=a%2bb")
  end

  it "should have query_values of {'q' => 'a+b'}" do
    expect(@uri.query_values).to eq({'q' => 'a+b'})
  end

  it "should have a normalized query of 'q=a%2Bb'" do
    expect(@uri.normalized_query).to eq("q=a%2Bb")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?v=%7E&w=%&x=%25&y=%2B&z=C%CC%A7'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?v=%7E&w=%&x=%25&y=%2B&z=C%CC%A7")
  end

  it "should have a normalized query of 'v=~&w=%25&x=%25&y=%2B&z=%C3%87'" do
    expect(@uri.normalized_query).to eq("v=~&w=%25&x=%25&y=%2B&z=%C3%87")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?v=%7E&w=%&x=%25&y=+&z=C%CC%A7'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?v=%7E&w=%&x=%25&y=+&z=C%CC%A7")
  end

  it "should have a normalized query of 'v=~&w=%25&x=%25&y=+&z=%C3%87'" do
    expect(@uri.normalized_query).to eq("v=~&w=%25&x=%25&y=+&z=%C3%87")
  end
end

describe Addressable::URI, "when parsed from 'http://example/?b=1&a=2&c=3'" do
  before do
    @uri = Addressable::URI.parse("http://example/?b=1&a=2&c=3")
  end

  it "should have a sorted normalized query of 'a=2&b=1&c=3'" do
    expect(@uri.normalized_query(:sorted)).to eq("a=2&b=1&c=3")
  end
end

describe Addressable::URI, "when parsed from 'http://example/?&a&&c&'" do
  before do
    @uri = Addressable::URI.parse("http://example/?&a&&c&")
  end

  it "should have a compacted normalized query of 'a&c'" do
    expect(@uri.normalized_query(:compacted)).to eq("a&c")
  end
end

describe Addressable::URI, "when parsed from 'http://example.com/?a=1&a=1'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?a=1&a=1")
  end

  it "should have a compacted normalized query of 'a=1'" do
    expect(@uri.normalized_query(:compacted)).to eq("a=1")
  end
end

describe Addressable::URI, "when parsed from 'http://example.com/?a=1&a=2'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?a=1&a=2")
  end

  it "should have a compacted normalized query of 'a=1&a=2'" do
    expect(@uri.normalized_query(:compacted)).to eq("a=1&a=2")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/sound%2bvision'" do
  before do
    @uri = Addressable::URI.parse("http://example.com/sound%2bvision")
  end

  it "should have a normalized path of '/sound+vision'" do
    expect(@uri.normalized_path).to eq('/sound+vision')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/?q='" do
  before do
    @uri = Addressable::URI.parse("http://example.com/?q=")
  end

  it "should have a query of 'q='" do
    expect(@uri.query).to eq("q=")
  end

  it "should have query_values of {'q' => ''}" do
    expect(@uri.query_values).to eq({'q' => ''})
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://user@example.com'" do
  before do
    @uri = Addressable::URI.parse("http://user@example.com")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a username of 'user'" do
    expect(@uri.user).to eq("user")
  end

  it "should have no password" do
    expect(@uri.password).to eq(nil)
  end

  it "should have a userinfo of 'user'" do
    expect(@uri.userinfo).to eq("user")
  end

  it "should have a normalized userinfo of 'user'" do
    expect(@uri.normalized_userinfo).to eq("user")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have default_port 80" do
    expect(@uri.default_port).to eq(80)
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq(nil)
    expect(@uri.to_s).to eq("http://newuser@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.to_s).to eq("http://user:newpass@example.com")
  end

  it "should have the correct userinfo segment after assignment" do
    @uri.userinfo = "newuser:newpass"
    expect(@uri.userinfo).to eq("newuser:newpass")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("newpass")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://newuser:newpass@example.com")
  end

  it "should have the correct userinfo segment after nil assignment" do
    @uri.userinfo = nil
    expect(@uri.userinfo).to eq(nil)
    expect(@uri.user).to eq(nil)
    expect(@uri.password).to eq(nil)
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://example.com")
  end

  it "should have the correct authority segment after assignment" do
    @uri.authority = "newuser@example.com"
    expect(@uri.authority).to eq("newuser@example.com")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq(nil)
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://newuser@example.com")
  end

  it "should raise an error after nil assignment of authority segment" do
    expect do
      # This would create an invalid URI
      @uri.authority = nil
    end.to raise_error(Addressable::URI::InvalidURIError)
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://user:@example.com'" do
  before do
    @uri = Addressable::URI.parse("http://user:@example.com")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a username of 'user'" do
    expect(@uri.user).to eq("user")
  end

  it "should have a password of ''" do
    expect(@uri.password).to eq("")
  end

  it "should have a normalized userinfo of 'user:'" do
    expect(@uri.normalized_userinfo).to eq("user:")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("")
    expect(@uri.to_s).to eq("http://newuser:@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.to_s).to eq("http://user:newpass@example.com")
  end

  it "should have the correct authority segment after assignment" do
    @uri.authority = "newuser:@example.com"
    expect(@uri.authority).to eq("newuser:@example.com")
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://newuser:@example.com")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://:pass@example.com'" do
  before do
    @uri = Addressable::URI.parse("http://:pass@example.com")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a username of ''" do
    expect(@uri.user).to eq("")
  end

  it "should have a password of 'pass'" do
    expect(@uri.password).to eq("pass")
  end

  it "should have a userinfo of ':pass'" do
    expect(@uri.userinfo).to eq(":pass")
  end

  it "should have a normalized userinfo of ':pass'" do
    expect(@uri.normalized_userinfo).to eq(":pass")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("pass")
    expect(@uri.to_s).to eq("http://newuser:pass@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.user).to eq("")
    expect(@uri.to_s).to eq("http://:newpass@example.com")
  end

  it "should have the correct authority segment after assignment" do
    @uri.authority = ":newpass@example.com"
    expect(@uri.authority).to eq(":newpass@example.com")
    expect(@uri.user).to eq("")
    expect(@uri.password).to eq("newpass")
    expect(@uri.host).to eq("example.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://:newpass@example.com")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://:@example.com'" do
  before do
    @uri = Addressable::URI.parse("http://:@example.com")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a username of ''" do
    expect(@uri.user).to eq("")
  end

  it "should have a password of ''" do
    expect(@uri.password).to eq("")
  end

  it "should have a normalized userinfo of nil" do
    expect(@uri.normalized_userinfo).to eq(nil)
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have the correct username after assignment" do
    @uri.user = "newuser"
    expect(@uri.user).to eq("newuser")
    expect(@uri.password).to eq("")
    expect(@uri.to_s).to eq("http://newuser:@example.com")
  end

  it "should have the correct password after assignment" do
    @uri.password = "newpass"
    expect(@uri.password).to eq("newpass")
    expect(@uri.user).to eq("")
    expect(@uri.to_s).to eq("http://:newpass@example.com")
  end

  it "should have the correct authority segment after assignment" do
    @uri.authority = ":@newexample.com"
    expect(@uri.authority).to eq(":@newexample.com")
    expect(@uri.user).to eq("")
    expect(@uri.password).to eq("")
    expect(@uri.host).to eq("newexample.com")
    expect(@uri.port).to eq(nil)
    expect(@uri.inferred_port).to eq(80)
    expect(@uri.to_s).to eq("http://:@newexample.com")
  end
end

describe Addressable::URI, "when parsed from " +
    "'#example'" do
  before do
    @uri = Addressable::URI.parse("#example")
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "should have a host of nil" do
    expect(@uri.host).to eq(nil)
  end

  it "should have a site of nil" do
    expect(@uri.site).to eq(nil)
  end

  it "should have a normalized_site of nil" do
    expect(@uri.normalized_site).to eq(nil)
  end

  it "should have a path of ''" do
    expect(@uri.path).to eq("")
  end

  it "should have a query string of nil" do
    expect(@uri.query).to eq(nil)
  end

  it "should have a fragment of 'example'" do
    expect(@uri.fragment).to eq("example")
  end
end

describe Addressable::URI, "when parsed from " +
    "the network-path reference '//example.com/'" do
  before do
    @uri = Addressable::URI.parse("//example.com/")
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should have a path of '/'" do
    expect(@uri.path).to eq("/")
  end

  it "should raise an error if routing is attempted" do
    expect do
      @uri.route_to("http://example.com/")
    end.to raise_error(ArgumentError, /\/\/example.com\//)
    expect do
      @uri.route_from("http://example.com/")
    end.to raise_error(ArgumentError, /\/\/example.com\//)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from " +
    "'feed://http://example.com/'" do
  before do
    @uri = Addressable::URI.parse("feed://http://example.com/")
  end

  it "should have a host of 'http'" do
    expect(@uri.host).to eq("http")
  end

  it "should have a path of '//example.com/'" do
    expect(@uri.path).to eq("//example.com/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'feed:http://example.com/'" do
  before do
    @uri = Addressable::URI.parse("feed:http://example.com/")
  end

  it "should have a path of 'http://example.com/'" do
    expect(@uri.path).to eq("http://example.com/")
  end

  it "should normalize to 'http://example.com/'" do
    expect(@uri.normalize.to_s).to eq("http://example.com/")
    expect(@uri.normalize!.to_s).to eq("http://example.com/")
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from " +
    "'example://a/b/c/%7Bfoo%7D'" do
  before do
    @uri = Addressable::URI.parse("example://a/b/c/%7Bfoo%7D")
  end

  # Section 6.2.2 of RFC 3986
  it "should be equivalent to eXAMPLE://a/./b/../b/%63/%7bfoo%7d" do
    expect(@uri).to eq(
      Addressable::URI.parse("eXAMPLE://a/./b/../b/%63/%7bfoo%7d")
    )
  end

  it "should have an origin of 'example://a'" do
    expect(@uri.origin).to eq('example://a')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://example.com/indirect/path/./to/../resource/'" do
  before do
    @uri = Addressable::URI.parse(
      "http://example.com/indirect/path/./to/../resource/")
  end

  it "should use the 'http' scheme" do
    expect(@uri.scheme).to eq("http")
  end

  it "should have a host of 'example.com'" do
    expect(@uri.host).to eq("example.com")
  end

  it "should use port 80" do
    expect(@uri.inferred_port).to eq(80)
  end

  it "should have a path of '/indirect/path/./to/../resource/'" do
    expect(@uri.path).to eq("/indirect/path/./to/../resource/")
  end

  # Section 6.2.2.3 of RFC 3986
  it "should have a normalized path of '/indirect/path/resource/'" do
    expect(@uri.normalize.path).to eq("/indirect/path/resource/")
    expect(@uri.normalize!.path).to eq("/indirect/path/resource/")
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://under_score.example.com/'" do
  it "should not cause an error" do
    expect do
      Addressable::URI.parse("http://under_score.example.com/")
    end.not_to raise_error
  end
end

describe Addressable::URI, "when parsed from " +
    "'./this:that'" do
  before do
    @uri = Addressable::URI.parse("./this:that")
  end

  it "should be considered relative" do
    expect(@uri).to be_relative
  end

  it "should have no scheme" do
    expect(@uri.scheme).to eq(nil)
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from " +
    "'this:that'" do
  before do
    @uri = Addressable::URI.parse("this:that")
  end

  it "should be considered absolute" do
    expect(@uri).to be_absolute
  end

  it "should have a scheme of 'this'" do
    expect(@uri.scheme).to eq("this")
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from '?'" do
  before do
    @uri = Addressable::URI.parse("?")
  end

  it "should normalize to ''" do
    expect(@uri.normalize.to_s).to eq("")
  end

  it "should have the correct return type" do
    expect(@uri.query_values).to eq({})
    expect(@uri.query_values(Hash)).to eq({})
    expect(@uri.query_values(Array)).to eq([])
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from '?one=1&two=2&three=3'" do
  before do
    @uri = Addressable::URI.parse("?one=1&two=2&three=3")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({"one" => "1", "two" => "2", "three" => "3"})
  end

  it "should raise an error for invalid return type values" do
    expect do
      @uri.query_values(Integer)
    end.to raise_error(ArgumentError)
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one", "1"], ["two", "2"], ["three", "3"]
    ])
  end

  it "should have a 'null' origin" do
    expect(@uri.origin).to eq('null')
  end
end

describe Addressable::URI, "when parsed from '?one=1=uno&two=2=dos'" do
  before do
    @uri = Addressable::URI.parse("?one=1=uno&two=2=dos")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({"one" => "1=uno", "two" => "2=dos"})
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one", "1=uno"], ["two", "2=dos"]
    ])
  end
end

describe Addressable::URI, "when parsed from '?one[two][three]=four'" do
  before do
    @uri = Addressable::URI.parse("?one[two][three]=four")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({"one[two][three]" => "four"})
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one[two][three]", "four"]
    ])
  end
end

describe Addressable::URI, "when parsed from '?one.two.three=four'" do
  before do
    @uri = Addressable::URI.parse("?one.two.three=four")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one.two.three" => "four"
    })
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one.two.three", "four"]
    ])
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one[two][three]=four&one[two][five]=six'" do
  before do
    @uri = Addressable::URI.parse("?one[two][three]=four&one[two][five]=six")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one[two][three]" => "four", "one[two][five]" => "six"
    })
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one[two][three]", "four"], ["one[two][five]", "six"]
    ])
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one.two.three=four&one.two.five=six'" do
  before do
    @uri = Addressable::URI.parse("?one.two.three=four&one.two.five=six")
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one.two.three" => "four", "one.two.five" => "six"
    })
  end

  it "should have the correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one.two.three", "four"], ["one.two.five", "six"]
    ])
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one=two&one=three'" do
  before do
    @uri = Addressable::URI.parse(
      "?one=two&one=three&one=four"
    )
  end

  it "should have correct array query values" do
    expect(@uri.query_values(Array)).to eq(
      [['one', 'two'], ['one', 'three'], ['one', 'four']]
    )
  end

  it "should have correct hash query values" do
    skip("This is probably more desirable behavior.")
    expect(@uri.query_values(Hash)).to eq(
      {'one' => ['two', 'three', 'four']}
      )
  end

  it "should handle assignment with keys of mixed type" do
    @uri.query_values = @uri.query_values(Hash).merge({:one => 'three'})
    expect(@uri.query_values(Hash)).to eq({'one' => 'three'})
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one[two][three][]=four&one[two][three][]=five'" do
  before do
    @uri = Addressable::URI.parse(
      "?one[two][three][]=four&one[two][three][]=five"
    )
  end

  it "should have correct query values" do
    expect(@uri.query_values(Hash)).to eq({"one[two][three][]" => "five"})
  end

  it "should have correct array query values" do
    expect(@uri.query_values(Array)).to eq([
      ["one[two][three][]", "four"], ["one[two][three][]", "five"]
    ])
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one[two][three][0]=four&one[two][three][1]=five'" do
  before do
    @uri = Addressable::URI.parse(
      "?one[two][three][0]=four&one[two][three][1]=five"
    )
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one[two][three][0]" => "four", "one[two][three][1]" => "five"
    })
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one[two][three][1]=four&one[two][three][0]=five'" do
  before do
    @uri = Addressable::URI.parse(
      "?one[two][three][1]=four&one[two][three][0]=five"
    )
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one[two][three][1]" => "four", "one[two][three][0]" => "five"
    })
  end
end

describe Addressable::URI, "when parsed from " +
    "'?one[two][three][2]=four&one[two][three][1]=five'" do
  before do
    @uri = Addressable::URI.parse(
      "?one[two][three][2]=four&one[two][three][1]=five"
    )
  end

  it "should have the correct query values" do
    expect(@uri.query_values).to eq({
      "one[two][three][2]" => "four", "one[two][three][1]" => "five"
    })
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.詹姆斯.com/'" do
  before do
    @uri = Addressable::URI.parse("http://www.詹姆斯.com/")
  end

  it "should be equivalent to 'http://www.xn--8ws00zhy3a.com/'" do
    expect(@uri).to eq(
      Addressable::URI.parse("http://www.xn--8ws00zhy3a.com/")
    )
  end

  it "should not have domain name encoded during normalization" do
    expect(Addressable::URI.normalized_encode(@uri.to_s)).to eq(
      "http://www.詹姆斯.com/"
    )
  end

  it "should have an origin of 'http://www.xn--8ws00zhy3a.com'" do
    expect(@uri.origin).to eq('http://www.xn--8ws00zhy3a.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.詹姆斯.com/ some spaces /'" do
  before do
    @uri = Addressable::URI.parse("http://www.詹姆斯.com/ some spaces /")
  end

  it "should be equivalent to " +
      "'http://www.xn--8ws00zhy3a.com/%20some%20spaces%20/'" do
    expect(@uri).to eq(
      Addressable::URI.parse(
        "http://www.xn--8ws00zhy3a.com/%20some%20spaces%20/")
    )
  end

  it "should not have domain name encoded during normalization" do
    expect(Addressable::URI.normalized_encode(@uri.to_s)).to eq(
      "http://www.詹姆斯.com/%20some%20spaces%20/"
    )
  end

  it "should have an origin of 'http://www.xn--8ws00zhy3a.com'" do
    expect(@uri.origin).to eq('http://www.xn--8ws00zhy3a.com')
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.xn--8ws00zhy3a.com/'" do
  before do
    @uri = Addressable::URI.parse("http://www.xn--8ws00zhy3a.com/")
  end

  it "should be displayed as http://www.詹姆斯.com/" do
    expect(@uri.display_uri.to_s).to eq("http://www.詹姆斯.com/")
  end

  it "should properly force the encoding" do
    display_string = @uri.display_uri.to_str
    expect(display_string).to eq("http://www.詹姆斯.com/")
    if display_string.respond_to?(:encoding)
      expect(display_string.encoding.to_s).to eq(Encoding::UTF_8.to_s)
    end
  end

  it "should have an origin of 'http://www.xn--8ws00zhy3a.com'" do
    expect(@uri.origin).to eq('http://www.xn--8ws00zhy3a.com')
  end
end

describe Addressable::URI, "when parsed from invalid IDNA hostname " +
    "'http://xn---3a.com/'" do
  before do
    @uri = Addressable::URI.parse("http://xn---3a.com/")
  end

  begin
    require "addressable/idna/libidn2"
    context "with libidn2" do
      use_idna_backend Addressable::IDNA::Libidn2

      context "when strict_mode is true" do
        before { Addressable::IDNA.strict_mode = true }
        after { Addressable::IDNA.strict_mode = false }

        it "display_uri should raise a wrapped InvalidURL error" do
          expect { @uri.display_uri.to_s
          }.to raise_error(Addressable::URI::InvalidURIError, /invalid punycode/) { |e|
            expect(e.cause).to be_a(Addressable::IDNA::Error)
          }
        end

        it "normalized_host should raise a wrapped InvalidURL error" do
          expect { @uri.normalized_host
          }.to raise_error(Addressable::URI::InvalidURIError, /invalid punycode/) { |e|
            expect(e.cause).to be_a(Addressable::IDNA::Error)
          }
        end
      end

      it "display_uri should be kept as http://xn---3a.com/" do
        expect(@uri.display_uri.to_s).to eq("http://xn---3a.com/")
      end

      it "normalized_host should be kept as http://xn---3a.com/" do
        expect(@uri.normalized_host).to eq("xn---3a.com")
      end
    end
  rescue LoadError => error
    raise error if ENV["CI"] && TestHelper.native_supported?
    warn('Could not load native libidn2 implementation.')
  end

  begin
    require "addressable/idna/libidn1"
    context "with libidn1" do
      use_idna_backend Addressable::IDNA::Libidn1

      context "when strict_mode is true" do
        before { Addressable::IDNA.strict_mode = true }
        after { Addressable::IDNA.strict_mode = false }

        # libidn1 silently falls back in this case
        it "display_uri should be kept as http://xn---3a.com/" do
          expect(@uri.display_uri.to_s).to eq("http://xn---3a.com/")
        end

        it "normalized_host should be kept as http://xn---3a.com/" do
          expect(@uri.normalized_host).to eq("xn---3a.com")
        end
      end

      it "display_uri should be kept as http://xn---3a.com/" do
        expect(@uri.display_uri.to_s).to eq("http://xn---3a.com/")
      end

      it "normalized_host should be kept as http://xn---3a.com/" do
        expect(@uri.normalized_host).to eq("xn---3a.com")
      end
    end
  rescue LoadError => error
    raise error if ENV["CI"] && TestHelper.native_supported?
    warn('Could not load native libidn2 implementation.')
  end

  require "addressable/idna/pure"
  context "with pure-ruby IDNA implementation" do
    use_idna_backend Addressable::IDNA::Pure

    context "when strict_mode is true" do
      before { Addressable::IDNA.strict_mode = true }
      after { Addressable::IDNA.strict_mode = false }

      # libidn1 silently falls back in this case
      it "display_uri should be kept as http://xn---3a.com/" do
        pending "incorrect result"
        expect { @uri.display_uri.to_s
        }.to raise_error(Addressable::URI::InvalidURIError, /invalid punycode/) { |e|
          expect(e.cause).to be_a(Addressable::IDNA::Error)
        }
      end

      it "normalized_host should be kept as http://xn---3a.com/" do
        pending "incorrect result"
        expect { @uri.normalized_host
        }.to raise_error(Addressable::URI::InvalidURIError, /invalid punycode/) { |e|
          expect(e.cause).to be_a(Addressable::IDNA::Error)
        }
      end
    end

    it "display_uri should be kept as http://xn---3a.com/" do
      expect(@uri.display_uri.to_s).to eq("http://xn---3a.com/")
    end

    it "normalized_host should be kept as http://xn---3a.com/" do
      expect(@uri.normalized_host).to eq("xn---3a.com")
    end
  end
end

describe Addressable::URI, "when displaying a host with an invalid A-label" do
  [
    "https://xn--google-.example.org/cb",
    "https://www.xn--munchen-gie.de/"
  ].each do |input|
    it "should display '#{input}' with its normalized host" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
      expect(uri.display_uri.to_s).to eq(input)
    end
  end
end

describe Addressable::URI, "when displaying a host with a label that " +
    "decodes to characters that change how it displays" do
  [
    "http://xn--abcmoc-dm0c.com/",
    "https://www.xn--mnchen-3ya1545d.de/",
    "https://www.xn--mnchen-3ya3274d.de/"
  ].each do |input|
    it "should display '#{input}' with its normalized host" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
      expect(uri.display_uri.to_s).to eq(input)
    end
  end
end

describe Addressable::URI, "when displaying a host with a label that " +
    "decodes to a label separator" do
  [
    "https://xn--paypalcom-bk3h.attacker.example/",
    "https://xn--paypalcom-b854c.attacker.example/",
    "https://xn--paypalcom-0w64c.attacker.example/",
    "https://www.xn--r6j.example/"
  ].each do |input|
    it "should display '#{input}' with its normalized host" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
      expect(uri.display_uri.to_s).to eq(input)
    end
  end
end

describe Addressable::URI, "when displaying a host with a label that " +
    "mixes left-to-right and right-to-left characters" do
  [
    "https://xn--paypalcom-gvn.attacker.example/",
    "https://xn--paypal-g1h.attacker.example/"
  ].each do |input|
    it "should display '#{input}' with its normalized host" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
      expect(uri.display_uri.to_s).to eq(input)
    end
  end
end

describe Addressable::URI, "when displaying a host with a label that " +
    "decodes to ASCII other than letters, digits and hyphens" do
  # Each label is "mün<character>chen". A label with a pct-encoded
  # character was displayed as a different label, such as "mn%ã3Fchen" for
  # "mün?chen", since the pct-encoded form was decoded from Punycode.
  {
    "http://xn--mn,chen-n2a.example/" => "http://xn--mn,chen-n2a.example/",
    "http://xn--mn_chen-n2a.example/" => "http://xn--mn_chen-n2a.example/",
    "http://xn--mn%5Dchen-n2a.example/" =>
      "http://xn--mn%5Dchen-n2a.example/",
    "http://xn--mn%3Fchen-n2a.example/" =>
      "http://xn--mn%3Fchen-n2a.example/",
    "http://xn--mn%40chen-n2a.example/" =>
      "http://xn--mn%40chen-n2a.example/",
    "http://mün%3Fchen.example/" => "http://xn--mn%3Fchen-n2a.example/"
  }.each do |input, displayed|
    it "should display '#{input}' with its normalized host" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
      expect(uri.display_uri.to_s).to eq(displayed)
    end
  end
end

describe Addressable::URI, "when displaying a URI without a host" do
  # Each of these raised InvalidURIError, because display_uri gave the URI
  # an empty host.
  [
    "abc",
    "a/b?q#f",
    "mailto:user@example.com",
    "urn:isbn:0451450523",
    "news:comp.lang.ruby"
  ].each do |input|
    it "should display '#{input}' as its normalized form" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.to_s).to eq(uri.normalize.to_s)
      expect(uri.display_uri.host).to eq(nil)
    end
  end

  # Each of these was displayed with an empty authority ("//") that the URI
  # does not have.
  [
    "/path/to",
    "?q",
    "#f",
    ""
  ].each do |input|
    it "should display '#{input}' without adding an authority" do
      uri = Addressable::URI.parse(input)
      expect(uri.display_uri.to_s).to eq(uri.normalize.to_s)
      expect(uri.display_uri.host).to eq(nil)
    end
  end

  it "should keep an empty host" do
    uri = Addressable::URI.parse("file:///etc/hosts")
    expect(uri.display_uri.to_s).to eq("file:///etc/hosts")
    expect(uri.display_uri.host).to eq("")
  end

  it "should not change the URI being displayed" do
    uri = Addressable::URI.parse("mailto:user@example.com")
    uri.display_uri
    expect(uri.to_s).to eq("mailto:user@example.com")
    expect(uri.host).to eq(nil)
  end
end

describe Addressable::URI, "when parsed with a host label that can't be " +
    "decoded from Punycode" do
  [
    "xn--" + ("a" * 600),
    "xn--" + ("9" * 20),
    "xn--99999999999a"
  ].each do |label|
    it "should display the label unchanged for '#{label[0, 24]}'" do
      uri = Addressable::URI.parse("http://www.#{label}.com/path")
      expect(uri.display_uri.to_s).to eq("http://www.#{label}.com/path")
    end
  end
end

describe Addressable::URI, "when parsed with a host with an encoded NUL" do
  {
    "http://internal.example%00x/" => "http://internal.example%00x/",
    "http://internal.example%00/" => "http://internal.example%00/",
    "http://%00internal.example/" => "http://%00internal.example/",
    "http://café%00x.example/" => "http://caf%C3%A9%00x.example/",
    "http://xn--caf-dma%00x.example/" => "http://xn--caf-dma%00x.example/"
  }.each do |input, normalized|
    it "should keep the NUL and what follows it in '#{input}'" do
      uri = Addressable::URI.parse(input)
      expect(uri.normalize.to_s).to eq(normalized)
      expect(uri.display_uri.host).to eq(uri.normalized_host)
    end
  end

  it "should not equal the URI with the host before the NUL" do
    expect(Addressable::URI.parse("http://internal.example%00x/")).not_to eq(
      Addressable::URI.parse("http://internal.example/")
    )
    expect(Addressable::URI.parse("http://internal.example%00x/")).not_to eql(
      Addressable::URI.parse("http://internal.example/")
    )
  end
end

describe Addressable::URI, "when parsed from " +
    "'http://www.詹姆斯.com/atomtests/iri/詹.html'" do
  before do
    @uri = Addressable::URI.parse("http://www.詹姆斯.com/atomtests/iri/詹.html")
  end

  it "should normalize to " +
      "http://www.xn--8ws00zhy3a.com/atomtests/iri/%E8%A9%B9.html" do
    expect(@uri.normalize.to_s).to eq(
      "http://www.xn--8ws00zhy3a.com/atomtests/iri/%E8%A9%B9.html"
    )
    expect(@uri.normalize!.to_s).to eq(
      "http://www.xn--8ws00zhy3a.com/atomtests/iri/%E8%A9%B9.html"
    )
  end
end

describe Addressable::URI, "when parsed from a percent-encoded IRI" do
  before do
    @uri = Addressable::URI.parse(
      "http://www.%E3%81%BB%E3%82%93%E3%81%A8%E3%81%86%E3%81%AB%E3%81%AA" +
      "%E3%81%8C%E3%81%84%E3%82%8F%E3%81%91%E3%81%AE%E3%82%8F%E3%81%8B%E3" +
      "%82%89%E3%81%AA%E3%81%84%E3%81%A9%E3%82%81%E3%81%84%E3%82%93%E3%82" +
      "%81%E3%81%84%E3%81%AE%E3%82%89%E3%81%B9%E3%82%8B%E3%81%BE%E3%81%A0" +
      "%E3%81%AA%E3%81%8C%E3%81%8F%E3%81%97%E3%81%AA%E3%81%84%E3%81%A8%E3" +
      "%81%9F%E3%82%8A%E3%81%AA%E3%81%84.w3.mag.keio.ac.jp"
    )
  end

  it "should normalize to something sane" do
    expect(@uri.normalize.to_s).to eq(
      "http://www.xn--n8jaaaaai5bhf7as8fsfk3jnknefdde3f" +
      "g11amb5gzdb4wi9bya3kc6lra.w3.mag.keio.ac.jp/"
    )
    expect(@uri.normalize!.to_s).to eq(
      "http://www.xn--n8jaaaaai5bhf7as8fsfk3jnknefdde3f" +
      "g11amb5gzdb4wi9bya3kc6lra.w3.mag.keio.ac.jp/"
    )
  end

  it "should have the correct origin" do
    expect(@uri.origin).to eq(
      "http://www.xn--n8jaaaaai5bhf7as8fsfk3jnknefdde3f" +
      "g11amb5gzdb4wi9bya3kc6lra.w3.mag.keio.ac.jp"
    )
  end
end

describe Addressable::URI, "with a base uri of 'http://a/b/c/d;p?q'" do
  before do
    @uri = Addressable::URI.parse("http://a/b/c/d;p?q")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g:h' should resolve to g:h" do
    expect((@uri + "g:h").to_s).to eq("g:h")
    expect(Addressable::URI.join(@uri, "g:h").to_s).to eq("g:h")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g' should resolve to http://a/b/c/g" do
    expect((@uri + "g").to_s).to eq("http://a/b/c/g")
    expect(Addressable::URI.join(@uri.to_s, "g").to_s).to eq("http://a/b/c/g")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with './g' should resolve to http://a/b/c/g" do
    expect((@uri + "./g").to_s).to eq("http://a/b/c/g")
    expect(Addressable::URI.join(@uri.to_s, "./g").to_s).to eq("http://a/b/c/g")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g/' should resolve to http://a/b/c/g/" do
    expect((@uri + "g/").to_s).to eq("http://a/b/c/g/")
    expect(Addressable::URI.join(@uri.to_s, "g/").to_s).to eq("http://a/b/c/g/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '/g' should resolve to http://a/g" do
    expect((@uri + "/g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "/g").to_s).to eq("http://a/g")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '//g' should resolve to http://g" do
    expect((@uri + "//g").to_s).to eq("http://g")
    expect(Addressable::URI.join(@uri.to_s, "//g").to_s).to eq("http://g")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '?y' should resolve to http://a/b/c/d;p?y" do
    expect((@uri + "?y").to_s).to eq("http://a/b/c/d;p?y")
    expect(Addressable::URI.join(@uri.to_s, "?y").to_s).to eq("http://a/b/c/d;p?y")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g?y' should resolve to http://a/b/c/g?y" do
    expect((@uri + "g?y").to_s).to eq("http://a/b/c/g?y")
    expect(Addressable::URI.join(@uri.to_s, "g?y").to_s).to eq("http://a/b/c/g?y")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '#s' should resolve to http://a/b/c/d;p?q#s" do
    expect((@uri + "#s").to_s).to eq("http://a/b/c/d;p?q#s")
    expect(Addressable::URI.join(@uri.to_s, "#s").to_s).to eq(
      "http://a/b/c/d;p?q#s"
    )
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g#s' should resolve to http://a/b/c/g#s" do
    expect((@uri + "g#s").to_s).to eq("http://a/b/c/g#s")
    expect(Addressable::URI.join(@uri.to_s, "g#s").to_s).to eq("http://a/b/c/g#s")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g?y#s' should resolve to http://a/b/c/g?y#s" do
    expect((@uri + "g?y#s").to_s).to eq("http://a/b/c/g?y#s")
    expect(Addressable::URI.join(
      @uri.to_s, "g?y#s").to_s).to eq("http://a/b/c/g?y#s")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with ';x' should resolve to http://a/b/c/;x" do
    expect((@uri + ";x").to_s).to eq("http://a/b/c/;x")
    expect(Addressable::URI.join(@uri.to_s, ";x").to_s).to eq("http://a/b/c/;x")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g;x' should resolve to http://a/b/c/g;x" do
    expect((@uri + "g;x").to_s).to eq("http://a/b/c/g;x")
    expect(Addressable::URI.join(@uri.to_s, "g;x").to_s).to eq("http://a/b/c/g;x")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with 'g;x?y#s' should resolve to http://a/b/c/g;x?y#s" do
    expect((@uri + "g;x?y#s").to_s).to eq("http://a/b/c/g;x?y#s")
    expect(Addressable::URI.join(
      @uri.to_s, "g;x?y#s").to_s).to eq("http://a/b/c/g;x?y#s")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '' should resolve to http://a/b/c/d;p?q" do
    expect((@uri + "").to_s).to eq("http://a/b/c/d;p?q")
    expect(Addressable::URI.join(@uri.to_s, "").to_s).to eq("http://a/b/c/d;p?q")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '.' should resolve to http://a/b/c/" do
    expect((@uri + ".").to_s).to eq("http://a/b/c/")
    expect(Addressable::URI.join(@uri.to_s, ".").to_s).to eq("http://a/b/c/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with './' should resolve to http://a/b/c/" do
    expect((@uri + "./").to_s).to eq("http://a/b/c/")
    expect(Addressable::URI.join(@uri.to_s, "./").to_s).to eq("http://a/b/c/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '..' should resolve to http://a/b/" do
    expect((@uri + "..").to_s).to eq("http://a/b/")
    expect(Addressable::URI.join(@uri.to_s, "..").to_s).to eq("http://a/b/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '../' should resolve to http://a/b/" do
    expect((@uri + "../").to_s).to eq("http://a/b/")
    expect(Addressable::URI.join(@uri.to_s, "../").to_s).to eq("http://a/b/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '../g' should resolve to http://a/b/g" do
    expect((@uri + "../g").to_s).to eq("http://a/b/g")
    expect(Addressable::URI.join(@uri.to_s, "../g").to_s).to eq("http://a/b/g")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '../..' should resolve to http://a/" do
    expect((@uri + "../..").to_s).to eq("http://a/")
    expect(Addressable::URI.join(@uri.to_s, "../..").to_s).to eq("http://a/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '../../' should resolve to http://a/" do
    expect((@uri + "../../").to_s).to eq("http://a/")
    expect(Addressable::URI.join(@uri.to_s, "../../").to_s).to eq("http://a/")
  end

  # Section 5.4.1 of RFC 3986
  it "when joined with '../../g' should resolve to http://a/g" do
    expect((@uri + "../../g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "../../g").to_s).to eq("http://a/g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '../../../g' should resolve to http://a/g" do
    expect((@uri + "../../../g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "../../../g").to_s).to eq("http://a/g")
  end

  it "when joined with '../.././../g' should resolve to http://a/g" do
    expect((@uri + "../.././../g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "../.././../g").to_s).to eq(
      "http://a/g"
    )
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '../../../../g' should resolve to http://a/g" do
    expect((@uri + "../../../../g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(
      @uri.to_s, "../../../../g").to_s).to eq("http://a/g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '/./g' should resolve to http://a/g" do
    expect((@uri + "/./g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "/./g").to_s).to eq("http://a/g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '/../g' should resolve to http://a/g" do
    expect((@uri + "/../g").to_s).to eq("http://a/g")
    expect(Addressable::URI.join(@uri.to_s, "/../g").to_s).to eq("http://a/g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g.' should resolve to http://a/b/c/g." do
    expect((@uri + "g.").to_s).to eq("http://a/b/c/g.")
    expect(Addressable::URI.join(@uri.to_s, "g.").to_s).to eq("http://a/b/c/g.")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '.g' should resolve to http://a/b/c/.g" do
    expect((@uri + ".g").to_s).to eq("http://a/b/c/.g")
    expect(Addressable::URI.join(@uri.to_s, ".g").to_s).to eq("http://a/b/c/.g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g..' should resolve to http://a/b/c/g.." do
    expect((@uri + "g..").to_s).to eq("http://a/b/c/g..")
    expect(Addressable::URI.join(@uri.to_s, "g..").to_s).to eq("http://a/b/c/g..")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with '..g' should resolve to http://a/b/c/..g" do
    expect((@uri + "..g").to_s).to eq("http://a/b/c/..g")
    expect(Addressable::URI.join(@uri.to_s, "..g").to_s).to eq("http://a/b/c/..g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with './../g' should resolve to http://a/b/g" do
    expect((@uri + "./../g").to_s).to eq("http://a/b/g")
    expect(Addressable::URI.join(@uri.to_s, "./../g").to_s).to eq("http://a/b/g")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with './g/.' should resolve to http://a/b/c/g/" do
    expect((@uri + "./g/.").to_s).to eq("http://a/b/c/g/")
    expect(Addressable::URI.join(@uri.to_s, "./g/.").to_s).to eq("http://a/b/c/g/")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g/./h' should resolve to http://a/b/c/g/h" do
    expect((@uri + "g/./h").to_s).to eq("http://a/b/c/g/h")
    expect(Addressable::URI.join(@uri.to_s, "g/./h").to_s).to eq("http://a/b/c/g/h")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g/../h' should resolve to http://a/b/c/h" do
    expect((@uri + "g/../h").to_s).to eq("http://a/b/c/h")
    expect(Addressable::URI.join(@uri.to_s, "g/../h").to_s).to eq("http://a/b/c/h")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g;x=1/./y' " +
      "should resolve to http://a/b/c/g;x=1/y" do
    expect((@uri + "g;x=1/./y").to_s).to eq("http://a/b/c/g;x=1/y")
    expect(Addressable::URI.join(
      @uri.to_s, "g;x=1/./y").to_s).to eq("http://a/b/c/g;x=1/y")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g;x=1/../y' should resolve to http://a/b/c/y" do
    expect((@uri + "g;x=1/../y").to_s).to eq("http://a/b/c/y")
    expect(Addressable::URI.join(
      @uri.to_s, "g;x=1/../y").to_s).to eq("http://a/b/c/y")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g?y/./x' " +
      "should resolve to http://a/b/c/g?y/./x" do
    expect((@uri + "g?y/./x").to_s).to eq("http://a/b/c/g?y/./x")
    expect(Addressable::URI.join(
      @uri.to_s, "g?y/./x").to_s).to eq("http://a/b/c/g?y/./x")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g?y/../x' " +
      "should resolve to http://a/b/c/g?y/../x" do
    expect((@uri + "g?y/../x").to_s).to eq("http://a/b/c/g?y/../x")
    expect(Addressable::URI.join(
      @uri.to_s, "g?y/../x").to_s).to eq("http://a/b/c/g?y/../x")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g#s/./x' " +
      "should resolve to http://a/b/c/g#s/./x" do
    expect((@uri + "g#s/./x").to_s).to eq("http://a/b/c/g#s/./x")
    expect(Addressable::URI.join(
      @uri.to_s, "g#s/./x").to_s).to eq("http://a/b/c/g#s/./x")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'g#s/../x' " +
      "should resolve to http://a/b/c/g#s/../x" do
    expect((@uri + "g#s/../x").to_s).to eq("http://a/b/c/g#s/../x")
    expect(Addressable::URI.join(
      @uri.to_s, "g#s/../x").to_s).to eq("http://a/b/c/g#s/../x")
  end

  # Section 5.4.2 of RFC 3986
  it "when joined with 'http:g' should resolve to http:g" do
    expect((@uri + "http:g").to_s).to eq("http:g")
    expect(Addressable::URI.join(@uri.to_s, "http:g").to_s).to eq("http:g")
  end

  # Edge case to be sure
  it "when joined with '//example.com/' should " +
      "resolve to http://example.com/" do
    expect((@uri + "//example.com/").to_s).to eq("http://example.com/")
    expect(Addressable::URI.join(
      @uri.to_s, "//example.com/").to_s).to eq("http://example.com/")
  end

  it "when joined with a bogus object a TypeError should be raised" do
    expect do
      Addressable::URI.join(@uri, 42)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when converting the path " +
    "'relative/path/to/something'" do
  before do
    @path = 'relative/path/to/something'
  end

  it "should convert to " +
      "\'relative/path/to/something\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("relative/path/to/something")
  end

  it "should join with an absolute file path correctly" do
    @base = Addressable::URI.convert_path("/absolute/path/")
    @uri = Addressable::URI.convert_path(@path)
    expect((@base + @uri).to_str).to eq(
      "file:///absolute/path/relative/path/to/something"
    )
  end
end

describe Addressable::URI, "when converting a bogus path" do
  it "should raise a TypeError" do
    expect do
      Addressable::URI.convert_path(42)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when given a UNIX root directory" do
  before do
    @path = "/"
  end

  it "should convert to \'file:///\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given a Windows root directory" do
  before do
    @path = "C:\\"
  end

  it "should convert to \'file:///c:/\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the path '/one/two/'" do
  before do
    @path = '/one/two/'
  end

  it "should convert to " +
      "\'file:///one/two/\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///one/two/")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the tld " do
  it "'uk' should have a tld of 'uk'" do
    uri = Addressable::URI.parse("http://example.com")
    uri.tld = "uk"

    expect(uri.tld).to eq("uk")
  end

  context "which " do
    let (:uri) { Addressable::URI.parse("http://www.comrade.net/path/to/source/") }

    it "contains a subdomain" do
      uri.tld = "co.uk"

      expect(uri.to_s).to eq("http://www.comrade.co.uk/path/to/source/")
    end

    it "is part of the domain" do
      uri.tld = "com"

      expect(uri.to_s).to eq("http://www.comrade.com/path/to/source/")
    end
  end
end

describe Addressable::URI, "when given the path " +
    "'c:\\windows\\My Documents 100%20\\foo.txt'" do
  before do
    @path = "c:\\windows\\My Documents 100%20\\foo.txt"
  end

  it "should convert to " +
      "\'file:///c:/windows/My%20Documents%20100%20/foo.txt\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/windows/My%20Documents%20100%20/foo.txt")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the path " +
    "'file://c:\\windows\\My Documents 100%20\\foo.txt'" do
  before do
    @path = "file://c:\\windows\\My Documents 100%20\\foo.txt"
  end

  it "should convert to " +
      "\'file:///c:/windows/My%20Documents%20100%20/foo.txt\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/windows/My%20Documents%20100%20/foo.txt")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the path " +
    "'file:c:\\windows\\My Documents 100%20\\foo.txt'" do
  before do
    @path = "file:c:\\windows\\My Documents 100%20\\foo.txt"
  end

  it "should convert to " +
      "\'file:///c:/windows/My%20Documents%20100%20/foo.txt\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/windows/My%20Documents%20100%20/foo.txt")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the path " +
    "'file:/c:\\windows\\My Documents 100%20\\foo.txt'" do
  before do
    @path = "file:/c:\\windows\\My Documents 100%20\\foo.txt"
  end

  it "should convert to " +
      "\'file:///c:/windows/My%20Documents%20100%20/foo.txt\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/windows/My%20Documents%20100%20/foo.txt")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given the path " +
    "'file:///c|/windows/My%20Documents%20100%20/foo.txt'" do
  before do
    @path = "file:///c|/windows/My%20Documents%20100%20/foo.txt"
  end

  it "should convert to " +
      "\'file:///c:/windows/My%20Documents%20100%20/foo.txt\'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("file:///c:/windows/My%20Documents%20100%20/foo.txt")
  end

  it "should have an origin of 'file://'" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.origin).to eq('file://')
  end
end

describe Addressable::URI, "when given an http protocol URI" do
  before do
    @path = "http://example.com/"
  end

  it "should not do any conversion at all" do
    @uri = Addressable::URI.convert_path(@path)
    expect(@uri.to_str).to eq("http://example.com/")
  end
end

class SuperString
  def initialize(string)
    @string = string.to_s
  end

  def to_str
    return @string
  end
end

describe Addressable::URI, "when parsing a non-String object" do
  it "should correctly parse anything with a 'to_str' method" do
    Addressable::URI.parse(SuperString.new(42))
  end

  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.parse(42)
    end.to raise_error(TypeError)
  end

  it "should correctly parse heuristically anything with a 'to_str' method" do
    Addressable::URI.heuristic_parse(SuperString.new(42))
  end

  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.heuristic_parse(42)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when form encoding a hash" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.form_encode(
      [["&one", "/1"], ["=two", "?2"], [":three", "#3"]]
    )).to eq("%26one=%2F1&%3Dtwo=%3F2&%3Athree=%233")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.form_encode(
      {"q" => "one two three"}
    )).to eq("q=one+two+three")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.form_encode(
      {"key" => nil}
    )).to eq("key=")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.form_encode(
      {"q" => ["one", "two", "three"]}
    )).to eq("q=one&q=two&q=three")
  end

  it "should result in correctly encoded newlines" do
    expect(Addressable::URI.form_encode(
      {"text" => "one\ntwo\rthree\r\nfour\n\r"}
    )).to eq("text=one%0D%0Atwo%0D%0Athree%0D%0Afour%0D%0A%0D%0A")
  end

  it "should result in a sorted percent encoded sequence" do
    expect(Addressable::URI.form_encode(
      [["a", "1"], ["dup", "3"], ["dup", "2"]], true
    )).to eq("a=1&dup=2&dup=3")
  end
end

describe Addressable::URI, "when form encoding a non-Array object" do
  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.form_encode(42)
    end.to raise_error(TypeError)
  end
end

# See https://tools.ietf.org/html/rfc6749#appendix-B
describe Addressable::URI, "when form encoding the example value from OAuth 2" do
  it "should result in correct values" do
    expect(Addressable::URI.form_encode(
      {"value" => " %&+£€"}
    )).to eq("value=+%25%26%2B%C2%A3%E2%82%AC")
  end
end

# See https://tools.ietf.org/html/rfc6749#appendix-B
describe Addressable::URI, "when form unencoding the example value from OAuth 2" do
  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "value=+%25%26%2B%C2%A3%E2%82%AC"
    )).to eq([["value", " %&+£€"]])
  end
end

describe Addressable::URI, "when form unencoding a string" do
  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "%26one=%2F1&%3Dtwo=%3F2&%3Athree=%233"
    )).to eq([["&one", "/1"], ["=two", "?2"], [":three", "#3"]])
  end

  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "q=one+two+three"
    )).to eq([["q", "one two three"]])
  end

  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "text=one%0D%0Atwo%0D%0Athree%0D%0Afour%0D%0A%0D%0A"
    )).to eq([["text", "one\ntwo\nthree\nfour\n\n"]])
  end

  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "a=1&dup=2&dup=3"
    )).to eq([["a", "1"], ["dup", "2"], ["dup", "3"]])
  end

  it "should result in correct values" do
    expect(Addressable::URI.form_unencode(
      "key"
    )).to eq([["key", nil]])
  end

  it "should result in correct values" do
    expect(Addressable::URI.form_unencode("GivenName=Ren%C3%A9")).to eq(
      [["GivenName", "René"]]
    )
  end
end

describe Addressable::URI, "when form unencoding a non-String object" do
  it "should correctly parse anything with a 'to_str' method" do
    Addressable::URI.form_unencode(SuperString.new(42))
  end

  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.form_unencode(42)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when normalizing a non-String object" do
  it "should correctly parse anything with a 'to_str' method" do
    Addressable::URI.normalize_component(SuperString.new(42))
  end

  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.normalize_component(42)
    end.to raise_error(TypeError)
  end

  it "should raise a TypeError for objects than cannot be converted" do
    expect do
      Addressable::URI.normalize_component("component", 42)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when normalizing a path with an encoded slash" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.parse("/path%2Fsegment/").normalize.path).to eq(
      "/path%2Fsegment/"
    )
  end
end

describe Addressable::URI, "when normalizing a path with special unicode" do
  it "does not stop at or ignore null bytes" do
    expect(Addressable::URI.parse("/path%00segment/").normalize.path).to eq(
      "/path%00segment/"
    )
  end

  it "does apply NFC unicode normalization" do
    expect(Addressable::URI.parse("/%E2%84%A6").normalize.path).to eq(
      "/%CE%A9"
    )
  end

  it "does not apply NFKC unicode normalization" do
    expect(Addressable::URI.parse("/%C2%AF%C2%A0").normalize.path).to eq(
      "/%C2%AF%C2%A0"
    )
  end
end

describe Addressable::URI, "when normalizing a partially encoded string" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component(
      "partially % encoded%21"
    )).to eq("partially%20%25%20encoded!")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component(
      "partially %25 encoded!"
    )).to eq("partially%20%25%20encoded!")
  end
end

describe Addressable::URI, "when normalizing a unicode sequence" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component(
      "/C%CC%A7"
    )).to eq("/%C3%87")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component(
      "/%C3%87"
    )).to eq("/%C3%87")
  end
end

describe Addressable::URI, "when normalizing a multibyte string" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component("günther")).to eq(
      "g%C3%BCnther"
    )
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component("g%C3%BCnther")).to eq(
      "g%C3%BCnther"
    )
  end
end

describe Addressable::URI, "when normalizing a string but leaving some characters encoded" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.normalize_component("%58X%59Y%5AZ", "0-9a-zXY", "Y")).to eq(
      "XX%59Y%5A%5A"
    )
  end

  it "should not modify the character class" do
    character_class = "0-9a-zXY"

    character_class_copy = character_class.dup

    Addressable::URI.normalize_component("%58X%59Y%5AZ", character_class, "Y")

    expect(character_class).to eq(character_class_copy)
  end
end

describe Addressable::URI, "when encoding IP literals" do
  it "should work for IPv4" do
    input = "http://127.0.0.1/"
    expect(Addressable::URI.encode(input)).to eq(input)
  end

  it "should work for IPv6" do
    input = "http://[fe80::200:f8ff:fe21:67cf]/"
    expect(Addressable::URI.encode(input)).to eq(input)
  end
end

describe Addressable::URI, "when encoding a string with existing encodings to upcase" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.encode_component("JK%4c", "0-9A-IKM-Za-z%", "L")).to eq("%4AK%4C")
  end
end

describe Addressable::URI, "when encoding a multibyte string" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.encode_component("günther")).to eq("g%C3%BCnther")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.encode_component(
      "günther", /[^a-zA-Z0-9\:\/\?\#\[\]\@\!\$\&\'\(\)\*\+\,\;\=\-\.\_\~]/
    )).to eq("g%C3%BCnther")
  end
end

describe Addressable::URI, "when form encoding a multibyte string" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.form_encode({"GivenName" => "René"})).to eq(
      "GivenName=Ren%C3%A9"
    )
  end
end

describe Addressable::URI, "when encoding a string with ASCII chars 0-15" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.encode_component("one\ntwo")).to eq("one%0Atwo")
  end

  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.encode_component(
      "one\ntwo", /[^a-zA-Z0-9\:\/\?\#\[\]\@\!\$\&\'\(\)\*\+\,\;\=\-\.\_\~]/
    )).to eq("one%0Atwo")
  end
end

describe Addressable::URI, "when unencoding a multibyte string" do
  it "should result in correct percent encoded sequence" do
    expect(Addressable::URI.unencode_component("g%C3%BCnther")).to eq("günther")
  end

  it "should consistently use UTF-8 internally" do
    expect(Addressable::URI.unencode_component("ski=%BA%DAɫ")).to eq("ski=\xBA\xDAɫ")
  end

  it "should not fail with UTF-8 incompatible string" do
    url = "/M%E9/\xE9?p=\xFC".b
    expect(Addressable::URI.unencode_component(url)).to eq("/M\xE9/\xE9?p=\xFC")
  end

  it "should result in correct percent encoded sequence as a URI" do
    expect(Addressable::URI.unencode(
      "/path?g%C3%BCnther", ::Addressable::URI
    )).to eq(Addressable::URI.new(
      :path => "/path", :query => "günther"
    ))
  end

  it "decodes a long run of non-ASCII bytes in linear time" do
    # Compared with ASCII bytes on the same runner, so that a slow or busy
    # runner doesn't fail the spec. Each of these bytes on its own isn't
    # valid UTF-8.
    size = 40_000
    fastest = lambda do |byte|
      3.times.map do
        started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
        Addressable::URI.unencode_component("%#{byte}" * size)
        Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
      end.min
    end
    expect(Addressable::URI.unencode_component("%CC%81" * 2)).to eq(
      "́́"
    )
    expect(fastest.call("CC")).to be < (fastest.call("41") * 4) + 0.05
  end

end

describe Addressable::URI, "when unencoding a string it can't search" do
  it "raises ArgumentError for a string that isn't valid in its encoding" do
    expect do
      Addressable::URI.unencode_component(
        "\xFF%41".dup.force_encoding(Encoding::UTF_8)
      )
    end.to raise_error(ArgumentError)
  end

  it "raises Encoding::CompatibilityError for an encoding that isn't " \
      "ASCII-compatible" do
    expect do
      Addressable::URI.unencode_component("a%41".encode(Encoding::UTF_16LE))
    end.to raise_error(Encoding::CompatibilityError)
  end
end

describe Addressable::URI, "when partially unencoding a string" do
  it "should unencode all characters by default" do
    expect(Addressable::URI.unencode('%%25~%7e+%2b', String)).to eq('%%~~++')
  end

  it "should unencode characters not in leave_encoded" do
    expect(Addressable::URI.unencode('%%25~%7e+%2b', String, '~')).to eq('%%~%7e++')
  end

  it "should leave characters in leave_encoded alone" do
    expect(Addressable::URI.unencode('%%25~%7e+%2b', String, '%~+')).to eq('%%25~%7e+%2b')
  end
end

describe Addressable::URI, "when unencoding a bogus object" do
  it "should raise a TypeError" do
    expect do
      Addressable::URI.unencode_component(42)
    end.to raise_error(TypeError)
  end

  it "should raise a TypeError" do
    expect do
      Addressable::URI.unencode("/path?g%C3%BCnther", Integer)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when encoding a bogus object" do
  it "should raise a TypeError" do
    expect do
      Addressable::URI.encode(Object.new)
    end.to raise_error(TypeError)
  end

  it "should raise a TypeError" do
    expect do
      Addressable::URI.normalized_encode(Object.new)
    end.to raise_error(TypeError)
  end

  it "should raise a TypeError" do
    expect do
      Addressable::URI.encode_component("günther", Object.new)
    end.to raise_error(TypeError)
  end

  it "should raise a TypeError" do
    expect do
      Addressable::URI.encode_component(Object.new)
    end.to raise_error(TypeError)
  end
end

describe Addressable::URI, "when heuristically parsing 'localhost:3000'" do
  it "should read localhost as the host and 3000 as the port" do
    uri = Addressable::URI.heuristic_parse("localhost:3000/foo")
    expect(uri.to_s).to eq("http://localhost:3000/foo")
    expect(uri.host).to eq("localhost")
    expect(uri.port).to eq(3000)
  end

  it "should read localhost as the host and 3000 as the port without a path" do
    uri = Addressable::URI.heuristic_parse("localhost:3000")
    expect(uri.to_s).to eq("http://localhost:3000")
    expect(uri.host).to eq("localhost")
    expect(uri.port).to eq(3000)
    expect(uri.path).to eq("")
  end
end

describe Addressable::URI, "when heuristically parsing a scheme that " +
    "looks like a host" do
  it "should leave localhost as a scheme when the rest isn't a port" do
    uri = Addressable::URI.heuristic_parse("localhost:foo")
    expect(uri.to_s).to eq("localhost:foo")
    expect(uri.scheme).to eq("localhost")
    expect(uri.host).to eq(nil)
    expect(uri.path).to eq("foo")
  end

  it "should leave other schemes alone" do
    expect(Addressable::URI.heuristic_parse("tel:3000").scheme).to eq("tel")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://example.com/'" do
  before do
    @input = "http://example.com/"
  end

  it "should heuristically parse to 'http://example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com/")
  end

  it "should not raise error when frozen" do
    expect do
      Addressable::URI.heuristic_parse(@input).freeze.to_s
    end.not_to raise_error
  end
end

describe Addressable::URI, "when given the input " +
    "'https://example.com/'" do
  before do
    @input = "https://example.com/"
  end

  it "should heuristically parse to 'https://example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("https://example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'http:example.com/'" do
  before do
    @input = "http:example.com/"
  end

  it "should heuristically parse to 'http://example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com/")
  end

  it "should heuristically parse to 'http://example.com/' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'https:example.com/'" do
  before do
    @input = "https:example.com/"
  end

  it "should heuristically parse to 'https://example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("https://example.com/")
  end

  it "should heuristically parse to 'https://example.com/' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("https://example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://example.com/example.com/'" do
  before do
    @input = "http://example.com/example.com/"
  end

  it "should heuristically parse to 'http://example.com/example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com/example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://prefix\\.example.com/'" do
  before do
    @input = "http://prefix\\.example.com/"
  end

  it "should heuristically parse to 'http://prefix/.example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("prefix")
    expect(@uri.to_s).to eq("http://prefix/.example.com/")
  end

  it "should heuristically parse to 'http://prefix/.example.com/' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://prefix/.example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://p:\\/'" do
  before do
    @input = "http://p:\\/"
  end

  it "should heuristically parse to 'http://p//'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("p")
    expect(@uri.to_s).to eq("http://p//")
  end

  it "should heuristically parse to 'http://p//' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://p//")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://p://'" do
  before do
    @input = "http://p://"
  end

  it "should heuristically parse to 'http://p//'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("p")
    expect(@uri.to_s).to eq("http://p//")
  end

  it "should heuristically parse to 'http://p//' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://p//")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://p://p'" do
  before do
    @input = "http://p://p"
  end

  it "should heuristically parse to 'http://p//p'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("p")
    expect(@uri.to_s).to eq("http://p//p")
  end

  it "should heuristically parse to 'http://p//p' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://p//p")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://prefix .example.com/'" do
  before do
    @input = "http://prefix .example.com/"
  end

  # Justification here being that no browser actually tries to resolve this.
  # They all treat this as a web search.
  it "should heuristically parse to 'http://prefix%20.example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("prefix%20.example.com")
    expect(@uri.to_s).to eq("http://prefix%20.example.com/")
  end

  it "should heuristically parse to 'http://prefix%20.example.com/' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://prefix%20.example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'  http://www.example.com/  '" do
  before do
    @input = "  http://www.example.com/  "
  end

  it "should heuristically parse to 'http://prefix%20.example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.scheme).to eq("http")
    expect(@uri.path).to eq("/")
    expect(@uri.to_s).to eq("http://www.example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'http://prefix%2F.example.com/'" do
  before do
    @input = "http://prefix%2F.example.com/"
  end

  it "should heuristically parse to 'http://prefix%2F.example.com/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.authority).to eq("prefix%2F.example.com")
    expect(@uri.to_s).to eq("http://prefix%2F.example.com/")
  end

  it "should heuristically parse to 'http://prefix%2F.example.com/' " +
      "even with a scheme hint of 'ftp'" do
    @uri = Addressable::URI.heuristic_parse(@input, {:scheme => 'ftp'})
    expect(@uri.to_s).to eq("http://prefix%2F.example.com/")
  end
end

describe Addressable::URI, "when given the input " +
    "'/path/to/resource'" do
  before do
    @input = "/path/to/resource"
  end

  it "should heuristically parse to '/path/to/resource'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("/path/to/resource")
  end
end

describe Addressable::URI, "when given the input " +
    "'relative/path/to/resource'" do
  before do
    @input = "relative/path/to/resource"
  end

  it "should heuristically parse to 'relative/path/to/resource'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("relative/path/to/resource")
  end
end

describe Addressable::URI, "when given the input " +
    "'example.com'" do
  before do
    @input = "example.com"
  end

  it "should heuristically parse to 'http://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com")
  end
end

describe Addressable::URI, "when given the input " +
    "'example.com' and a scheme hint of 'ftp'" do
  before do
    @input = "example.com"
    @hints = {:scheme => 'ftp'}
  end

  it "should heuristically parse to 'http://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input, @hints)
    expect(@uri.to_s).to eq("ftp://example.com")
  end
end

describe Addressable::URI, "when given the input " +
    "'example.com:21' and a scheme hint of 'ftp'" do
  before do
    @input = "example.com:21"
    @hints = {:scheme => 'ftp'}
  end

  it "should heuristically parse to 'http://example.com:21'" do
    @uri = Addressable::URI.heuristic_parse(@input, @hints)
    expect(@uri.to_s).to eq("ftp://example.com:21")
  end
end

describe Addressable::URI, "when given the input " +
    "'example.com/path/to/resource'" do
  before do
    @input = "example.com/path/to/resource"
  end

  it "should heuristically parse to 'http://example.com/path/to/resource'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com/path/to/resource")
  end
end

describe Addressable::URI, "when given the input " +
    "'http:///example.com'" do
  before do
    @input = "http:///example.com"
  end

  it "should heuristically parse to 'http://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com")
  end
end

describe Addressable::URI, "when given the input which "\
  "start with digits and has specified port" do
  before do
    @input = "7777.example.org:8089"
  end

  it "should heuristically parse to 'http://7777.example.org:8089'" do
    uri = Addressable::URI.heuristic_parse(@input)
    expect(uri.to_s).to eq("http://7777.example.org:8089")
  end
end

describe Addressable::URI, "when given the input " +
    "'feed:///example.com'" do
  before do
    @input = "feed:///example.com"
  end

  it "should heuristically parse to 'feed://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("feed://example.com")
  end
end

describe Addressable::URI, "when given the input " +
    "'file://localhost/path/to/resource/'" do
  before do
    @input = "file://localhost/path/to/resource/"
  end

  it "should heuristically parse to 'file:///path/to/resource/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("file:///path/to/resource/")
  end
end

describe Addressable::URI, "when given the input " +
    "'file://path/to/resource/'" do
  before do
    @input = "file://path/to/resource/"
  end

  it "should heuristically parse to 'file:///path/to/resource/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("file:///path/to/resource/")
  end
end

describe Addressable::URI, "when given the input " +
    "'file://///path/to/resource/'" do
  before do
    @input = "file:///////path/to/resource/"
  end

  it "should heuristically parse to 'file:////path/to/resource/'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("file:////path/to/resource/")
  end
end

describe Addressable::URI, "when given the input " +
    "'feed://http://example.com'" do
  before do
    @input = "feed://http://example.com"
  end

  it "should heuristically parse to 'feed:http://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("feed:http://example.com")
  end
end

describe Addressable::URI, "when given the input " +
    "::URI.parse('http://example.com')" do
  before do
    @input = ::URI.parse('http://example.com')
  end

  it "should heuristically parse to 'http://example.com'" do
    @uri = Addressable::URI.heuristic_parse(@input)
    expect(@uri.to_s).to eq("http://example.com")
  end
end

describe Addressable::URI, "when given the input: 'user@domain.com'" do
  before do
    @input = "user@domain.com"
  end

  context "for heuristic parse" do
    it "should remain 'mailto:user@domain.com'" do
      uri = Addressable::URI.heuristic_parse("mailto:#{@input}")
      expect(uri.to_s).to eq("mailto:user@domain.com")
    end

    it "should have a scheme of 'mailto'" do
      uri = Addressable::URI.heuristic_parse(@input)
      expect(uri.to_s).to   eq("mailto:user@domain.com")
      expect(uri.scheme).to eq("mailto")
    end

    it "should remain 'acct:user@domain.com'" do
      uri = Addressable::URI.heuristic_parse("acct:#{@input}")
      expect(uri.to_s).to eq("acct:user@domain.com")
    end

    context "HTTP" do
      before do
        @uri = Addressable::URI.heuristic_parse("http://#{@input}/")
      end

      it "should remain 'http://user@domain.com/'" do
        expect(@uri.to_s).to eq("http://user@domain.com/")
      end

      it "should have the username 'user' for HTTP basic authentication" do
        expect(@uri.user).to eq("user")
      end
    end
  end
end

describe Addressable::URI, "when assigning query values" do
  before do
    @uri = Addressable::URI.new
  end

  it "should correctly assign {:a => 'a', :b => ['c', 'd', 'e']}" do
    @uri.query_values = {:a => "a", :b => ["c", "d", "e"]}
    expect(@uri.query).to eq("a=a&b=c&b=d&b=e")
  end

  it "should raise an error attempting to assign {'a' => {'b' => ['c']}}" do
    expect do
      @uri.query_values = { 'a' => {'b' => ['c'] } }
    end.to raise_error(TypeError)
  end

  it "should raise an error attempting to assign " +
      "{:b => '2', :a => {:c => '1'}}" do
    expect do
      @uri.query_values = {:b => '2', :a => {:c => '1'}}
    end.to raise_error(TypeError)
  end

  it "should raise an error attempting to assign " +
      "{:a => 'a', :b => [{:c => 'c', :d => 'd'}, " +
      "{:e => 'e', :f => 'f'}]}" do
    expect do
      @uri.query_values = {
        :a => "a", :b => [{:c => "c", :d => "d"}, {:e => "e", :f => "f"}]
      }
    end.to raise_error(TypeError)
  end

  it "should raise an error attempting to assign " +
      "{:a => 'a', :b => [{:c => true, :d => 'd'}, " +
      "{:e => 'e', :f => 'f'}]}" do
    expect do
      @uri.query_values = {
        :a => 'a', :b => [{:c => true, :d => 'd'}, {:e => 'e', :f => 'f'}]
      }
    end.to raise_error(TypeError)
  end

  it "should raise an error attempting to assign " +
      "{:a => 'a', :b => {:c => true, :d => 'd'}}" do
    expect do
      @uri.query_values = {
        :a => 'a', :b => {:c => true, :d => 'd'}
      }
    end.to raise_error(TypeError)
  end

  it "should raise an error attempting to assign " +
      "{:a => 'a', :b => {:c => true, :d => 'd'}}" do
    expect do
      @uri.query_values = {
        :a => 'a', :b => {:c => true, :d => 'd'}
      }
    end.to raise_error(TypeError)
  end

  it "should correctly assign {:a => 1, :b => 1.5}" do
    @uri.query_values = { :a => 1, :b => 1.5 }
    expect(@uri.query).to eq("a=1&b=1.5")
  end

  it "should raise an error attempting to assign " +
      "{:z => 1, :f => [2, {999.1 => [3,'4']}, ['h', 'i']], " +
      ":a => {:b => ['c', 'd'], :e => true, :y => 0.5}}" do
    expect do
      @uri.query_values = {
        :z => 1,
        :f => [ 2, {999.1 => [3,'4']}, ['h', 'i'] ],
        :a => { :b => ['c', 'd'], :e => true, :y => 0.5 }
      }
    end.to raise_error(TypeError)
  end

  it "should correctly assign {}" do
    @uri.query_values = {}
    expect(@uri.query).to eq('')
  end

  it "should correctly assign nil" do
    @uri.query_values = nil
    expect(@uri.query).to eq(nil)
  end

  it "should correctly sort {'ab' => 'c', :ab => 'a', :a => 'x'}" do
    @uri.query_values = {'ab' => 'c', :ab => 'a', :a => 'x'}
    expect(@uri.query).to eq("a=x&ab=a&ab=c")
  end

  it "should correctly assign " +
      "[['b', 'c'], ['b', 'a'], ['a', 'a']]" do
    # Order can be guaranteed in this format, so preserve it.
    @uri.query_values = [['b', 'c'], ['b', 'a'], ['a', 'a']]
    expect(@uri.query).to eq("b=c&b=a&a=a")
  end

  it "should preserve query string order" do
    query_string = (('a'..'z').to_a.reverse.map { |e| "#{e}=#{e}" }).join("&")
    @uri.query = query_string
    original_uri = @uri.to_s
    @uri.query_values = @uri.query_values(Array)
    expect(@uri.to_s).to eq(original_uri)
  end

  describe 'when a hash with mixed types is assigned to query_values' do
    it 'should not raise an error' do
      skip 'Issue #94'
      expect { subject.query_values = { "page" => "1", :page => 2 } }.to_not raise_error
    end
  end
end

describe Addressable::URI, "when assigning path values" do
  before do
    @uri = Addressable::URI.new
  end

  it "should correctly assign paths containing colons" do
    @uri.path = "acct:bob@sporkmonger.com"
    expect(@uri.path).to eq("acct:bob@sporkmonger.com")
    expect(@uri.normalize.to_str).to eq("acct%3Abob@sporkmonger.com")
    expect { @uri.to_s }.to raise_error(
      Addressable::URI::InvalidURIError
    )
  end

  it "should correctly assign paths containing colons" do
    @uri.path = "/acct:bob@sporkmonger.com"
    @uri.authority = "example.com"
    expect(@uri.normalize.to_str).to eq("//example.com/acct:bob@sporkmonger.com")
  end

  it "should correctly assign paths containing colons" do
    @uri.path = "acct:bob@sporkmonger.com"
    @uri.scheme = "something"
    expect(@uri.normalize.to_str).to eq("something:acct:bob@sporkmonger.com")
  end

  it "should not allow relative paths to be assigned on absolute URIs" do
    expect do
      @uri.scheme = "http"
      @uri.host = "example.com"
      @uri.path = "acct:bob@sporkmonger.com"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should not allow relative paths to be assigned on absolute URIs" do
    expect do
      @uri.path = "acct:bob@sporkmonger.com"
      @uri.scheme = "http"
      @uri.host = "example.com"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "should not allow relative paths to be assigned on absolute URIs" do
    expect do
      @uri.path = "uuid:0b3ecf60-3f93-11df-a9c3-001f5bfffe12"
      @uri.scheme = "urn"
    end.not_to raise_error
  end
end

describe Addressable::URI, "when initializing a subclass of Addressable::URI" do
  before do
    @uri = Class.new(Addressable::URI).new
  end

  it "should have the same class after being parsed" do
    expect(@uri.class).to eq(Addressable::URI.parse(@uri).class)
  end

  it "should have the same class as its duplicate" do
    expect(@uri.class).to eq(@uri.dup.class)
  end

  it "should have the same class after being normalized" do
    expect(@uri.class).to eq(@uri.normalize.class)
  end

  it "should have the same class after being merged" do
    expect(@uri.class).to eq(@uri.merge(:path => 'path').class)
  end

  it "should have the same class after being joined" do
    expect(@uri.class).to eq(@uri.join('path').class)
  end
end

describe Addressable::URI, "when cloned" do
  let(:input) { "http://u:p@a.example:8080/p?q#f" }
  let(:uri) { Addressable::URI.parse(input) }
  let(:components) { %i[scheme user password host path query fragment] }

  def strings(uri)
    uri.instance_variables.map { |ivar| uri.instance_variable_get(ivar) }.
      select { |value| value.kind_of?(String) }
  end

  it "is equal to the original" do
    copy = uri.clone
    expect(copy).to eq(uri)
    expect(copy.to_s).to eq(input)
    expect(copy.class).to eq(uri.class)
  end

  it "keeps the original unchanged when the clone's strings change" do
    copy = uri.clone
    components.each { |component| copy.public_send(component) << "x" }
    expect(uri.to_s).to eq(input)
    components.each do |component|
      expect(uri.public_send(component)).to eq(
        Addressable::URI.parse(input).public_send(component)
      )
    end
  end

  it "keeps the clone unchanged when the original's strings change" do
    copy = uri.clone
    components.each { |component| uri.public_send(component) << "x" }
    components.each do |component|
      expect(copy.public_send(component)).to eq(
        Addressable::URI.parse(input).public_send(component)
      )
    end
  end

  it "keeps the original's cached values unchanged" do
    uri.normalize
    uri.to_s
    copy = uri.clone
    copy.normalized_host << "x"
    copy.to_s << "x"
    expect(uri.normalized_host).to eq("a.example")
    expect(uri.to_s).to eq(input)
  end

  it "shares no strings with the original" do
    uri.freeze
    copy = uri.clone
    expect(strings(copy).size).to eq(strings(uri).size)
    strings(copy).each do |string|
      expect(strings(uri).none? { |original| original.equal?(string) }).to eq(true)
    end
  end

  it "keeps a frozen original's strings frozen in the clone" do
    uri.freeze
    copy = uri.clone
    expect(copy).to be_frozen
    expect { copy.host << "x" }.to raise_error(
      defined?(FrozenError) ? FrozenError : RuntimeError
    )
    expect(strings(copy)).to all(be_frozen)
    expect(uri.host).to eq("a.example")
  end

  # Deprecated: Ruby 3.2 and earlier are no longer supported, so this check
  # for Ruby 3.0 or later will be removed in a future update.
  if RUBY_VERSION >= "3.0"
    it "prepares a clone frozen from an unfrozen original" do
      copy = uri.clone(freeze: true)
      expect(copy).to be_frozen
      expect(copy.normalized_host).to eq("a.example")
      expect(copy.authority).to eq("u:p@a.example:8080")
      expect(strings(copy)).to all(be_frozen)
      expect(uri).not_to be_frozen
      expect(strings(uri)).to all(satisfy { |string| !string.frozen? })
    end

    it "gives mutable strings to a clone that isn't frozen" do
      copy = uri.freeze.clone(freeze: false)
      expect(copy).not_to be_frozen
      expect(strings(copy)).to all(satisfy { |string| !string.frozen? })
    end
  end

  it "caches a mutable userinfo for a URI that isn't frozen" do
    expect(uri.userinfo).not_to be_frozen
    expect(Addressable::URI.parse("http://u@a.example/").userinfo).not_to(
      be_frozen
    )
  end

  it "gives mutable strings to a dup of a frozen original" do
    copy = uri.freeze.dup
    expect(copy).not_to be_frozen
    expect(strings(copy)).to all(satisfy { |string| !string.frozen? })
    copy.host = "b.example"
    expect(copy.to_s).to eq("http://u:p@b.example:8080/p?q#f")
  end

  it "keeps the methods defined on the original" do
    uri.define_singleton_method(:extra) { "extra" }
    expect(uri.clone.extra).to eq("extra")
  end
end

describe Addressable::URI, "support serialization roundtrip" do
  before do
    @uri = Addressable::URI.new(
      :scheme => "http",
      :user => "user",
      :password => "password",
      :host => "example.com",
      :port => 80,
      :path => "/path",
      :query => "query=value",
      :fragment => "fragment"
    )
  end

  it "is in a working state after being serialized with Marshal" do
    @uri = Addressable::URI.parse("http://example.com")
    cloned_uri = Marshal.load(Marshal.dump(@uri))
    expect(cloned_uri.normalized_scheme).to be == @uri.normalized_scheme
  end

  it "is in a working state after being serialized with YAML" do
    @uri = Addressable::URI.parse("http://example.com")
    cloned_uri = if YAML.respond_to?(:unsafe_load)
      YAML.unsafe_load(YAML.dump(@uri))
    else
      YAML.load(YAML.dump(@uri))
    end
    expect(cloned_uri.normalized_scheme).to be == @uri.normalized_scheme
  end
end

describe Addressable::URI, "when initialized in a non-main `Ractor`" do
  it "should have the same value as if used in the main `Ractor`" do
    pending("Ruby 3.0+ for `Ractor` support") unless defined?(Ractor)
    value_method = RUBY_VERSION >= "3.5.0" ? :value : :take # see https://github.com/ruby/ruby/pull/13445
    main = Addressable::URI.parse("http://example.com")
    # Ruby warns that Ractor is experimental.
    experimental = Warning[:experimental]
    Warning[:experimental] = false
    begin
      ractor = Ractor.new { Addressable::URI.parse("http://example.com") }
    ensure
      Warning[:experimental] = experimental
    end
    expect(ractor.public_send(value_method)).to eq(main)
  end unless (TestHelper.is_mri? && TestHelper.is_windows?) # Since Ruby 4 this test made the Windows job time out
end

describe Addressable::URI, "when deferring validation" do
  subject(:deferred) { uri.instance_variable_get(:@validation_deferred) }

  let(:uri) { Addressable::URI.parse("http://example.com") }

  it "defers validation within the block" do
    uri.defer_validation do
      expect(deferred).to be true
    end
  end

  it "always resets deferral afterward" do
    expect { uri.defer_validation { raise "boom" } }.to raise_error("boom")
    expect(deferred).to be false
  end

  it "returns nil" do
    res = uri.defer_validation {}
    expect(res).to be nil
  end
end

describe Addressable::URI, "YAML safe loading" do
  it "doesn't serialize anonymous objects" do
    url = Addressable::URI.parse("http://example.com/")
    expect(YAML.dump(url)).to_not include("!ruby/object {}")
  end
end

describe Addressable::URI, "when a host has a pct-encoded percent sign" do
  # A host is decoded once. A "%" that decoding gives is a percent sign in
  # the name, so it stays pct-encoded, as "%25".
  {
    "http://127%252E0%252E0%252E1/" => "127%252e0%252e0%252e1",
    "http://example.com%253A8080/" => "example.com%253a8080",
    "http://%255B%253A%253A1%255D/" => "%255b%253a%253a1%255d",
    "http://ex%25252561mple.test/" => "ex%25252561mple.test",
    "http://100%25.example/" => "100%25.example",
    "http://a%25b.example/" => "a%25b.example"
  }.each do |input, host|
    context "in #{input}" do
      subject { Addressable::URI.parse(input) }

      it "keeps the percent sign pct-encoded in the normalized host" do
        expect(subject.normalized_host).to eq(host)
      end

      it "normalizes to a URI that normalizes to itself" do
        normalized = subject.normalize
        expect(normalized.normalize.to_s).to eq(normalized.to_s)
      end

      it "normalizes to a URI that parses to the same host and no port" do
        reparsed = Addressable::URI.parse(subject.normalize.to_s)
        expect(reparsed.host).to eq(host)
        expect(reparsed.port).to be_nil
      end
    end
  end

  it "isn't equal to the host it would give if decoded twice" do
    uri = Addressable::URI.parse("http://127%252E0%252E0%252E1/")
    expect(uri).not_to eq(Addressable::URI.parse("http://127.0.0.1/"))
    expect(uri.normalize.host).not_to eq("127.0.0.1")
  end

  it "still decodes a host that is pct-encoded once" do
    uri = Addressable::URI.parse("http://127%2E0%2E0%2E1/")
    expect(uri.normalized_host).to eq("127.0.0.1")
  end

  it "lowercases the letters that decoding gives" do
    uri = Addressable::URI.parse("http://%49NTERNAL.example/")
    expect(uri.normalized_host).to eq("internal.example")
    expect(uri).to eq(Addressable::URI.parse("http://internal.example/"))
    expect(uri.origin).to eq("http://internal.example")
  end

  it "normalizes any host to one that normalizes to itself" do
    random = Random.new(3)
    pieces = %w[a 1 . - %25 %2E %2e %41 %3A %5B %5D %C3%A9 %0A %0D 25 2E 3A 41]
    500.times do
      host = Array.new(random.rand(1..8)) { pieces.sample(random: random) }.join
      uri = begin
        Addressable::URI.parse("http://#{host}/")
      rescue Addressable::URI::InvalidURIError
        next
      end
      normalized = uri.normalize
      expect(normalized.normalize.to_s).to eq(normalized.to_s), "for #{host}"
      reparsed = Addressable::URI.parse(normalized.to_s)
      expect(reparsed.host).to eq(uri.normalized_host), "for #{host}"
      expect(reparsed.port).to be_nil, "for #{host}"
    end
  end
end

describe Addressable::URI, "when a host has a pct-encoded line break" do
  # Only a dot at the very end of the host is a trailing dot.
  {
    "http://localhost.%0A/" => "localhost.%0A",
    "http://127.0.0.1.%0A/" => "127.0.0.1.%0A",
    "http://foo.%0Abar/" => "foo.%0Abar",
    "http://a.example.%0Ab.example/" => "a.example.%0Ab.example",
    "http://example.com.%0D%0A/" => "example.com.%0D%0A",
    "http://example.com.%0A./" => "example.com.%0A"
  }.each do |input, host|
    context "in #{input}" do
      subject { Addressable::URI.parse(input) }

      it "keeps every character of the host" do
        expect(subject.normalized_host).to eq(host)
      end

      it "normalizes to a URI that normalizes to itself" do
        normalized = subject.normalize
        expect(normalized.normalize.to_s).to eq(normalized.to_s)
      end
    end
  end

  it "isn't equal to the host without the line break" do
    uri = Addressable::URI.parse("http://localhost.%0A/")
    expect(uri).not_to eq(Addressable::URI.parse("http://localhost./"))
    expect(uri.normalize.host).not_to eq("localhost.")
    expect(uri.origin).to eq("http://localhost.%0A")
  end
end

describe Addressable::URI, "when a host has a colon that isn't the port's" do
  {
    "pct-encoded" => "http://example.com%3A8080/",
    "pct-encoded in lowercase" => "http://example.com%3a8080/",
    "a fullwidth colon" => "http://example.com：8080/",
    "a small colon" => "http://example.com﹕8080/",
    "a pct-encoded fullwidth colon" => "http://example.com%EF%BC%9A8080/"
  }.each do |description, input|
    context "that is #{description}" do
      subject { Addressable::URI.parse(input) }

      it "has no port" do
        expect(subject.port).to be_nil
        expect(subject.inferred_port).to eq(80)
      end

      it "keeps the colon pct-encoded in the normalized host" do
        expect(subject.normalized_host).to eq("example.com%3A8080")
      end

      it "normalizes to a URI with the same host and no port" do
        normalized = subject.normalize
        expect(normalized.to_s).to eq("http://example.com%3A8080/")
        expect(normalized.host).to eq("example.com%3A8080")
        expect(normalized.port).to be_nil
      end

      it "normalizes to a URI that parses to the same host and port" do
        reparsed = Addressable::URI.parse(subject.normalize.to_s)
        expect(reparsed.host).to eq("example.com%3A8080")
        expect(reparsed.port).to be_nil
      end

      it "has an origin without that port" do
        expect(subject.origin).to eq("http://example.com%3A8080")
      end

      it "isn't equal to the URI with that port" do
        expect(subject).not_to eq(
          Addressable::URI.parse("http://example.com:8080/")
        )
        expect(subject === "http://example.com:8080/").to be(false)
      end
    end
  end

  it "keeps the colon pct-encoded next to a port" do
    uri = Addressable::URI.parse("http://example.com%3A8080:9090/")
    expect(uri.normalize.to_s).to eq("http://example.com%3A8080:9090/")
    expect(uri.normalize.port).to eq(9090)
  end

  it "keeps pct-encoded brackets encoded in a registered name" do
    uri = Addressable::URI.parse("http://a%5Bb%5D.example.com/")
    expect(uri.normalized_host).to eq("a%5Bb%5D.example.com")
  end

  it "still keeps the colons and brackets of an IP literal" do
    uri = Addressable::URI.parse("http://[2001:DB8::1]:8080/")
    expect(uri.normalized_host).to eq("[2001:db8::1]")
    expect(uri.normalize.to_s).to eq("http://[2001:db8::1]:8080/")
  end

  context "when the whole IP literal and port are pct-encoded" do
    subject { Addressable::URI.parse("http://%5B%3A%3A1%5D%3A8080/") }

    it "keeps them pct-encoded in the normalized host" do
      expect(subject.normalized_host).to eq("%5B%3A%3A1%5D%3A8080")
    end

    it "normalizes to a URI with the same host and no port" do
      normalized = subject.normalize
      expect(normalized.to_s).to eq("http://%5B%3A%3A1%5D%3A8080/")
      expect(normalized.port).to be_nil
    end

    it "has an origin without that IP literal or port" do
      expect(subject.origin).to eq("http://%5B%3A%3A1%5D%3A8080")
    end

    it "isn't equal to the URI with that IP literal and port" do
      expect(subject).not_to eq(Addressable::URI.parse("http://[::1]:8080/"))
    end
  end
end

describe Addressable::URI, "when a host IDNA rejects has a colon" do
  # A host IDNA rejects stays pct-encoded as it was written, so its
  # pct-encoded colons and brackets stay encoded too.
  {
    "http://%E2%80%8B.example%3A6379/" => "%E2%80%8B.example%3A6379",
    "http://%E2%80%8B.example%253A6379/" => "%E2%80%8B.example%253a6379",
    "http://%E2%80%8B.example%5B%3A%3A1%5D/" =>
      "%E2%80%8B.example%5B%3A%3A1%5D",
    # libidn1 and libidn2 still convert the other label: NFKC maps the
    # fullwidth colon to a colon, which stays pct-encoded in a registered name.
    "http://%E2%80%8B.example%EF%BC%9A6379/" =>
      if Addressable::IDNA.backend == Addressable::IDNA::Pure
        "%E2%80%8B.example%EF%BC%9A6379"
      else
        "%E2%80%8B.example%3A6379"
      end
  }.each do |input, host|
    context "in #{input}" do
      subject { Addressable::URI.parse(input) }

      it "keeps the colon pct-encoded in the normalized host" do
        expect(subject.normalized_host).to eq(host)
      end

      it "normalizes to a URI that parses to the same host and no port" do
        reparsed = Addressable::URI.parse(subject.normalize.to_s)
        expect(reparsed.host).to eq(host)
        expect(reparsed.port).to be_nil
        expect(reparsed.normalize.to_s).to eq(subject.normalize.to_s)
      end
    end
  end
end

describe Addressable::URI, "when a host has a colon outside brackets" do
  it "raises when setting the host" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.host = "evil.example:9"
    end.to raise_error(Addressable::URI::InvalidURIError, /evil\.example:9/)
    expect(uri.to_s).to eq("http://example.com/")
  end

  it "raises when creating a URI" do
    expect do
      Addressable::URI.new(scheme: "http", host: "evil.example:9")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises for an IPv6 address without brackets" do
    expect do
      Addressable::URI.new(scheme: "http", host: "3ffe::1")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when setting the authority" do
    uri = Addressable::URI.parse("http://example.com/")
    expect do
      uri.authority = "a:b:80"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when parsing a URI with two colons in its authority" do
    expect do
      Addressable::URI.parse("http://a:b:80/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when parsing an IPv6 address without brackets" do
    expect do
      Addressable::URI.parse("http://::1/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "still adds brackets when setting the hostname to an IPv6 address" do
    uri = Addressable::URI.parse("http://example.com/")
    uri.hostname = "::1"
    expect(uri.to_s).to eq("http://[::1]/")
  end

  it "still accepts a pct-encoded colon" do
    uri = Addressable::URI.new(scheme: "http", host: "example.com%3A9")
    expect(uri.to_s).to eq("http://example.com%3A9")
    expect(uri.port).to be_nil
  end
end

describe Addressable::URI, "when the userinfo has a delimiter" do
  %w(/ ? # [ ] \\ :).each do |delimiter|
    it "raises when setting a user with #{delimiter.inspect}, and leaves " +
        "the URI unchanged" do
      uri = Addressable::URI.parse("https://api.example.com/v1")
      expect do
        uri.user = "alice#{delimiter}evil.example"
      end.to raise_error(Addressable::URI::InvalidURIError)
      expect(uri.to_s).to eq("https://api.example.com/v1")
    end
  end

  %w(/ ? # [ ] \\).each do |delimiter|
    it "raises when setting a password with #{delimiter.inspect}" do
      uri = Addressable::URI.parse("https://u@api.example.com/")
      expect do
        uri.password = "x#{delimiter}evil.example"
      end.to raise_error(Addressable::URI::InvalidURIError)
      expect(uri.to_s).to eq("https://u@api.example.com/")
    end
  end

  it "raises when setting userinfo whose password has a slash" do
    uri = Addressable::URI.parse("https://api.example.com/")
    expect do
      uri.userinfo = "u:x@evil.example/"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when creating a URI with a slash in the user" do
    expect do
      Addressable::URI.new(
        scheme: "https", host: "api.example.com", user: "alice@evil.example/"
      )
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when setting an authority with a backslash in the userinfo" do
    uri = Addressable::URI.parse("https://api.example.com/")
    expect do
      uri.authority = "a\\b@api.example.com"
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when parsing a URI with a backslash in the userinfo" do
    # Browsers read a backslash as a slash in an http URI, so they would
    # take the host from before it.
    expect do
      Addressable::URI.parse("http://a\\b@example.com/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "accepts a colon in the password" do
    uri = Addressable::URI.parse("https://api.example.com/")
    uri.userinfo = "u:p:w"
    reparsed = Addressable::URI.parse(uri.to_s)
    expect([reparsed.user, reparsed.password]).to eq(["u", "p:w"])
  end

  it "accepts an @ in the user, which reads the same once serialized" do
    # RFC 3986 doesn't allow it, but the last @ ends the userinfo, as
    # browsers also read it.
    uri = Addressable::URI.parse("https://api.example.com/")
    uri.user = "me@example.com"
    reparsed = Addressable::URI.parse(uri.to_s)
    expect([reparsed.user, reparsed.host]).to eq(
      ["me@example.com", "api.example.com"]
    )
  end

  it "still parses a URI with an unencoded email address as the user" do
    uri = Addressable::URI.parse("http://me@example.com:pw@host.example/")
    expect([uri.user, uri.password, uri.host]).to eq(
      ["me@example.com", "pw", "host.example"]
    )
  end

  it "accepts a space or a line break in the user" do
    # RFC 3986 doesn't allow either. Neither changes the host, and
    # #request_uri, not the userinfo, is what an HTTP request line uses.
    uri = Addressable::URI.parse("https://api.example.com/")
    uri.user = "a b\r\nc"
    expect(uri.user).to eq("a b\r\nc")
    expect(uri.host).to eq("api.example.com")
  end

  it "accepts pct-encoded delimiters" do
    uri = Addressable::URI.parse("https://api.example.com/")
    uri.user = "alice%40evil.example%2F"
    expect(Addressable::URI.parse(uri.to_s).host).to eq("api.example.com")
  end

  {
    "mailto:me@example.com" => "me@example.com",
    "mailto:a\\b@example.com?subject=a/b" => "a\\b@example.com",
    "acct:bob@example.com" => "bob@example.com"
  }.each do |input, path|
    it "doesn't check the address in #{input}, which is in the path" do
      uri = Addressable::URI.parse(input)
      expect(uri.user).to be_nil
      expect(uri.path).to eq(path)
    end
  end

  it "still gives a mailto URI for an email address in heuristic_parse" do
    expect(Addressable::URI.heuristic_parse("me@example.com").to_s).to eq(
      "mailto:me@example.com"
    )
  end
end

describe Addressable::URI, "when given a port" do
  let(:largest) { Addressable::URI.send(:const_get, :LARGEST_PORT) }

  it "takes the largest port from the largest integer without a bignum" do
    require "rbconfig/sizeof"
    if defined?(RbConfig::LIMITS)
      expect(largest).to eq(RbConfig::LIMITS["FIXNUM_MAX"])
    else
      # Rubies before 2.5 don't have RbConfig::LIMITS.
      expect(largest).to eq((1 << (0.size * 8 - 2)) - 1)
    end
  end

  it "keeps a port up to the largest integer without a bignum" do
    uri = Addressable::URI.parse("x://h.example:#{largest}/")
    expect(uri.port).to eq(largest)
  end

  it "raises for a port above the largest integer without a bignum" do
    expect do
      Addressable::URI.parse("x://h.example:#{largest + 1}/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises for a long port without converting it" do
    allow_any_instance_of(String).to receive(:to_i).and_wrap_original do |to_i, *args|
      raise "port number exceeded max size" if to_i.receiver.size > 100
      to_i.call(*args)
    end
    input = "x://h.example:" + ("9" * 1_000_000) + "/"
    expect do
      Addressable::URI.parse(input)
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "reads a port after its leading zeros" do
    uri = Addressable::URI.parse("x://h.example:" + ("0" * 1_000_000) + "80/")
    expect(uri.port).to eq(80)
    expect(Addressable::URI.parse("http://h.example:00080/").port).to eq(80)
  end

  it "still gives no port for a port of zero" do
    expect(Addressable::URI.parse("http://h.example:0/").port).to be_nil
    expect(Addressable::URI.parse("http://h.example:000/").port).to be_nil
  end

  it "raises for an Integer port above the largest integer without a bignum" do
    uri = Addressable::URI.parse("x://h.example/")
    expect { uri.port = largest + 1 }.to raise_error(
      Addressable::URI::InvalidURIError
    )
    expect { uri.port = 10**1000 }.to raise_error(
      Addressable::URI::InvalidURIError
    )
  end

  Addressable::URI.port_mapping.each_key do |scheme|
    it "keeps port 65535 in a #{scheme} URI" do
      uri = Addressable::URI.parse("#{scheme}://h.example:65535/")
      expect(uri.port).to eq(65535)
    end

    it "raises for a port above 65535 in a #{scheme} URI" do
      expect do
        Addressable::URI.parse("#{scheme}://h.example:65536/")
      end.to raise_error(Addressable::URI::InvalidURIError)
    end
  end

  it "raises for a port above 65535 in a scheme written in uppercase" do
    expect do
      Addressable::URI.parse("HTTP://h.example:70000/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises for a port above 65535 in an ssh+svn URI" do
    expect do
      Addressable::URI.parse("ssh+svn://h.example:70000/")
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "keeps a port above 65535 in a URI with another scheme" do
    expect(Addressable::URI.parse("x://h.example:70000/").port).to eq(70000)
    expect(Addressable::URI.parse("//h.example:70000/").port).to eq(70000)
  end

  it "raises when the scheme set later doesn't allow the port" do
    uri = Addressable::URI.new(host: "h.example", port: 70000)
    expect { uri.scheme = "http" }.to raise_error(
      Addressable::URI::InvalidURIError
    )
    expect do
      Addressable::URI.new(scheme: "https", host: "h.example", port: 70000)
    end.to raise_error(Addressable::URI::InvalidURIError)
  end

  it "raises when the port set later is above 65535" do
    uri = Addressable::URI.parse("http://h.example/")
    expect { uri.port = 65536 }.to raise_error(
      Addressable::URI::InvalidURIError
    )
    expect { uri.port = "70000" }.to raise_error(
      Addressable::URI::InvalidURIError
    )
  end
end
