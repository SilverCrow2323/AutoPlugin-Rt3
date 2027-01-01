#!/bin/sh
# The engine for AUTOPLUGIN Rt:3. Needs VITASDK (TAIHEN, optional: the folder of taihen.h and its stubs)
set -e
cd "$(dirname "$0")"; export PATH=$VITASDK/bin:$PATH; O=../out; mkdir -p $O; T=${TAIHEN:+-I$TAIHEN}
arm-vita-eabi-gcc -std=gnu11 -Os -Wall -Wextra -Wno-unused-function -Wno-sign-compare -mthumb -fno-builtin-printf -ffunction-sections -fdata-sections -include shim.h -I. -I../src $T \
 engine.c module.c shim.c ../src/core.c ../src/bubble.c ../src/setup.c ../src/img.c -nostartfiles -nostdlib -Wl,-q -Wl,-z,nocopyreloc -Wl,--gc-sections -Wl,-u,module_start -Wl,-u,module_stop -Wl,-Map,$O/umao.map -o $O/umao.elf \
 -lSceKernelThreadMgr_stub -lSceSysmem_stub -lSceIofilemgr_stub -lSceProcessmgr_stub -lSceAppMgr_stub -lScePromoterUtil_stub -lSceSysmodule_stub -lSceVshBridge_stub ${TAIHEN_LIB:+-L$TAIHEN_LIB} -ltaihen_stub -lc -lSceLibKernel_stub -lm -lgcc
vita-elf-create -e umao.yml $O/umao.elf $O/umao.velf; vita-make-fself -c $O/umao.velf $O/umao.suprx; if [ "${SYNC_RESOURCES:-1}" = "1" ]; then cp $O/umao.suprx ../../AUTOPLUG2/resources/umao.suprx; fi
