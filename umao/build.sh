#!/bin/sh
# Needs VITASDK, and VITA2D = a copy of xerpi/libvita2d
set -e
export PATH=$VITASDK/bin:$PATH; O=out; mkdir -p "$O"; VROOT=${VITA2D:-../ref/libvita2d}; V=$VROOT/libvita2d; H=${VITA_HEADERS:-$VITASDK/arm-vita-eabi/include}
(
 set -e
 cd plugin
 arm-vita-eabi-gcc -std=gnu11 -Os -Wall -Wextra -D__VITA_KERNEL__ -fno-builtin-printf -nostdlib -Wl,-q -Wl,-z,nocopyreloc -I"$H" -I"$VITASDK/arm-vita-eabi/include" main.c redirect.c share.c drive.c names.c -o ../$O/umabridge.elf -ltaihenForKernel_stub -ltaihenModuleUtils_stub -lSceIofilemgrForDriver_stub -lSceSysclibForDriver_stub -lSceThreadmgrForDriver_stub -lSceSysmemForDriver_stub -lgcc
 vita-elf-create -e umabridge.yml ../$O/umabridge.elf ../$O/umabridge.velf
 vita-make-fself -c ../$O/umabridge.velf ../$O/umabridge.skprx
)
mkdir -p ../AUTOPLUG2/resources/plugins
if [ "${SYNC_RESOURCES:-1}" = "1" ]; then cp "$O/umabridge.skprx" ../AUTOPLUG2/resources/plugins/umabridge.skprx; fi
L=""; for f in $V/source/vita2d.c $V/source/vita2d_texture.c $V/source/vita2d_draw.c $V/source/utils.c $V/source/vita2d_pvf.c $V/source/bin_packing_2d.c $V/source/texture_atlas.c $V/source/int_htab.c; do o=$O/$(basename $f .c).o; arm-vita-eabi-gcc -O2 -w -I$V/include -c $f -o $o; L="$L $o"; done
arm-vita-eabi-gcc -std=gnu11 -O2 -Wall -Werror=format-truncation -Isrc -I$V/include src/core.c src/bubble.c src/setup.c src/img.c src/font.c src/ui.c src/plat_vita.c $L $V/shader/compiled/*.o -Wl,-q -Wl,-z,nocopyreloc -o $O/app.elf \
 -lSceAppUtil_stub -lSceAppMgr_stub -lSceCommonDialog_stub -lSceCtrl_stub -lSceTouch_stub -lSceGxm_stub -lSceDisplay_stub -lScePvf_stub -lScePower_stub -lScePromoterUtil_stub -lSceShellSvc_stub -lSceSysmodule_stub -lSceVshBridge_stub -ltaihen_stub -lm -lc -lSceLibKernel_stub
vita-elf-create $O/app.elf $O/app.velf; vita-make-fself -c $O/app.velf $O/eboot.bin
vita-mksfoex -s APP_VER=01.01 -s TITLE_ID=SPDWUMA01 -d ATTRIBUTE2=12 "UMAO!" $O/param.sfo
A=""; for f in icon0.png livearea/contents/bg0.png livearea/contents/startup.png livearea/contents/template.xml; do A="$A -a sce_sys/$f=sce_sys/$f"; done
[ -f sce_sys/icon0.png ] || A=""
vita-pack-vpk -s $O/param.sfo -b $O/eboot.bin -a $O/umabridge.skprx=umabridge.skprx -a LICENSE=LICENSE -a data/title.png=title.png -a data/meteor.png=meteor.png -a data/fall.png=fall.png -a data/uma.png=uma.png -a data/o.png=o.png -a data/back.png=back.png -a data/icons.png=icons.png -a data/pads.png=pads.png -a data/fonts/Rubik.ttf=fonts/Rubik.ttf -a data/fonts/Exo2.ttf=fonts/Exo2.ttf -a data/fonts/JetBrainsMono.ttf=fonts/JetBrainsMono.ttf -a data/fonts/LICENSE.txt=fonts/LICENSE.txt -a "$VROOT/LICENSE=licenses/libvita2d.txt" $A $O/UMAO.vpk
if [ "${SYNC_RESOURCES:-1}" = "1" ]; then cp "$O/UMAO.vpk" UMAO.vpk; fi
