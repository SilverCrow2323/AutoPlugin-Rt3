# cmake -S . -B build -DPAF_HEADERS=<ScePaf-RE>/include && cmake --build build
cmake_minimum_required(VERSION 3.16)
set(CMAKE_TOOLCHAIN_FILE "$ENV{VITASDK}/share/vita.toolchain.cmake" CACHE PATH "VitaSDK")
project(RtLiveArea C CXX ASM)
include("${VITASDK}/share/vita.cmake" REQUIRED)
set(PAF_HEADERS "" CACHE PATH "include folder of github.com/GrapheneCt/ScePaf-RE")
add_executable(rtlivearea src/main.c src/home.c src/keep.c src/intro.c src/chime.c src/desk.c src/tiles.c src/widgets.c src/launcher.c src/board.c src/over.c src/show.c src/back.c src/info.c src/news.c src/glyphs.c src/system.c src/image.c src/rco.c src/layout.c src/names.c src/config.c src/text.c src/settings.c src/glue.cpp src/page_rco.c src/paf_stubs.S)
target_include_directories(rtlivearea PRIVATE "${PAF_HEADERS}")
target_compile_options(rtlivearea PRIVATE -O2 -Wall -fno-builtin -fno-optimize-sibling-calls
  $<$<COMPILE_LANGUAGE:C>:-std=gnu17>
  "$<$<COMPILE_LANGUAGE:CXX>:-fno-rtti;-fno-exceptions;-fshort-wchar;-fno-threadsafe-statics;-fno-sized-deallocation;-fpermissive;-w;-D__declspec(x)=>")
target_link_options(rtlivearea PRIVATE -nostartfiles -nostdlib)
# Everything but taiHEN is weak: a missing library would make taiHEN refuse the plugin
target_link_libraries(rtlivearea taihen_stub SceCtrl_stub_weak SceIofilemgr_stub_weak SceKernelThreadMgr_stub_weak SceLibKernel_stub_weak SceSysmem_stub_weak
 SceTouch_stub_weak SceAppMgr_stub_weak ScePower_stub_weak SceRegistryMgr_stub_weak SceRtc_stub_weak SceAVConfig_stub_weak SceProcessmgr_stub_weak SceNetCtl_stub_weak SceSysmodule_stub_weak SceSsl_stub_weak SceHttp_stub_weak gcc)
vita_create_self(rtlivearea.suprx rtlivearea CONFIG ${CMAKE_CURRENT_SOURCE_DIR}/rtlivearea.yml UNSAFE)
