cmake_minimum_required(VERSION 3.15)
set(CMAKE_TOOLCHAIN_FILE "$ENV{VITASDK}/share/vita.toolchain.cmake" CACHE PATH "VitaSDK")
project(PitStop C)
include("${VITASDK}/share/vita.cmake" REQUIRED)
add_compile_options(-std=gnu11 -Os -Wall -Wextra -Werror -Wno-unused-parameter -Wno-missing-field-initializers -ffreestanding -fno-builtin -fno-common -fno-stack-protector -fno-tree-loop-distribute-patterns)
add_link_options(-nostdlib -Wl,-q -Wl,-e,module_start)
add_executable(pitstop src/kernel.c src/core.c src/ui.c)
target_compile_definitions(pitstop PRIVATE __VITA_KERNEL__)
target_link_libraries(pitstop gcc taihenForKernel_stub taihenModuleUtils_stub SceThreadmgrForDriver_stub SceSysmemForDriver_stub
  SceModulemgrForDriver_stub SceDisplayForDriver_stub SceCtrlForDriver_stub ScePowerForDriver_stub SceKernelSuspendForDriver_stub
  SceIofilemgrForDriver_stub SceSblAIMgrForDriver_stub)
vita_create_self(pitstop.skprx pitstop UNSAFE CONFIG pitstop.yml)
