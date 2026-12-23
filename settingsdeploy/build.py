#!/usr/bin/env python3
"""helper.h from the built helper: build.py helper.suprx helper.h"""
import sys
b=open(sys.argv[1],'rb').read(); open(sys.argv[2],'w').write('// helper/vd.c, built\nstatic const unsigned char HELPER_FILE[] = {'+','.join(map(str,b))+'};\n')
