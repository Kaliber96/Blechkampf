# Entrauscht die von Blender geschriebenen EXR-Bilder mit Intel Open Image Denoise (OIDN).
# Aufruf (System-Python, nicht Blender): PYTHONPATH=<pylibs> python3 denoise.py <Ordner> <von> <bis>
# Liest beauty_NNNN.exr, albedo_NNNN.exr, normal_NNNN.exr, schreibt klar_NNNN.exr (linear, HDR).
import sys, os, ctypes, glob
import numpy as np, OpenEXR
here = os.path.dirname(os.path.abspath(__file__))
libp = glob.glob(os.path.join(os.environ.get('PYTHONPATH', '').split(':')[0], 'oidn', 'lib.linux.x64', 'libOpenImageDenoise.so.*'))[0]
os.environ['LD_LIBRARY_PATH'] = os.path.dirname(libp)
ctypes.CDLL(os.path.join(os.path.dirname(libp), 'libtbb.so.12.5'), mode=ctypes.RTLD_GLOBAL)
lib = ctypes.CDLL(libp)
lib.oidnNewDevice.restype = ctypes.c_void_p; lib.oidnNewDevice.argtypes = [ctypes.c_int]
lib.oidnCommitDevice.argtypes = [ctypes.c_void_p]
lib.oidnNewFilter.restype = ctypes.c_void_p; lib.oidnNewFilter.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lib.oidnSetSharedFilterImage.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_int, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t, ctypes.c_size_t]
lib.oidnSetFilter1b.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_bool]
lib.oidnCommitFilter.argtypes = [ctypes.c_void_p]; lib.oidnExecuteFilter.argtypes = [ctypes.c_void_p]
lib.oidnGetDeviceError.restype = ctypes.c_int; lib.oidnGetDeviceError.argtypes = [ctypes.c_void_p, ctypes.c_void_p]
dev = lib.oidnNewDevice(0); lib.oidnCommitDevice(dev)

def lies(p):
    with OpenEXR.File(p) as f:
        ch = f.channels()
        for k in ('RGB', 'RGBA'):
            if k in ch: return np.ascontiguousarray(ch[k].pixels[..., :3], dtype=np.float32)
        return np.ascontiguousarray(np.stack([ch[c].pixels for c in ('R', 'G', 'B')], -1), dtype=np.float32)

def schreibe(p, a):
    h = {'compression': OpenEXR.ZIP_COMPRESSION, 'type': OpenEXR.scanlineimage}
    with OpenEXR.File(h, {'RGB': np.ascontiguousarray(a, dtype=np.float32)}) as f: f.write(p)

def klar(b, a, n):
    h, w = b.shape[:2]; out = np.zeros_like(b)
    fl = lib.oidnNewFilter(dev, b'RT')
    # Nur Farbe (ohne Albedo/Normal): glättet auch unscharfe Leuchtflächen (Säulen, Boden) sauber
    for nm, arr in ((b'color', b), (b'output', out)):
        lib.oidnSetSharedFilterImage(fl, nm, arr.ctypes.data, 3, w, h, 0, 0, 0)
    lib.oidnSetFilter1b(fl, b'hdr', True); lib.oidnCommitFilter(fl); lib.oidnExecuteFilter(fl)
    e = lib.oidnGetDeviceError(dev, None)
    if e: raise RuntimeError('OIDN Fehler %d' % e)
    return out

if __name__ == '__main__':
    d, a, b = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    for f in range(a, b + 1):
        s = '%04d' % f; o = os.path.join(d, 'klar_%s.exr' % s)
        if os.path.exists(o): continue
        try: be = lies(os.path.join(d, 'beauty_%s.exr' % s)); al = no = None
        except Exception as e: print('fehlt', s, e); continue
        schreibe(o, klar(be, al, no)); print('klar', s, flush=True)
