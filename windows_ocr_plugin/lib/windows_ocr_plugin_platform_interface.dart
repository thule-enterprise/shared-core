import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'windows_ocr_plugin_method_channel.dart';

abstract class WindowsOcrPluginPlatform extends PlatformInterface {
  /// Constructs a WindowsOcrPluginPlatform.
  WindowsOcrPluginPlatform() : super(token: _token);

  static final Object _token = Object();

  static WindowsOcrPluginPlatform _instance = MethodChannelWindowsOcrPlugin();

  /// The default instance of [WindowsOcrPluginPlatform] to use.
  ///
  /// Defaults to [MethodChannelWindowsOcrPlugin].
  static WindowsOcrPluginPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [WindowsOcrPluginPlatform] when
  /// they register themselves.
  static set instance(WindowsOcrPluginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
