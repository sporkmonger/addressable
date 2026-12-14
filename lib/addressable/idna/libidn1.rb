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

require "addressable/idna/core"

# libidn1 implementing IDNA2003
require "idn"

module Addressable
  module IDNA
    module Libidn1
      class << self
        # @deprecated Use {String#unicode_normalize(:nfkc)} instead
        def unicode_normalize_kc(value)
          value.to_s.unicode_normalize(:nfkc)
        end

        extend Gem::Deprecate
        deprecate :unicode_normalize_kc, "String#unicode_normalize(:nfkc)", 2023, 4
      end

      # Labels are converted separately, since libidn fails on a name with an
      # empty label, and a label that can't be converted is kept unchanged.
      def self.to_ascii(value)
        IDNA.utf8(value).split('.', -1).map do |label|
          begin
            IDNA.check_nul!(label)
            label.empty? ? label : IDN::Idna.toASCII(label, IDN::Idna::ALLOW_UNASSIGNED)
          rescue IDN::Idna::IdnaError, InvalidLabel => e
            Addressable::IDNA.strict_mode ? raise(Error.new(e.message)) : label
          end
        end.join('.')
      end

      def self.to_unicode(value)
        IDNA.utf8(value).split('.', -1).map do |label|
          next label if label.empty?
          begin
            IDNA.check_nul!(label)
            decoded = IDN::Idna.toUnicode(label, IDN::Idna::ALLOW_UNASSIGNED)
            IDNA.display_changing?(decoded) ? label : decoded
          rescue IDN::Idna::IdnaError, InvalidLabel => e
            Addressable::IDNA.strict_mode ? raise(Error.new(e.message)) : label
          end
        end.join('.')
      end
    end
  end
end
