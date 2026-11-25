#ifndef FLUTTER_PLUGIN_WINDOWS_OCR_PLUGIN_H_
#define FLUTTER_PLUGIN_WINDOWS_OCR_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <memory>
#include <string>

// Aggiungiamo questo per gestire le coroutine del Windows App SDK
#include <winrt/Windows.Foundation.h>

#ifdef FLUTTER_PLUGIN_IMPL
#define FLUTTER_PLUGIN_EXPORT __declspec(dllexport)
#else
#define FLUTTER_PLUGIN_EXPORT __declspec(dllimport)
#endif

namespace windows_ocr_plugin {

    class FLUTTER_PLUGIN_EXPORT WindowsOcrPlugin : public flutter::Plugin {
    public:
        static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);
        WindowsOcrPlugin();
        virtual ~WindowsOcrPlugin();

        WindowsOcrPlugin(const WindowsOcrPlugin&) = delete;
        WindowsOcrPlugin& operator=(const WindowsOcrPlugin&) = delete;

        // Gestore principale delle chiamate da Dart
        void HandleMethodCall(
            const flutter::MethodCall<flutter::EncodableValue> &method_call,
            std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

    private:
        // IL MOTORE ASINCRONO: Spostiamo qui la logica complessa
        // winrt::fire_and_forget è perfetto per "lanciare" l'OCR senza bloccare Flutter
        winrt::fire_and_forget ScanImageAsync(
            std::string path,
            std::shared_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
    };

}  // namespace windows_ocr_plugin

#endif  // FLUTTER_PLUGIN_WINDOWS_OCR_PLUGIN_H_
