import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'windows_ocr_plugin_platform_interface.dart';

/// An implementation of [WindowsOcrPluginPlatform] that uses method channels.
class MethodChannelWindowsOcrPlugin extends WindowsOcrPluginPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('windows_ocr_plugin');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>(
      'getPlatformVersion',
    );
    return version;
  }
}
