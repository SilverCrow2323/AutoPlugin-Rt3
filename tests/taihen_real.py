"""taiHEN's own reader of config.txt (tests/taihen-parser, MIT, by Davee), compiled for this PC.
loads() is what taiHEN really does with a file. valid() is the format that its author describes: the published check has an inverted
test for UTF-8 and taiHEN reads its answer the other way round, so it never refuses a file; here the test is put right."""
import ctypes,os,subprocess,tempfile
H=os.path.dirname(os.path.abspath(__file__)); SO=os.path.join(tempfile.mkdtemp(),'taihen.so')
src=open(H+'/taihen-parser/src/parser.c').read(); bug='if (check_continuation_bytes(str+1, end, cont_len))'; assert bug in src
PARSER=os.path.join(os.path.dirname(SO),'parser.c'); open(PARSER,'w').write(src.replace(bug,bug.replace('(check','(!check')))
subprocess.run(['cc','-shared','-fPIC','-w','-I',H+'/taihen-parser/include','-o',SO,H+'/taihen-parser/src/lexer.c',PARSER],check=True)
L=ctypes.CDLL(SO); CB=ctypes.CFUNCTYPE(None,ctypes.c_char_p,ctypes.c_void_p)
def raw(t): return t if isinstance(t,bytes) else t.encode('latin-1')
def valid(text): return bool(L.taihen_config_validate(raw(text)))
def loads(text,title):
    out=[]; cb=CB(lambda p,_:out.append(p.decode('latin-1'))); L.taihen_config_parse(raw(text),title.encode(),cb,None); return out
