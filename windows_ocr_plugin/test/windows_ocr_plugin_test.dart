import 'package:flutter_test/flutter_test.dart';
import 'package:windows_ocr_plugin/windows_ocr_plugin.dart';
import 'package:windows_ocr_plugin/windows_ocr_plugin_platform_interface.dart';
import 'package:windows_ocr_plugin/windows_ocr_plugin_method_channel.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class MockWindowsOcrPluginPlatform
    with MockPlatformInterfaceMixin
    implements WindowsOcrPluginPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final WindowsOcrPluginPlatform initialPlatform = WindowsOcrPluginPlatform.instance;

  test('$MethodChannelWindowsOcrPlugin is the default instance', () {
    expect(initialPlatform, isInstanceOf<MethodChannelWindowsOcrPlugin>());
  });

  test('getPlatformVersion', () async {
    WindowsOcrPlugin windowsOcrPlugin = WindowsOcrPlugin();
    MockWindowsOcrPluginPlatform fakePlatform = MockWindowsOcrPluginPlatform();
    WindowsOcrPluginPlatform.instance = fakePlatform;

    expect(await windowsOcrPlugin.getPlatformVersion(), '42');
  });
}
