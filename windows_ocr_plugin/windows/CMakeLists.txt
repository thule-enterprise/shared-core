cmake_minimum_required(VERSION 3.14)
set(PROJECT_NAME "windows_ocr_plugin")
project(${PROJECT_NAME} LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# --- NUOVA STRATEGIA: Scarichiamo i riferimenti necessari ---
# Se l'SDK non viene trovato, questo bloccherà il build con un errore chiaro
set(PLUGIN_NAME "windows_ocr_plugin_plugin")

# Sorgenti
list(APPEND PLUGIN_SOURCES
  "windows_ocr_plugin.cpp"
  "windows_ocr_plugin.h"
  "windows_ocr_plugin_c_api.cpp"
  "include/windows_ocr_plugin/windows_ocr_plugin_c_api.h"
)

add_library(${PLUGIN_NAME} SHARED ${PLUGIN_SOURCES})

target_link_libraries(${PLUGIN_NAME} PRIVATE 
    flutter 
    flutter_wrapper_plugin
    windowsapp
)

# --- CORREZIONE CHIRURGICA DEI PERCORSI ---
target_include_directories(${PLUGIN_NAME} INTERFACE
    "${CMAKE_CURRENT_SOURCE_DIR}/include"
)

target_include_directories(${PLUGIN_NAME} PRIVATE 
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "C:/Program Files (x86)/Windows Kits/10/Include/${CMAKE_VS_WINDOWS_TARGET_PLATFORM_VERSION}/cppwinrt"
)

# Questo definisce la macro per l'esportazione delle DLL
target_compile_definitions(${PLUGIN_NAME} PRIVATE "FLUTTER_PLUGIN_IMPL")