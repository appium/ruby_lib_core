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

require 'test_helper'
require 'webmock/minitest'

# $ rake test:unit TEST=test/unit/android/device/w3c/event_test.rb
class AppiumLibCoreTest
  module Android
    module Device
      module W3C
        class EventTest < Minitest::Test
          include AppiumLibCoreTest::Mock

          def setup
            @core ||= ::Appium::Core.for(Caps.android)
            @driver ||= android_mock_create_session
          end

          def test_available_log_types
            stub_request(:get, "#{SESSION}/se/log/types")
              .to_return(headers: HEADER, body: { value: %w[logcat server] }.to_json)

            assert_equal %i[logcat server], @driver.logs.available_types
          end

          def test_get_log
            entry = { level: 'INFO', timestamp: 1234, message: 'Device started' }
            stub_request(:post, "#{SESSION}/se/log")
              .with(body: { type: 'logcat' }.to_json)
              .to_return(headers: HEADER, body: { value: [entry] }.to_json)

            entries = @driver.logs.get(:logcat)
            assert_equal 1, entries.size
            assert_instance_of ::Selenium::WebDriver::LogEntry, entries.first
            assert_equal 'INFO', entries.first.level
            assert_equal 1234, entries.first.timestamp
            assert_equal 'Device started', entries.first.message
          end

          def test_incomplete_log_entry_does_not_hide_later_entries
            data = [{ message: 'missing timestamp' }, { timestamp: 1234, message: 'next entry' }]
            stub_request(:post, "#{SESSION}/se/log")
              .with(body: { type: 'logcat' })
              .to_return(headers: HEADER, body: { value: data }.to_json)

            entry = @driver.logs.get(:logcat).last
            assert_equal 'next entry', entry.message
            assert_equal 'UNKNOWN', entry.level
          end

          def test_log_event_rejects_non_hash
            assert_raises(::Appium::Core::Error::ArgumentError) { @driver.logs.event = 'customEvent' }
          end

          def test_log_event
            stub_request(:post, "#{SESSION}/appium/log_event")
              .with(body: { vendor: 'appium', event: 'customEvent' }.to_json)
              .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

            @driver.logs.event vendor: 'appium', event: 'customEvent'

            assert_requested(:post, "#{SESSION}/appium/log_event", times: 1)
          end

          def test_log_event_equal
            stub_request(:post, "#{SESSION}/appium/log_event")
              .with(body: { vendor: 'appium', event: 'customEvent' }.to_json)
              .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

            @driver.logs.event = { vendor: 'appium', event: 'customEvent' }

            assert_requested(:post, "#{SESSION}/appium/log_event", times: 1)
          end

          def test_log_events
            stub_request(:post, "#{SESSION}/appium/events")
              .with(body: {}.to_json)
              .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

            @driver.logs.events

            assert_requested(:post, "#{SESSION}/appium/events", times: 1)
          end

          def test_log_events_with_type
            stub_request(:post, "#{SESSION}/appium/events")
              .with(body: { type: 'commands' }.to_json)
              .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

            @driver.logs.events('commands')

            assert_requested(:post, "#{SESSION}/appium/events", times: 1)
          end
        end # class EventTest
      end # module W3C
    end # module Device
  end # module Android
end # class AppiumLibCoreTest
