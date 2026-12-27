# frozen_string_literal: true

#--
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
#++

module Addressable
  module IDNA
    # All IDNA conversion related errors
    class Error < StandardError; end
    # Input is invalid.
    class PunycodeBadInput < Error; end
    # Output would exceed the space provided.
    class PunycodeBigOutput < Error; end
    # Input needs wider integers to process.
    class PunycodeOverflow < Error; end
    # A label is empty after nameprep, breaks the bidi rule, or has a NUL.
    class InvalidLabel < Error; end

    # The errors .to_ascii raises for a domain name it can't convert (only
    # in strict mode, otherwise the label is kept unchanged).
    CONVERSION_ERRORS = [Error].freeze

    # Characters that change how a label displays without being visible
    # themselves: controls, format characters such as bidi overrides and
    # isolates, and default ignorable code points, including those added to
    # Unicode after the version a backend checks against. A label that
    # decodes to one of them is left as an A-label. Format characters that
    # are also default ignorable are left out of the second set, since Ruby
    # warns about a duplicated range in a character class.
    DISPLAY_CHANGING = /[\p{Cc}\p{Cf}[\p{Default_Ignorable_Code_Point}&&\P{Cf}]]/

    # The label separators of IDNA2003 (Section 3.1 of RFC 3490, since
    # obsoleted by RFC 5890 and RFC 5891). A label that decodes to one of
    # them would display as two labels.
    LABEL_SEPARATORS = /[.\u3002\uFF0E\uFF61]/

    # A host name has only ASCII letters, digits and hyphens, and doesn't
    # start or end with a hyphen. RFC 3987 says to check an IRI's host names
    # with these rules (STD3, section 4.1 of RFC 3490), so a label that
    # decodes to anything else isn't displayed.
    NOT_STD3 = /[\x00-\x2C\x2E\x2F\x3A-\x40\x5B-\x60\x7B-\x7F]|\A-|-\z/

    # A label that decodes to one of these is left as an A-label.
    def self.display_changing?(decoded)
      decoded =~ DISPLAY_CHANGING || decoded =~ LABEL_SEPARATORS || decoded =~ NOT_STD3
    end

    # The C libraries read a NUL as the end of the string and would drop the
    # rest of the label.
    def self.check_nul!(label)
      raise InvalidLabel, "Invalid input: NUL" if label.include?("\0")
    end

    # The value's bytes, read as UTF-8, as the pure-Ruby implementation
    # reads them. idn-ruby crashes when it rejects bytes from a string that
    # isn't tagged as UTF-8. A string in an encoding that isn't
    # ASCII-compatible, such as UTF-16, is left as it is.
    def self.utf8(value)
      return value unless value.encoding.ascii_compatible?
      value.dup.force_encoding(Encoding::UTF_8)
    end

    class << self
      attr_accessor :backend, :strict_mode

      # public interface implemented by all backends
      def to_ascii(value)
        value = value.to_s unless value.is_a?(String)
        backend.to_ascii(value)
      rescue Error
        strict_mode ? raise : value
      end

      def to_unicode(value)
        value = value.to_s unless value.is_a?(String)
        backend.to_unicode(value)
      rescue Error
        strict_mode ? raise : value
      end

      # @deprecated Use {String#unicode_normalize(:nfkc)} instead
      def unicode_normalize_kc(value)
        value.to_s.unicode_normalize(:nfkc)
      end

      extend Gem::Deprecate
      deprecate :unicode_normalize_kc, "String#unicode_normalize(:nfkc)", 2023, 4
    end
  end
end
