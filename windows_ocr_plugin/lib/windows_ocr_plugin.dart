
import 'windows_ocr_plugin_platform_interface.dart';

class WindowsOcrPlugin {
  Future<String?> getPlatformVersion() {
    return WindowsOcrPluginPlatform.instance.getPlatformVersion();
  }
}
