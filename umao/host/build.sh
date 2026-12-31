gcc -g -fsanitize=address,undefined -Isrc -Ihost src/core.c src/bubble.c src/setup.c src/font.c src/ui.c src/img.c host/plat_host.c -lm -o /tmp/uma 2>&1 | grep -E "error|implicit"
