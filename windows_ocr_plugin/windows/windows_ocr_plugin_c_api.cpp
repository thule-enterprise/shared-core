#define FLUTTER_PLUGIN_IMPL
#include "include/windows_ocr_plugin/windows_ocr_plugin_c_api.h"
#include <flutter/plugin_registrar_windows.h>
#include "windows_ocr_plugin.h"

void WindowsOcrPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
    windows_ocr_plugin::WindowsOcrPlugin::RegisterWithRegistrar(
        flutter::PluginRegistrarManager::GetInstance()
        ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}