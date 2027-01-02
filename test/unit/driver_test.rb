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
require 'minitest/mock'
require 'webmock/minitest'

class AppiumLibCoreTest
  class DriverTest < Minitest::Test
    include AppiumLibCoreTest::Mock

    def setup
      @core ||= ::Appium::Core.for(Caps.android)
    end

    class ExampleDriver
      # for test
      attr_reader :core

      def initialize(opts)
        @core = ::Appium::Core.for(opts)
      end
    end

    def test_with_caps
      opts = { caps: { automationName: 'xcuitest' } }
      driver = ExampleDriver.new(opts)
      refute_nil driver
      assert_equal driver.core.caps[:automationName], 'xcuitest'
    end

    def test_capability_keys_require_a_string_or_symbol
      caps = ::Appium::Core::Base::Capabilities.new(1 => 'value')
      assert_raises(::Appium::Core::Error::ArgumentError) { caps.as_json }
    end

    def test_server_version_with_and_without_an_available_server
      core = ::Appium::Core.for(Caps.android)
      assert_empty core.appium_server_version
      core.attach_to('1234567890', url: NOSESSION, platform_name: 'Android', automation_name: 'UiAutomator2')
      status = { 'build' => { 'version' => '4.0' } }
      stub_request(:get, "#{NOSESSION}/status").to_return(headers: HEADER, body: { value: status }.to_json)
      assert_equal status, core.appium_server_version
      stub_request(:get, "#{NOSESSION}/status").to_timeout
      assert_empty core.appium_server_version
    end

    def test_attach_reports_session_creation_failure
      core = ::Appium::Core::Driver.new
      ::Appium::Core::Base::Driver.stub(:new, ->(**) { raise Errno::ECONNREFUSED }) do
        error = assert_raises(::Appium::Core::Error::SessionNotCreatedError) do
          core.attach_to('session', url: NOSESSION, platform_name: 'iOS', automation_name: 'XCUITest')
        end
        assert_includes error.message, NOSESSION
      end
    end

    def test_start_driver_reports_the_unreachable_server
      core = ::Appium::Core.for(Caps.android)
      stub_request(:post, "#{NOSESSION}/session").to_raise(Errno::ECONNREFUSED)
      error = assert_raises(RuntimeError) { core.start_driver }
      assert_includes error.message, NOSESSION
    end

    def test_with_capabilities
      opts = { capabilities: { automationName: 'xcuitest' } }
      driver = ExampleDriver.new(opts)
      refute_nil driver
      assert_equal driver.core.caps[:automationName], 'xcuitest'
    end

    def test_with_caps_and_appium_lib
      opts = { 'caps' => { 'automationName': 'xcuitest' }, appium_lib: {} }
      driver = ExampleDriver.new(opts)
      refute_nil driver
      assert_nil driver.core.caps[:automationName]
    end

    def test_verify_appium_core_base_capabilities_create_capabilities
      caps = ::Appium::Core::Base::Capabilities.new(platformName: 'ios',
                                                    platformVersion: '11.4',
                                                    automationName: 'XCUITest',
                                                    deviceName: 'iPhone Simulator',
                                                    app: 'test/functional/app/UIKitCatalog-iphonesimulator.zip',
                                                    some_capability1: 'some_capability1',
                                                    someCapability2: 'someCapability2')

      caps_with_json = JSON.parse(caps.to_json)
      assert_equal 'ios', caps_with_json['platformName']
      assert_equal '11.4', caps_with_json['platformVersion']
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps_with_json['app']
      assert_equal 'XCUITest', caps_with_json['automationName']
      assert_equal 'iPhone Simulator', caps_with_json['deviceName']
      assert_equal 'some_capability1', caps_with_json['some_capability1']
      assert_equal 'someCapability2', caps_with_json['someCapability2']

      assert_equal 'ios', caps[:platformName]
      assert_equal '11.4', caps[:platformVersion]
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps[:app]
      assert_equal 'XCUITest', caps[:automationName]
      assert_equal 'iPhone Simulator', caps[:deviceName]
      assert_equal 'some_capability1', caps[:some_capability1]
      assert_equal 'someCapability2', caps[:someCapability2]
    end

    def test_verify_appium_core_base_capabilities_create_capabilities_with_caps_hash
      caps = ::Appium::Core::Base::Capabilities.new(platformName: 'ios',
                                                    'appium:platformVersion': '11.4',
                                                    'appium:automationName': 'XCUITest',
                                                    'appium:app': 'test/functional/app/UIKitCatalog-iphonesimulator.zip')

      caps_with_json = JSON.parse(caps.to_json)
      assert_equal 'ios', caps_with_json['platformName']
      assert_equal 'XCUITest', caps_with_json['appium:automationName']
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps_with_json['appium:app']

      assert_equal 'ios', caps[:platformName]
      assert_equal 'XCUITest', caps[:'appium:automationName']
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps[:'appium:app']
    end

    def test_verify_appium_core_base_capabilities_create_capabilities_with_caps_string
      caps = ::Appium::Core::Base::Capabilities.new('platformName' => 'ios',
                                                    'appium:platformVersion' => '11.4',
                                                    'appium:automationName' => 'XCUITest',
                                                    'appium:app' => 'test/functional/app/UIKitCatalog-iphonesimulator.zip')

      caps_with_json = JSON.parse(caps.to_json)
      assert_equal 'ios', caps_with_json['platformName']
      assert_equal 'XCUITest', caps_with_json['appium:automationName']
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps_with_json['appium:app']

      assert_equal 'ios', caps['platformName']
      assert_equal 'XCUITest', caps['appium:automationName']
      assert_equal 'test/functional/app/UIKitCatalog-iphonesimulator.zip', caps['appium:app']
    end

    def test_removed_wait_option_does_not_set_session_timeout
      opts = Caps.android
      opts[:appium_lib][:wait] = 30
      @core = ::Appium::Core.for(opts)
      driver = android_mock_create_session_w3c

      assert_not_requested(:post, "#{SESSION}/timeouts")

      stub_request(:post, "#{SESSION}/timeouts")
        .with(body: { implicit: 30_000 }.to_json)
        .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

      driver.manage.timeouts.implicit_wait = 30

      assert_requested(:post, "#{SESSION}/timeouts", body: { implicit: 30_000 }.to_json, times: 1)
    end

    def test_default_timeout_for_http_client
      driver = android_mock_create_session

      assert_equal 999_999, @core.http_client.open_timeout
      assert_equal 999_999, @core.http_client.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert @core.direct_connect
      assert_equal 'http', uri.scheme
      assert_equal '127.0.0.1', uri.host
      assert_equal 4723, uri.port
      assert_equal '/', uri.path
    end

    def test_http_client
      client = ::Appium::Core::Base::Http::Default.new
      assert client.instance_variable_defined? :@additional_headers
    end

    def test_default_timeout_for_http_client_with_direct
      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              directConnectProtocol: 'http',
              directConnectHost: '1.1.1.1',
              directConnectPort: '8888',
              directConnectPath: '/wd/hub'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct.call(core)

      assert_equal 999_999, driver.send(:bridge).http.open_timeout
      assert_equal 999_999, driver.send(:bridge).http.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert core.direct_connect
      assert_equal 'http', uri.scheme
      assert_equal '1.1.1.1', uri.host
      assert_equal 8888, uri.port
      assert_equal '/wd/hub/', uri.path
    end

    def test_default_timeout_for_http_client_with_direct_appium_prefix
      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              'appium:directConnectProtocol' => 'https',
              # Not the best, but to include tests with host name
              'appium:directConnectHost' => 'appium.io',
              'appium:directConnectPort' => '8888',
              'appium:directConnectPath' => '/wd/hub'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        stub_request(:post, 'https://appium.io:8888/wd/hub/session/1234567890/timeouts')
          .with(body: { implicit: 30_000 }.to_json)
          .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

        driver = Socket.stub(:getaddrinfo, [['AF_INET', 0, 'appium.io', '192.0.2.1']]) { core.start_driver }

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct.call(core)

      assert_equal 999_999, driver.send(:bridge).http.open_timeout
      assert_equal 999_999, driver.send(:bridge).http.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert core.direct_connect
      assert_equal 'https', uri.scheme
      assert_equal 'appium.io', uri.host
      assert_equal 8888, uri.port
      assert_equal '/wd/hub/', uri.path
    end

    def test_default_timeout_for_http_client_with_direct_appium_prefix_prior_than_non_prefix
      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              'appium:directConnectProtocol' => 'http',
              'appium:directConnectHost' => '1.1.1.1',
              'appium:directConnectPort' => '8888',
              'appium:directConnectPath' => '/wd/hub',
              directConnectProtocol: 'https',
              directConnectHost: 'non-appium-localhost',
              directConnectPort: '8889',
              directConnectPath: '/non/appium/wd/hub'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct.call(core)

      assert_equal 999_999, driver.send(:bridge).http.open_timeout
      assert_equal 999_999, driver.send(:bridge).http.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert core.direct_connect
      assert_equal 'http', uri.scheme
      assert_equal '1.1.1.1', uri.host
      assert_equal 8888, uri.port
      assert_equal '/wd/hub/', uri.path
    end

    def test_direct_connect_loopback_host_falls_back_to_original_url
      response = {
        value: {
          sessionId: '1234567890',
          capabilities: {
            platformName: :android,
            automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
            app: 'test/functional/app/ApiDemos-debug.apk',
            platformVersion: '7.1.1',
            deviceName: 'Android Emulator',
            appPackage: 'io.appium.android.apis',
            appActivity: 'io.appium.android.apis.ApiDemos',
            someCapability: 'some_capability',
            directConnectProtocol: 'http',
            directConnectHost: 'localhost',
            directConnectPort: '8888',
            directConnectPath: '/wd/hub'
          }
        }
      }.to_json

      stub_request(:post, 'http://127.0.0.1:4723/session')
        .to_return(headers: HEADER, status: 200, body: response)

      core = ::Appium::Core.for(Caps.android_direct)
      driver = core.start_driver

      uri = driver.send(:bridge).http.send(:server_url)
      assert_equal 'http', uri.scheme
      assert_equal '127.0.0.1', uri.host
      assert_equal 4723, uri.port
      assert_equal '/', uri.path

      assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
    end

    def test_direct_connect_dns_timeout_falls_back_to_original_url
      response = {
        value: {
          sessionId: '1234567890',
          capabilities: {
            platformName: :android,
            automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
            app: 'test/functional/app/ApiDemos-debug.apk',
            platformVersion: '7.1.1',
            deviceName: 'Android Emulator',
            appPackage: 'io.appium.android.apis',
            appActivity: 'io.appium.android.apis.ApiDemos',
            someCapability: 'some_capability',
            directConnectProtocol: 'http',
            directConnectHost: 'slow.example.internal',
            directConnectPort: '8888',
            directConnectPath: '/wd/hub'
          }
        }
      }.to_json

      stub_request(:post, 'http://127.0.0.1:4723/session')
        .to_return(headers: HEADER, status: 200, body: response)

      Socket.stub(:getaddrinfo, ->(*) { raise Timeout::Error }) do
        core = ::Appium::Core.for(Caps.android_direct)
        driver = core.start_driver

        uri = driver.send(:bridge).http.send(:server_url)
        assert_equal 'http', uri.scheme
        assert_equal '127.0.0.1', uri.host
        assert_equal 4723, uri.port

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        assert_not_requested(:post, 'http://slow.example.internal:8888/wd/hub/session/1234567890/timeouts')
      end
    end

    def test_direct_connect_rejects_ipv4_mapped_ipv6_disallowed_addresses
      %w[::ffff:127.0.0.1 ::ffff:169.254.169.254 ::ffff:0.0.0.0 ::ffff:224.0.0.1].each do |host|
        direct = ::Appium::Core::DirectConnections.new(
          'directConnectProtocol' => 'https',
          'directConnectHost' => host,
          'directConnectPort' => 443,
          'directConnectPath' => '/wd/hub'
        )
        refute direct.valid?, "Expected IPv4-mapped IPv6 address #{host} to be rejected"
      end

      allowed = ::Appium::Core::DirectConnections.new(
        'directConnectProtocol' => 'https',
        'directConnectHost' => '::ffff:1.1.1.1',
        'directConnectPort' => 443,
        'directConnectPath' => '/wd/hub'
      )
      assert allowed.valid?

      # Deprecated IPv4-compatible IPv6 addresses are not IPv4-mapped and keep existing behavior
      ipv4_compat = ::Appium::Core::DirectConnections.new(
        'directConnectProtocol' => 'https',
        'directConnectHost' => '::127.0.0.1',
        'directConnectPort' => 443,
        'directConnectPath' => '/wd/hub'
      )
      assert ipv4_compat.valid?
    end

    def test_default_timeout_for_http_client_with_direct_no_path
      android_mock_create_session_w3c_direct_no_path = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              directConnectProtocol: 'http',
              directConnectHost: '1.1.1.1',
              directConnectPort: '8888'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct_no_path.call(core)

      assert_equal 999_999, driver.send(:bridge).http.open_timeout
      assert_equal 999_999, driver.send(:bridge).http.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert core.direct_connect
      assert_equal 'http', uri.scheme
      assert_equal '127.0.0.1', uri.host
      assert_equal 4723, uri.port
      assert_equal '/', uri.path
    end

    def test_default_timeout_for_http_client_with_direct_no_supported_client
      android_mock_create_session_w3c_direct_default_client = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              directConnectProtocol: 'http',
              directConnectHost: '1.1.1.1',
              directConnectPort: '8888',
              directConnectPath: '/wd/hub'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver http_client_ops: { http_client: Selenium::WebDriver::Remote::Http::Default.new }

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct_default_client.call(core)

      default_http_client = Selenium::WebDriver::Remote::Http::Default.new
      assert_equal default_http_client.open_timeout, driver.send(:bridge).http.open_timeout
      assert_equal default_http_client.read_timeout, driver.send(:bridge).http.read_timeout
      uri = driver.send(:bridge).http.send(:server_url)
      assert core.direct_connect
      assert_equal 'http', uri.scheme
      assert_equal '127.0.0.1', uri.host
      assert_equal 4723, uri.port
      assert_equal '/', uri.path
    end

    def test_default_timeout_for_http_client_with_enable_idempotency_header_false
      def _android_mock_create_session_w3c(core)
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      caps = Caps.android
      caps[:appium_lib][:enable_idempotency_header] = false
      core = ::Appium::Core.for(caps)
      driver = _android_mock_create_session_w3c(core)

      assert driver.send(:bridge).http.is_a?(::Appium::Core::Base::Http::Default)
      assert_equal({}, driver.send(:bridge).http.additional_headers)
      assert_equal 999_999, driver.send(:bridge).http.open_timeout
      assert_equal 999_999, driver.send(:bridge).http.read_timeout
    end

    def test_default_timeout_for_http_client_with_custom_http_client
      def _android_mock_create_session_w3c_with_custom_http_client(core)
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver http_client_ops: { http_client: Selenium::WebDriver::Remote::Http::Default.new }

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      caps = Caps.android
      core = ::Appium::Core.for(caps)
      driver = _android_mock_create_session_w3c_with_custom_http_client(core)

      # No @additional_headers case
      assert driver.send(:bridge).http.is_a?(::Selenium::WebDriver::Remote::Http::Default)
      assert_equal(false, driver.send(:bridge).http.instance_variable_defined?(:@additional_headers))
    end

    # https://www.w3.org/TR/webdriver1/
    def test_search_context_in_element_class
      assert_equal(
        {
          class: 'class name',
          class_name: 'class name',
          css: 'css selector',                    # Defined in W3C spec
          id: 'id',
          link: 'link text',                      # Defined in W3C spec
          link_text: 'link text',                 # Defined in W3C spec
          name: 'name',
          partial_link_text: 'partial link text', # Defined in W3C spec
          relative: 'relative',                   # Defined in Selenium
          tag_name: 'tag name',                   # Defined in W3C spec
          xpath: 'xpath',                         # Defined in W3C spec
          accessibility_id: 'accessibility id',
          image: '-image',
          custom: '-custom',
          android_class_chain: '-android class chain',
          android_predicate_string: '-android predicate string',
          uiautomator: '-android uiautomator',
          text: 'text',
          viewtag: '-android viewtag',
          data_matcher: '-android datamatcher',
          view_matcher: '-android viewmatcher',
          predicate: '-ios predicate string',
          class_chain: '-ios class chain',
          windows_uiautomation: '-windows uiautomation'
        },
        ::Appium::Core::Element::FINDERS.merge(::Selenium::WebDriver::SearchContext.extra_finders)
      )
    end

    def test_android_locators_in_driver_and_element_searches
      driver = android_mock_create_session_w3c
      element = { ::Appium::Core::Element::ELEMENT_KEY => 'parent' }
      [
        [:android_class_chain, '-android class chain', '**/android.widget.Button'],
        [:android_predicate_string, '-android predicate string', "text == 'Animation'"],
        [:text, 'text', 'Animation']
      ].each do |locator, strategy, selector|
        body = { using: strategy, value: selector }
        stub_request(:post, "#{SESSION}/element")
          .with(body: body)
          .to_return(headers: HEADER, body: { value: element }.to_json)
        stub_request(:post, "#{SESSION}/element/parent/elements")
          .with(body: body)
          .to_return(headers: HEADER, body: { value: [] }.to_json)

        parent = driver.find_element(locator, selector)
        assert_equal 'parent', parent.id
        assert_empty parent.find_elements(locator, selector)
      end
    end

    def test_attach_to_an_existing_session
      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              app: 'test/functional/app/ApiDemos-debug.apk',
              platformVersion: '7.1.1',
              deviceName: 'Android Emulator',
              appPackage: 'io.appium.android.apis',
              appActivity: 'io.appium.android.apis.ApiDemos',
              someCapability: 'some_capability',
              directConnectProtocol: 'http',
              directConnectHost: '1.1.1.1',
              directConnectPort: '8888',
              directConnectPath: '/wd/hub'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for(Caps.android_direct)
      driver = android_mock_create_session_w3c_direct.call(core)

      attached_driver = ::Appium::Core::Driver.attach_to(
        driver.session_id,
        url: 'http://127.0.0.1:4723', automation_name: 'UiAutomator2', platform_name: 'Android'
      )

      assert_equal driver.session_id, attached_driver.session_id
      # base session
      assert driver.respond_to?(:current_activity)
      assert_equal driver.capabilities['automationName'], ENV['APPIUM_DRIVER'] || 'uiautomator2'

      # to check the extend_for if the new driver instance also has the expected method for Android
      assert attached_driver.respond_to?(:current_activity)
      assert_equal attached_driver.capabilities['automationName'], 'UiAutomator2'
    end

    def test_listener_default
      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              deviceName: 'Android Emulator'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for capabilities: Caps.android[:capabilities]
      assert_nil core.listener
      driver = android_mock_create_session_w3c_direct.call(core)

      assert_equal driver.send(:bridge).class, Appium::Core::Base::Bridge
      assert_equal driver.instance_variable_get(:@wait_timeout), 30
      assert !driver.send(:bridge).respond_to?(:driver)
    end

    def test_listener_with_custom_listener_element
      custom_listener = ::Selenium::WebDriver::Support::AbstractEventListener.new

      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              deviceName: 'Android Emulator'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for capabilities: Caps.android[:capabilities], appium_lib: {
        wait_timeout: 500, listener: custom_listener
      }
      driver = android_mock_create_session_w3c_direct.call(core)

      assert_equal core.listener, custom_listener
      assert_equal driver.send(:bridge).class, Appium::Support::EventFiringBridge
      assert_equal driver.send(:bridge).send(:driver).class, Appium::Core::Base::Driver
      assert_equal driver.send(:bridge).send(:driver).instance_variable_get(:@wait_timeout), 500
      # To check if the 'driver' instance has the Android specific method
      assert driver.send(:bridge).send(:driver).respond_to? :current_activity
    end

    def test_listener_with_custom_listener_elements
      custom_listener = ::Selenium::WebDriver::Support::AbstractEventListener.new

      android_mock_create_session_w3c_direct = lambda do |core|
        response = {
          value: {
            sessionId: '1234567890',
            capabilities: {
              platformName: :android,
              automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
              deviceName: 'Android Emulator'
            }
          }
        }.to_json

        stub_request(:post, 'http://127.0.0.1:4723/session')
          .to_return(headers: HEADER, status: 200, body: response)

        driver = core.start_driver

        assert_requested(:post, 'http://127.0.0.1:4723/session', times: 1)
        driver
      end

      core = ::Appium::Core.for capabilities: Caps.android[:capabilities], appium_lib: {
        wait_timeout: 500, listener: custom_listener
      }
      driver = android_mock_create_session_w3c_direct.call(core)

      # element
      stub_request(:post, "#{SESSION}/element")
        .with(body: { using: 'id', value: 'example' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: { ::Appium::Core::Element::ELEMENT_KEY => 'element_id_parent' }, sessionId: SESSION, status: 0
        }.to_json)
      el = driver.find_element id: 'example'
      assert_requested :post, "#{SESSION}/element", times: 1
      assert_equal ::Appium::Core::Element, el.class

      # No W3C, but can call via '::Appium::Core::Element'
      stub_request(:get, "#{SESSION}/element/element_id_parent/displayed")
        .to_return(headers: HEADER, status: 200, body: { value: {} }.to_json)
      el.displayed?
      assert_requested :get, "#{SESSION}/element/element_id_parent/displayed", times: 1
      assert_equal ::Appium::Core::Element, el.class

      stub_request(:post, "#{SESSION}/element/element_id_parent/element")
        .with(body: { using: 'id', value: 'example2' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: { ::Appium::Core::Element::ELEMENT_KEY => 'element_id_children' }, sessionId: SESSION, status: 0
        }.to_json)
      c_el = el.find_element id: 'example2'
      assert_requested :post, "#{SESSION}/element/element_id_parent/element", times: 1
      assert_equal ::Appium::Core::Element, c_el.class

      # elements
      stub_request(:post, "#{SESSION}/elements")
        .with(body: { using: 'id', value: 'example' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: [{ ::Appium::Core::Element::ELEMENT_KEY => 'element_id_parent' }], sessionId: SESSION, status: 0
        }.to_json)
      els = driver.find_elements id: 'example'
      assert_requested :post, "#{SESSION}/elements", times: 1
      assert_equal ::Appium::Core::Element, els.first.class

      stub_request(:post, "#{SESSION}/element/element_id_parent/elements")
        .with(body: { using: 'id', value: 'example2' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: [{ ::Appium::Core::Element::ELEMENT_KEY => 'element_id_children' }],
          sessionId: SESSION, status: 0
        }.to_json)
      c_el = els.first.find_elements id: 'example2'
      assert_requested :post, "#{SESSION}/element/element_id_parent/elements", times: 1
      assert_equal ::Appium::Core::Element, c_el.first.class
    end

    BIDI_URL = 'ws://127.0.0.1:4723/bidi/1234567890'

    class FakeBiDiConnection
      attr_reader :sent, :callbacks, :close_count

      def initialize(*replies)
        @replies = replies
        @sent = []
        @callbacks = Hash.new { |callbacks, event| callbacks[event] = [] }
        @close_count = 0
      end

      def send_cmd(**payload)
        @sent << payload
        @replies.shift
      end

      def add_callback(event, &block)
        @callbacks[event] << block
        block.object_id
      end

      def remove_callback(event, id)
        @callbacks[event].reject! { |callback| callback.object_id == id }
      end

      def close
        @close_count += 1
      end
    end

    def stub_bidi_session(returned_web_socket_url)
      capabilities = {
        platformName: :android,
        automationName: ENV['APPIUM_DRIVER'] || 'uiautomator2',
        deviceName: 'Android Emulator',
        webSocketUrl: returned_web_socket_url
      }.compact

      stub_request(:post, 'http://127.0.0.1:4723/session')
        .to_return(headers: HEADER, status: 200,
                   body: { value: { sessionId: '1234567890', capabilities: capabilities } }.to_json)
      stub_request(:delete, SESSION)
        .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)
    end

    def start_bidi_driver(connection, **appium_lib)
      core = ::Appium::Core.for capabilities: Caps.android[:capabilities].merge('webSocketUrl' => true),
                                appium_lib: appium_lib
      opened_urls = []
      open_connection = lambda do |url:|
        opened_urls << url
        connection
      end

      driver = ::Selenium::WebDriver::WebSocketConnection.stub(:new, open_connection) { core.start_driver }
      [driver, opened_urls]
    end

    def test_bidi_connection_opens_from_returned_web_socket_url
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, opened_urls = start_bidi_driver(connection)

      assert_equal [BIDI_URL], opened_urls
      assert_equal ::Appium::Core::Base::Bridge, driver.send(:bridge).class
      assert_instance_of ::Selenium::WebDriver::BiDi, driver.bidi

      driver.quit

      assert_requested :delete, SESSION, times: 1
      assert_equal 1, connection.close_count
    end

    def test_bidi_raises_when_session_returns_no_web_socket_url
      [nil, true].each do |returned_web_socket_url|
        stub_bidi_session(returned_web_socket_url)
        driver, opened_urls = start_bidi_driver(FakeBiDiConnection.new)

        assert_empty opened_urls
        error = assert_raises(::Selenium::WebDriver::Error::WebDriverError) { driver.bidi }
        assert_equal 'BiDi must be enabled by providing webSocketUrl capability to true', error.message

        driver.quit
      end
    end

    def test_bidi_connection_error_survives_session_cleanup_failure
      stub_bidi_session(BIDI_URL)
      stub_request(:delete, SESSION).to_timeout
      core = ::Appium::Core.for(Caps.android)
      ::Selenium::WebDriver::WebSocketConnection.stub(:new, ->(url:) { raise Errno::ECONNRESET, url }) do
        assert_raises(Errno::ECONNRESET) { core.start_driver }
      end
      assert_requested :delete, SESSION
    end

    def test_bidi_connection_failure_deletes_session
      stub_bidi_session(BIDI_URL)
      core = ::Appium::Core.for capabilities: Caps.android[:capabilities].merge('webSocketUrl' => true)
      reset_connection = ->(url:) { raise Errno::ECONNRESET, url }

      ::Selenium::WebDriver::WebSocketConnection.stub(:new, reset_connection) do
        assert_raises(Errno::ECONNRESET) { core.start_driver }
      end

      assert_requested :delete, SESSION, times: 1
    end

    def test_bidi_serves_selenium_console_message_handlers
      success = { 'id' => 1, 'type' => 'success', 'result' => {} }
      connection = FakeBiDiConnection.new(success, success)
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)

      id = driver.script.add_console_message_handler { |entry| entry }
      assert_equal({ method: 'session.subscribe', params: { events: ['log.entryAdded'] } }, connection.sent.first)
      assert_equal 1, connection.callbacks['log.entryAdded'].size

      driver.script.remove_console_message_handler(id)
      assert_empty connection.callbacks['log.entryAdded']
      assert_equal({ method: 'session.unsubscribe', params: { events: ['log.entryAdded'] } }, connection.sent.last)

      driver.quit
    end

    def test_close_accepts_null_window_handles_without_bidi
      driver = android_mock_create_session
      request = stub_request(:delete, "#{SESSION}/window")
                .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

      assert_nil driver.close
      assert_requested request
    end

    def test_bidi_closes_when_last_window_closes
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)
      stub_request(:delete, "#{SESSION}/window")
        .to_return(headers: HEADER, status: 200, body: { value: [] }.to_json)

      driver.close

      assert_equal 1, connection.close_count
    end

    def test_bidi_reaches_connection_through_event_firing_bridge
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection, listener: ::Selenium::WebDriver::Support::AbstractEventListener.new)

      assert_equal ::Appium::Support::EventFiringBridge, driver.send(:bridge).class
      driver.bidi.add_callback('log.entryAdded') { |params| params }
      assert_equal 1, connection.callbacks['log.entryAdded'].size

      driver.quit
      assert_equal 1, connection.close_count
    end

    def test_bidi_connection_serves_selenium_bidi_protocol
      begin
        require 'selenium/webdriver/bidi/protocol'
      rescue LoadError
        skip 'Selenium::WebDriver::BiDi::Protocol needs selenium-webdriver 4.46 or newer'
      end

      connection = FakeBiDiConnection.new({ 'id' => 1, 'type' => 'success',
                                            'result' => { 'ready' => false, 'message' => 'busy' } })
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)

      assert_same connection, driver.send(:bridge).connection
      assert_equal 'busy', ::Selenium::WebDriver::BiDi::Protocol::Session.new(driver).status.message
      assert_equal({ method: 'session.status', params: {} }, connection.sent.first)

      driver.quit
    end

    def test_bidi_bridge_is_a_deprecated_alias_for_bridge
      warnings = []
      bridge_class = ::Appium::Logger.stub(:warn, ->(message) { warnings << message }) do
        ::Appium::Core::Base::BiDiBridge
      end

      assert_same ::Appium::Core::Base::Bridge, bridge_class
      assert_equal ['[DEPRECATION] Appium::Core::Base::BiDiBridge is deprecated. ' \
                    'Please use Appium::Core::Base::Bridge instead'], warnings
      assert_raises(NameError) { ::Appium::Core::Base.const_get(:NoSuchBridge) }
    end

    def test_bidi_session_navigates_with_classic_http_command
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)

      stub_request(:post, "#{SESSION}/url")
        .with(body: { url: 'https://example.com' }.to_json)
        .to_return(headers: HEADER, status: 200, body: { value: nil }.to_json)

      driver.get 'https://example.com'

      assert_requested :post, "#{SESSION}/url", times: 1
      assert_empty connection.sent
      driver.quit
    end

    def test_bidi_session_preserves_id_locator
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)
      request = stub_request(:post, "#{SESSION}/element")
                .with(body: { using: 'id', value: 'login' })
                .to_return(headers: HEADER, status: 200, body: {
                  value: { ::Appium::Core::Element::ELEMENT_KEY => 'login-element' }
                }.to_json)

      assert_equal 'login-element', driver.find_element(:id, 'login').id
      assert_requested request
      assert_empty connection.sent
      driver.quit
    end

    def test_bidi_session_executes_added_command
      connection = FakeBiDiConnection.new
      stub_bidi_session(BIDI_URL)
      driver, = start_bidi_driver(connection)
      driver.add_command(method: :get, url: 'session/:session_id/custom', name: :bidi_test_command)
      request = stub_request(:get, "#{SESSION}/custom")
                .to_return(headers: HEADER, status: 200, body: { value: 'custom result' }.to_json)

      assert_equal 'custom result', driver.bidi_test_command
      assert_requested request
      assert_empty connection.sent
      driver.quit
    end

    def test_elements
      driver = android_mock_create_session

      # element
      stub_request(:post, "#{SESSION}/element")
        .with(body: { using: 'id', value: 'example' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: { ::Appium::Core::Element::ELEMENT_KEY => 'element_id_parent' }, sessionId: SESSION, status: 0
        }.to_json)
      el = driver.find_element id: 'example'
      assert_requested :post, "#{SESSION}/element", times: 1
      assert_equal ::Appium::Core::Element, el.class

      # No W3C, but can call via '::Appium::Core::Element'
      stub_request(:get, "#{SESSION}/element/element_id_parent/displayed")
        .to_return(headers: HEADER, status: 200, body: { value: {} }.to_json)
      el.displayed?
      assert_requested :get, "#{SESSION}/element/element_id_parent/displayed", times: 1
      assert_equal ::Appium::Core::Element, el.class

      stub_request(:post, "#{SESSION}/element/element_id_parent/element")
        .with(body: { using: 'id', value: 'example2' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: { ::Appium::Core::Element::ELEMENT_KEY => 'element_id_children' }, sessionId: SESSION, status: 0
        }.to_json)
      c_el = el.find_element id: 'example2'
      assert_requested :post, "#{SESSION}/element/element_id_parent/element", times: 1
      assert_equal ::Appium::Core::Element, c_el.class

      # elements
      stub_request(:post, "#{SESSION}/elements")
        .with(body: { using: 'id', value: 'example' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: [{ ::Appium::Core::Element::ELEMENT_KEY => 'element_id_parent' }], sessionId: SESSION, status: 0
        }.to_json)
      els = driver.find_elements id: 'example'
      assert_requested :post, "#{SESSION}/elements", times: 1
      assert_equal ::Appium::Core::Element, els.first.class

      stub_request(:post, "#{SESSION}/element/element_id_parent/elements")
        .with(body: { using: 'id', value: 'example2' }.to_json)
        .to_return(headers: HEADER, status: 200, body: {
          value: [{ ::Appium::Core::Element::ELEMENT_KEY => 'element_id_children' }],
          sessionId: SESSION, status: 0
        }.to_json)
      c_el = els.first.find_elements id: 'example2'
      assert_requested :post, "#{SESSION}/element/element_id_parent/elements", times: 1
      assert_equal ::Appium::Core::Element, c_el.first.class
    end

    def test_convert_element
      driver = android_mock_create_session
      response = { 'element-6066-11e4-a52e-4f735466cecf' => 'test-element-id' }
      e = driver.convert_to_element response
      assert_equal 'test-element-id', e.id
      assert_equal ::Appium::Core::Element, e.class
    end
  end
end
