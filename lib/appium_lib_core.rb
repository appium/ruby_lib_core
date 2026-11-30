# frozen_string_literal: true

# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

require 'selenium-webdriver'

require_relative 'appium_lib_core/version'
require_relative 'appium_lib_core/common'
require_relative 'appium_lib_core/driver'
require_relative 'appium_lib_core/device'
require_relative 'appium_lib_core/element'
require_relative 'appium_lib_core/support/event_firing_bridge'

module Appium
  module Core
    FINDER_MUTEX = Mutex.new
    private_constant :FINDER_MUTEX

    # Register a process-wide finder alias for driver and element searches.
    # The server driver must support the locator strategy. Registering the same
    # mapping again is safe. An existing alias cannot be reassigned.
    #
    # @example
    #   Appium::Core.register_finder(:widget, '-vendor widget')
    #   driver.find_element(widget: 'Save')
    #
    # @param name [Symbol] Ruby finder alias
    # @param strategy [String] locator strategy sent to the server
    # @return [void]
    def self.register_finder(name, strategy)
      raise ArgumentError, 'name must be a Symbol' unless name.is_a?(Symbol)
      raise ArgumentError, 'strategy must be a non-empty String' unless strategy.is_a?(String) && !strategy.empty?

      context = ::Selenium::WebDriver::SearchContext
      FINDER_MUTEX.synchronize do
        existing = context.finders[name]
        return if existing == strategy

        raise ArgumentError, "Finder #{name.inspect} already maps to #{existing.inspect}" if existing

        context.extra_finders = (context.extra_finders || {}).merge(name => strategy.dup.freeze)
      end
      nil
    end

    # @see Appium::Core::Driver.for
    def self.for(opts = {})
      Core::Driver.for(opts)
    end
  end
end
