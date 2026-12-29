# export VITASDK=...; cmake -S . -B build -DFILEMANAGER=<copy of github.com/WolffsRoom/FileManager, branch test> && cmake --build build
cmake_minimum_required(VERSION 3.16)
set(CMAKE_TOOLCHAIN_FILE "$ENV{VITASDK}/share/vita.toolchain.cmake" CACHE PATH "VitaSDK")
project(RtExplorer C CXX)
include("${VITASDK}/share/vita.cmake" REQUIRED)
set(FILEMANAGER "" CACHE PATH "github.com/WolffsRoom/FileManager: ScePaf headers and rcoc.py")
set(C_FLAGS -std=gnu17 -Os -Wall -Wextra -Wno-missing-field-initializers -fno-builtin -fno-tree-loop-distribute-patterns)

# the kernel part, and the stub for its one call
add_executable(explorer_k src/kernel.c)
target_compile_options(explorer_k PRIVATE ${C_FLAGS} -ffreestanding)
target_compile_definitions(explorer_k PRIVATE __VITA_KERNEL__)
target_link_options(explorer_k PRIVATE -nostdlib -Wl,-q -Wl,-e,module_start)
target_link_libraries(explorer_k gcc taihenForKernel_stub SceIofilemgrForDriver_stub SceSysmemForDriver_stub SceThreadmgrForDriver_stub SceKernelSuspendForDriver_stub)
vita_create_self(rtexplorer_k.skprx explorer_k UNSAFE CONFIG explorer_k.yml)
file(WRITE ${CMAKE_BINARY_DIR}/rx.yml "version: 2\nfirmware: 3.60\nmodules:\n  explorer_k:\n    nid: 0\n    libraries:\n      RtExplorer:\n        kernel: false\n        nid: 0x52580001\n        functions:\n          rxCall: 0x52580002\n")
add_custom_command(OUTPUT ${CMAKE_BINARY_DIR}/rx/libexplorer_k_stub.a
  COMMAND vita-libs-gen ${CMAKE_BINARY_DIR}/rx.yml rx COMMAND make -C rx ARCH=arm-vita-eabi)
add_custom_target(rx_stub DEPENDS ${CMAKE_BINARY_DIR}/rx/libexplorer_k_stub.a)

# ScePaf's stubs, from the names in FileManager
add_custom_command(OUTPUT ${CMAKE_BINARY_DIR}/paf/libScePaf_stub.a COMMAND vita-libs-gen ${FILEMANAGER}/paf/nids/ScePaf.yml paf COMMAND make -C paf ARCH=arm-vita-eabi)
add_custom_target(paf_stub DEPENDS ${CMAKE_BINARY_DIR}/paf/libScePaf_stub.a)

# the pages
add_custom_command(OUTPUT ${CMAKE_BINARY_DIR}/rtexplorer.rco COMMAND python3 ${CMAKE_SOURCE_DIR}/resource/build.py ${FILEMANAGER} rtexplorer.rco DEPENDS resource/explorer.xml resource/build.py)
add_custom_target(resource ALL DEPENDS ${CMAKE_BINARY_DIR}/rtexplorer.rco)
add_executable(explorer_ui src/ui.cpp src/core.c src/words.c)
add_dependencies(explorer_ui resource rx_stub paf_stub)
target_include_directories(explorer_ui PRIVATE ${FILEMANAGER}/paf ${FILEMANAGER}/paf/sdk_wrapper ${FILEMANAGER}/paf/include)
target_compile_options(explorer_ui PRIVATE $<$<COMPILE_LANGUAGE:C>:${C_FLAGS}>
  "$<$<COMPILE_LANGUAGE:CXX>:-std=gnu++11;-Os;-fshort-wchar;-include;limits;-fno-rtti;-fno-exceptions;-fno-threadsafe-statics;-fno-use-cxa-atexit;-fno-builtin;-mword-relocations;-w>")
target_link_options(explorer_ui PRIVATE -nostdlib -Wl,-q -Wl,-e,module_start -Wl,--no-wchar-size-warning)
target_link_libraries(explorer_ui gcc ${CMAKE_BINARY_DIR}/rx/libexplorer_k_stub.a ${CMAKE_BINARY_DIR}/paf/libScePaf_stub.a SceLibKernel_stub SceIofilemgr_stub SceSysmem_stub SceKernelThreadMgr_stub SceProcessmgr_stub)
vita_create_self(rtexplorer_ui.suprx explorer_ui UNSAFE CONFIG explorer.yml)

# the entry in Settings
add_executable(rtexplorer src/entry.c src/page.c src/words.c)
target_compile_options(rtexplorer PRIVATE ${C_FLAGS})
target_link_options(rtexplorer PRIVATE -nostdlib -Wl,-q -Wl,-e,module_start)
target_link_libraries(rtexplorer gcc taihen_stub_weak SceLibKernel_stub SceIofilemgr_stub SceKernelModulemgr_stub SceSysmem_stub SceRegistryMgr_stub)
vita_create_self(rtexplorer.suprx rtexplorer UNSAFE CONFIG rtexplorer.yml)
