#!/usr/bin/env python3
"""page/rtlivearea.xml -> src/page_rco.c.  Usage: build.py <psp2cxml-tool of github.com/Princess-of-Sleeping/psp2cxml-tool>"""
import os, shutil, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
with tempfile.TemporaryDirectory() as t:
    shutil.copy(HERE + '/rtlivearea.xml', t)
    subprocess.run([os.path.abspath(sys.argv[1]), t + '/rtlivearea.xml'], cwd=t, check=True, stdout=subprocess.DEVNULL)
    b = open(t + '/rtlivearea.rco', 'rb').read()
rows = '\n'.join('\t' + ' '.join(f'{x},' for x in b[i:i + 24]) for i in range(0, len(b), 24))
open(HERE + '/../src/page_rco.c', 'w').write(f'// Made by page/build.py from page/rtlivearea.xml\n#include "rla.h"\nconst int page_rco_size = {len(b)};\nconst uint8_t page_rco[] = {{\n{rows}\n}};\n')
print(len(b), 'bytes')
