import json
from pathlib import Path
import subprocess

from runtime import require_runtime

require_runtime()
root=Path.cwd()
ar=root/'graphite'
ck=root/'src/modules/canvaskit'
o=root/'out'
o.mkdir(exist_ok=True)
metadata=json.loads((ar/'metadata.json').read_text())
cc=str(root/'emsdk-main/upstream/emscripten/em++')
flags=[*metadata['cflags'],*[f'-D{d}' for d in metadata['defines']],'-DEMSCRIPTEN_HAS_UNBOUND_TYPE_NAMES=0','-DSK_RELEASE','-DCK_INCLUDE_PARAGRAPH','-DCK_SERIALIZE_SKP','-DCK_INCLUDE_PATHOPS','-DCK_INCLUDE_RUNTIME_EFFECT','-DCK_NO_ALIAS_FONT','-O2',f'-I{ar}/skia',f'-I{root}/src',f'--use-port={ar}/emdawnwebgpu/emdawnwebgpu.port.py']
code=(ck/'paragraph_bindings.cpp').read_text().replace('#include "modules/skunicode/include/SkUnicode.h"','#include "modules/skunicode/include/SkUnicode_libgrapheme.h"').replace('return nullptr;\n#endif\n}', 'return SkUnicodes::Libgrapheme::Make();\n#endif\n}',1)
if not (o/'paragraph.cpp').exists() or code!=(o/'paragraph.cpp').read_text():(o/'paragraph.cpp').write_text(code)
files=[ck/'canvaskit_bindings.cpp',o/'paragraph.cpp',ck/'paragraph_bindings_gen.cpp',root/'native.cpp']
objects=[]
for file in files:
    obj=o/(file.stem+'.o')
    objects.append(obj)
    if not obj.exists() or file.stat().st_mtime>obj.stat().st_mtime:
        print('Compiling',file,flush=True)
        subprocess.run([cc,*flags,'-c',file,'-o',obj],check=True)
js='release cpu preamble color memory util interface paragraph pathops font skp rt_shader postamble'.split()
cmd=[cc,*flags,*objects,*[ar/'lib'/i for i in metadata['libraries']],*[arg for j in js for arg in ['--pre-js',ck/(j+'.js')]],'--bind','--no-entry','-sMODULARIZE','-sEXPORT_ES6','-sENVIRONMENT=web,worker','-sALLOW_MEMORY_GROWTH','-sASSERTIONS=0','-sEXPORTED_RUNTIME_METHODS=WebGPU,HEAP8,HEAPU8,HEAP16,HEAPU16,HEAP32,HEAPU32,HEAPF32,HEAPF64','-sEXPORTED_FUNCTIONS=_malloc,_free','-sEXPORT_NAME=CanvasKitInit','-sDYNAMIC_EXECUTION=0','-sFILESYSTEM=0','-sINITIAL_MEMORY=32MB','-sMEMORY_GROWTH_GEOMETRIC_STEP=1.0','-o',o/'graphite.js']
subprocess.run(cmd,check=True)
