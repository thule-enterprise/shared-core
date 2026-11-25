#include "windows_ocr_plugin.h"
#include <windows.h>
#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <memory>
#include <string>

#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Storage.h>
#include <winrt/Windows.Storage.Streams.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Ocr.h>

using namespace winrt;
using namespace Windows::Storage;
using namespace Windows::Graphics::Imaging;

namespace windows_ocr_plugin {

    // --- PEZZO MANCANTE 1: La registrazione del plugin ---
    void WindowsOcrPlugin::RegisterWithRegistrar(
        flutter::PluginRegistrarWindows* registrar) {
        auto channel =
            std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
                registrar->messenger(), "windows_ocr_plugin",
                &flutter::StandardMethodCodec::GetInstance());

        auto plugin = std::make_unique<WindowsOcrPlugin>();

        channel->SetMethodCallHandler(
            [plugin_pointer = plugin.get()](const auto& call, auto result) {
                plugin_pointer->HandleMethodCall(call, std::move(result));
            });

        registrar->AddPlugin(std::move(plugin));
    }

    // --- PEZZO MANCANTE 2: Costruttore e Distruttore ---
    WindowsOcrPlugin::WindowsOcrPlugin() {}
    WindowsOcrPlugin::~WindowsOcrPlugin() {}

    // --- LA TUA LOGICA (HandleMethodCall) ---
    void WindowsOcrPlugin::HandleMethodCall(
        const flutter::MethodCall<flutter::EncodableValue>& method_call,
        std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {

        printf("\n--- [C++] RICEVUTO COMANDO: %s ---\n", method_call.method_name().c_str());

        if (method_call.method_name().compare("extractText") == 0) {
            const auto* arguments = std::get_if<flutter::EncodableMap>(method_call.arguments());

            if (!arguments) {
                printf("[C++] ERRORE: Gli argomenti non sono una mappa!\n");
                result->Error("ARG_ERROR", "Mappa argomenti nulla");
                return;
            }

            std::string path;
            auto it = arguments->find(flutter::EncodableValue("path"));
            if (it != arguments->end()) {
                // Verifichiamo se il valore è davvero una stringa
                if (std::holds_alternative<std::string>(it->second)) {
                    path = std::get<std::string>(it->second);
                }
                else {
                    printf("[C++] ERRORE: Il valore 'path' non è una stringa!\n");
                }
            }

            printf("[C++] PATH RICEVUTO DA DART: '%s'\n", path.c_str());

            if (path.empty()) {
                printf("[C++] ERRORE: Path vuoto, non procedo.\n");
                result->Error("ARG_ERROR", "Path vuoto");
                return;
            }

            // Se arriviamo qui, DEVE apparire il log del motore
            ScanImageAsync(path, std::move(result));
        }
        else {
            result->NotImplemented();
        }
    }

    // --- IL MOTORE REALE DELLA FERRARI ---
    winrt::fire_and_forget WindowsOcrPlugin::ScanImageAsync(
        std::string path,
        std::shared_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {

        try {
            printf("[C++] Avvio scansione SPAZIALE: %s\n", path.c_str());
            std::wstring wide_path(path.begin(), path.end());

            auto file = co_await StorageFile::GetFileFromPathAsync(wide_path);
            auto stream = co_await file.OpenReadAsync();
            auto decoder = co_await BitmapDecoder::CreateAsync(stream);
            auto bitmap = co_await decoder.GetSoftwareBitmapAsync();

            auto engine = winrt::Windows::Media::Ocr::OcrEngine::TryCreateFromUserProfileLanguages();
            if (engine != nullptr) {
                auto ocrResult = co_await engine.RecognizeAsync(bitmap);

                // --- INIZIO COSTRUZIONE MAPPA SPAZIALE ---
                flutter::EncodableList wordsList;

                for (auto const& line : ocrResult.Lines()) {
                    for (auto const& word : line.Words()) {
                        flutter::EncodableMap wordData;
                        auto rect = word.BoundingRect(); // Coordinate X, Y, W, H

                        wordData[flutter::EncodableValue("text")] = flutter::EncodableValue(winrt::to_string(word.Text()));
                        wordData[flutter::EncodableValue("x")] = flutter::EncodableValue(rect.X);
                        wordData[flutter::EncodableValue("y")] = flutter::EncodableValue(rect.Y);
                        wordData[flutter::EncodableValue("w")] = flutter::EncodableValue(rect.Width);
                        wordData[flutter::EncodableValue("h")] = flutter::EncodableValue(rect.Height);

                        wordsList.push_back(flutter::EncodableValue(wordData));
                    }
                }

                printf("[C++] OCR Spaziale completato. Parole trovate: %zu\n", wordsList.size());

                // RESTITUIAMO LA LISTA INVECE DELLA STRINGA
                result->Success(flutter::EncodableValue(wordsList));
                // --- FINE ---
            }
            else {
                result->Error("OCR_INIT_ERROR", "Motore OCR non disponibile");
            }
        }
        catch (const winrt::hresult_error& ex) {
            std::string msg = winrt::to_string(ex.message());
            printf("[C++] ERRORE WINRT: %s\n", msg.c_str());
            result->Error("WINRT_ERROR", msg);
        }
    }

} // namespace windows_ocr_plugin