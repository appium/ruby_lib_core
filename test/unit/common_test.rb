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

# $ rake test:unit TEST=test/unit/common_test.rb
class AppiumLibCoreTest
  class Common
    class AppiumCoreBaseBridgeTest < Minitest::Test
      include AppiumLibCoreTest::Mock

      def setup
        ::Selenium::WebDriver::Remote::Bridge.element_class = ::Appium::Core::Element
        @bridge = Appium::Core::Base::Bridge.new url: 'http://127.0.0.1:4723'
      end

      RESPONSE_BASE_VALUE = {
        sessionId: '1234567890',
        capabilities: {
          platformName: :android,
          automationName: 'uiautomator2',
          app: 'test/functional/app/ApiDemos-debug.apk',
          platformVersion: '7.1.1',
          deviceName: 'Android Emulator',
          appPackage: 'io.appium.android.apis'
        }
      }.freeze

      CAPS = {
        platformName: :android,
        automationName: 'uiautomator2',
        app: "#{Dir.pwd}/test/functional/app/ApiDemos-debug.apk",
        platformVersion: '7.1.1',
        deviceName: 'Android Emulator',
        'appPackage' => 'io.appium.android.apis',
        'custom_cap' => 'custom_value',
        'custom_cap_2' => {
          'custom_nested_key' => 'custom_value'
        },
        'custom_cap_3' => {
          'custom_nested_key_2' => {
            'custom_nested_key_3' => 'custom_value'
          }
        }
      }.freeze

      APPIUM_PREFIX_CAPS = {
        platformName: :android,
        'appium:automationName' => 'uiautomator2',
        'appium:app' => "#{Dir.pwd}/test/functional/app/ApiDemos-debug.apk",
        'appium:platformVersion' => '7.1.1',
        'appium:deviceName' => 'Android Emulator',
        'appium:appPackage' => 'io.appium.android.apis',
        'appium:custom_cap' => 'custom_value',
        'appium:custom_cap_2' => {
          'custom_nested_key' => 'custom_value'
        },
        'appium:custom_cap_3' => {
          'custom_nested_key_2' => {
            'custom_nested_key_3' => 'custom_value'
          }
        }
      }.freeze

      def test_platform_exposes_selenium_host_platform
        assert_same ::Selenium::WebDriver::Platform, ::Appium::Core::Base.platform
      end

      def test_create_session_w3c
        response = { value: RESPONSE_BASE_VALUE }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .with(body: { capabilities: { alwaysMatch: APPIUM_PREFIX_CAPS, firstMatch: [{}] } }.to_json)
          .to_return(headers: Mock::HEADER, status: 200, body: response)

        _driver = ::Appium::Core.for({ caps: CAPS, appium_lib: {} }).start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
      end

      def test_create_wincore_session_preserves_ms_capabilities
        caps = {
          platformName: 'Windows',
          'appium:automationName' => 'Wincore',
          'appium:ms:waitForAppLaunch' => 15,
          'appium:ms:forcequit' => true
        }
        request = stub_request(:post, 'http://127.0.0.1:4723/session')
                  .with(body: { capabilities: { alwaysMatch: caps, firstMatch: [{}] } })
                  .to_return(headers: Mock::HEADER, body: { value: { sessionId: '123', capabilities: caps } }.to_json)

        Appium::Core.for(capabilities: caps).start_driver

        assert_requested request
      end

      def test_create_session_w3c_with_http_package
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: 'uiautomator2',
              app: 'http://example.com/test.apk.zip',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis'
            }
          }
        }.to_json

        http_caps = {
          platformName: :android,
          automationName: 'uiautomator2',
          app: 'http://example.com/test.apk.zip',
          platformVersion: '7.1.1',
          deviceName: 'Android Emulator',
          appPackage: 'io.appium.android.apis'
        }

        appium_prefix_http_caps = {
          platformName: :android,
          'appium:automationName' => 'uiautomator2',
          'appium:app' => 'http://example.com/test.apk.zip',
          'appium:platformVersion' => '7.1.1',
          'appium:deviceName' => 'Android Emulator',
          'appium:appPackage' => 'io.appium.android.apis'
        }

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .with(body: { capabilities: { alwaysMatch: appium_prefix_http_caps, firstMatch: [{}] } }.to_json)
          .to_return(headers: Mock::HEADER, status: 200, body: response)

        core = ::Appium::Core.for({ caps: http_caps, appium_lib: {} })
        core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)

        assert_equal 'http://example.com/test.apk.zip', core.caps[:app]
      end

      def test_add_appium_prefix_already_have_appium_prefix
        cap = {
          platformName: :ios,
          'webSocketUrl' => true,
          automationName: 'XCUITest',
          'appium:app' => 'test/functional/app/UIKitCatalog-iphonesimulator.zip',
          platformVersion: '11.4',
          deviceName: 'iPhone Simulator',
          useNewWDA: true,
          some_capability1: 'some_capability1',
          someCapability2: '',
          'some_capability3' => 'string_shold_keep',
          'some_capability4' => {
            'nested_key1' => 1,
            nested_key2: 2
          }
        }
        base_caps = Appium::Core::Base::Capabilities.new cap

        assert_equal base_caps[:platformName], :ios
        assert_nil base_caps['platformName']

        expected = {
          'platformName' => :ios,
          'webSocketUrl' => true,
          'automationName' => 'XCUITest',
          'appium:app' => 'test/functional/app/UIKitCatalog-iphonesimulator.zip',
          'platformVersion' => '11.4',
          'deviceName' => 'iPhone Simulator',
          'useNewWDA' => true,
          'some_capability1' => 'some_capability1',
          'someCapability2' => '',
          'some_capability3' => 'string_shold_keep',
          'some_capability4' => { 'nested_key1' => 1, 'nested_key2' => 2 }
        }
        assert_equal expected, base_caps.as_json

        caps_with_appium = @bridge.add_appium_prefix(base_caps)

        expected = {
          platformName: :ios,
          'webSocketUrl' => true,
          'appium:automationName' => 'XCUITest',
          'appium:app' => 'test/functional/app/UIKitCatalog-iphonesimulator.zip',
          'appium:platformVersion' => '11.4',
          'appium:deviceName' => 'iPhone Simulator',
          'appium:useNewWDA' => true,
          'appium:some_capability1' => 'some_capability1',
          'appium:someCapability2' => '',
          'appium:some_capability3' => 'string_shold_keep',
          'appium:some_capability4' => {
            'nested_key1' => 1,
            nested_key2: 2
          }
        }
        assert_equal expected, caps_with_appium.__send__(:capabilities)

        expected = {
          'platformName' => :ios,
          'webSocketUrl' => true,
          'appium:automationName' => 'XCUITest',
          'appium:app' => 'test/functional/app/UIKitCatalog-iphonesimulator.zip',
          'appium:platformVersion' => '11.4',
          'appium:deviceName' => 'iPhone Simulator',
          'appium:useNewWDA' => true,
          'appium:some_capability1' => 'some_capability1',
          'appium:someCapability2' => '',
          'appium:some_capability3' => 'string_shold_keep',
          'appium:some_capability4' => {
            'nested_key1' => 1,
            'nested_key2' => 2
          }
        }
        # for testing
        assert_equal expected, caps_with_appium.as_json
      end

      def test_standard_capability_names_on_the_wire
        caps = { platform_name: 'Android', 'accept_insecure_certs' => true, automationName: 'UiAutomator2' }
        core = Appium::Core.for(capabilities: caps)

        assert_equal :android, core.device
        assert_equal(
          { 'platformName' => 'Android', 'acceptInsecureCerts' => true, 'appium:automationName' => 'UiAutomator2' },
          @bridge.add_appium_prefix(core.caps).as_json
        )
      end

      def test_chrome_preferences_preserve_underscores_in_symbol_keys
        # ChromeDriver expects download.default_directory, not download.defaultDirectory.
        # convert_key must preserve nested Symbol keys when serializing capabilities.
        caps = Appium::Core::Base::Capabilities.new(
          chromeOptions: { prefs: { 'download.default_directory': '/tmp/downloads' } }
        )

        serialized = JSON.parse(@bridge.add_appium_prefix(caps).to_json)

        assert_equal(
          { 'appium:chromeOptions' => { 'prefs' => { 'download.default_directory' => '/tmp/downloads' } } },
          serialized
        )
      end

      def test_add_appium_prefix_has_no_parameter
        cap = {}
        base_caps = Appium::Core::Base::Capabilities.new cap
        expected = {}

        assert_equal expected, @bridge.add_appium_prefix(base_caps).__send__(:capabilities)
      end
    end
  end
end
