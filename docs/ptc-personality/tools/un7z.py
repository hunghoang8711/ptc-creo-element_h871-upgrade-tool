#!/usr/bin/env python3
"""Minimal 7z extractor (copy/LZMA/LZMA2/BCJ-x86/Delta) using stdlib only.
Usage: un7z.py archive.7z outdir   |  un7z.py archive.7z --list
"""
import sys, os, struct, lzma, zlib

class R:
    def __init__(s, b, p=0): s.b, s.p = b, p
    def byte(s): v = s.b[s.p]; s.p += 1; return v
    def take(s, n): v = s.b[s.p:s.p+n]; s.p += n; return v
    def num(s):
        first = s.byte(); mask = 0x80; val = 0
        for i in range(8):
            if first & mask:
                val |= s.byte() << (8*i); mask >>= 1
            else:
                val |= (first & (mask-1)) << (8*i); return val
        return val
    def u32(s): return struct.unpack('<I', s.take(4))[0]

def bits(r, n):
    out = []; mask = 0; cur = 0
    for i in range(n):
        if mask == 0: cur = r.byte(); mask = 0x80
        out.append(bool(cur & mask)); mask >>= 1
    return out
def defined(r, n):
    if r.byte(): return [True]*n
    return bits(r, n)

def parse_streams(r):
    pack_pos = 0; pack_sizes = []; folders = []; unpack_sizes = []
    sub_counts = None; sub_sizes = None; sub_crcs = None
    while True:
        t = r.byte()
        if t == 0x00: break
        if t == 0x06:
            pack_pos = r.num(); n = r.num()
            while True:
                t2 = r.byte()
                if t2 == 0: break
                if t2 == 9: pack_sizes = [r.num() for _ in range(n)]
                elif t2 == 0x0A:
                    d = defined(r, n)
                    for x in d:
                        if x: r.u32()
                else: raise ValueError('packinfo %x' % t2)
        elif t == 0x07:
            assert r.byte() == 0x0B
            nf = r.num(); assert r.byte() == 0
            for _ in range(nf):
                nc = r.num(); coders = []; nin = nout = 0
                for _ in range(nc):
                    flag = r.byte(); idsz = flag & 0xF
                    cid = bytes(r.take(idsz)); ci = co = 1
                    if flag & 0x10: ci = r.num(); co = r.num()
                    props = b''
                    if flag & 0x20: props = bytes(r.take(r.num()))
                    coders.append((cid, ci, co, props)); nin += ci; nout += co
                nbp = nout - 1; bps = [(r.num(), r.num()) for _ in range(nbp)]
                npk = nin - nbp
                if npk == 1:
                    bound = {a for a, _ in bps}
                    pk = [i for i in range(nin) if i not in bound]
                else:
                    pk = [r.num() for _ in range(npk)]
                folders.append(dict(coders=coders, bps=bps, pk=pk, nout=nout))
            assert r.byte() == 0x0C
            for f in folders:
                f['usizes'] = [r.num() for _ in range(f['nout'])]
            while True:
                t2 = r.byte()
                if t2 == 0: break
                if t2 == 0x0A:
                    d = defined(r, nf)
                    for i, x in enumerate(d):
                        if x: folders[i]['crc'] = r.u32()
                else: raise ValueError('unpack %x' % t2)
        elif t == 0x08:
            sub_counts = [1]*len(folders)
            while True:
                t2 = r.byte()
                if t2 == 0: break
                if t2 == 0x0D: sub_counts = [r.num() for _ in folders]
                elif t2 == 0x09:
                    sub_sizes = []
                    for f, c in zip(folders, sub_counts):
                        if c == 0: continue
                        tot = 0
                        for _ in range(c-1):
                            v = r.num(); sub_sizes.append(v); tot += v
                        sub_sizes.append(f['usizes'][-1] - tot if False else folder_unpack(f) - tot)
                elif t2 == 0x0A:
                    n = sum(c for f, c in zip(folders, sub_counts) if not (c == 1 and 'crc' in f))
                    d = defined(r, n)
                    for x in d:
                        if x: r.u32()
                else: raise ValueError('substreams %x' % t2)
            if sub_sizes is None:
                sub_sizes = [folder_unpack(f) for f, c in zip(folders, sub_counts) if c == 1]
        else: raise ValueError('streams %x' % t)
    if sub_counts is None:
        sub_counts = [1]*len(folders); sub_sizes = [folder_unpack(f) for f in folders]
    return pack_pos, pack_sizes, folders, sub_counts, sub_sizes

def folder_unpack(f):
    bound = {o for _, o in f['bps']}
    for i in range(f['nout']):
        if i not in bound: return f['usizes'][i]

def filt(cid, props):
    if cid == b'\x21':
        return {'id': lzma.FILTER_LZMA2, 'dict_size': lzma_dict(props[0])}
    if cid == b'\x03\x01\x01':
        p = props[0]; lc = p % 9; p //= 9; lp = p % 5; pb = p // 5
        return {'id': lzma.FILTER_LZMA1, 'dict_size': struct.unpack('<I', props[1:5])[0], 'lc': lc, 'lp': lp, 'pb': pb}
    if cid in (b'\x03\x03\x01\x03', b'\x04'):
        return {'id': lzma.FILTER_X86}
    if cid == b'\x03':
        return {'id': lzma.FILTER_DELTA, 'dist': props[0]+1 if props else 1}
    raise ValueError('unsupported coder %r' % cid)
def lzma_dict(b):
    if b > 40: raise ValueError
    return 0xFFFFFFFF if b == 40 else (2 | (b & 1)) << (b // 2 + 11)

def dec(raw, cid, props, usize):
    d = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[filt(cid, props)])
    return d.decompress(raw, max_length=usize)

def decode_folder(data, base, pack_sizes, pidx, f):
    # support linear chains: coders ordered with bindpairs
    nco = len(f['coders'])
    off = base + sum(pack_sizes[:pidx]); raw = data[off:off+pack_sizes[pidx]]
    if nco == 1:
        cid, _, _, props = f['coders'][0]
        if cid == b'\x00': return raw
        return dec(raw, cid, props, f['usizes'][0])
    # chain: find order. in-index of coder i == i (all 1-in). bp: (inIndex, outIndex): in consumes out
    nxt = {o: i for i, o in f['bps']}  # coder-output -> coder-input consumer
    # coder fed directly by pack stream
    start = f['pk'][0]; cur = start; filters = []
    while True:
        cid, _, _, props = f['coders'][cur]
        filters.append((cid, props, f['usizes'][cur]))
        # who consumes cur's output?
        cons = [i for i, o in f['bps'] if o == cur]
        if not cons: break
        cur = cons[0]
    out = raw
    for cid, props, us in filters:
        if cid == b'\x00': continue
        out = dec(out, cid, props, us)
    return out

def main():
    path = sys.argv[1]; mode = sys.argv[2]
    d = open(path, 'rb').read()
    assert d[:6] == b"7z\xbc\xaf\x27\x1c", 'not 7z'
    off, size, crc = struct.unpack('<QQI', d[12:32])
    hdr = d[32+off:32+off+size]
    r = R(hdr)
    while True:
        t = r.byte()
        if t == 0x17:
            pp, ps, fo, sc, ss = parse_streams(r)
            hdr = decode_folder(d, 32+pp, ps, 0, fo[0]); r = R(hdr)
        elif t == 0x01: break
        else: raise ValueError('hdr %x' % t)
    pp = 0; ps = []; fo = []; sc = []; ss = []
    names = []; empty = []; emptyfile = []; attrs = {}
    while True:
        t = r.byte()
        if t == 0: break
        if t == 0x02:  # archive properties
            while r.byte() != 0: r.take(r.num())
        elif t == 0x03: raise ValueError('additional streams')
        elif t == 0x04: pp, ps, fo, sc, ss = parse_streams(r)
        elif t == 0x05:
            nfiles = r.num()
            while True:
                pt = r.byte()
                if pt == 0: break
                sz = r.num(); body = R(r.take(sz))
                if pt == 0x0E: empty = bits(body, nfiles)
                elif pt == 0x0F: emptyfile = bits(body, sum(empty))
                elif pt == 0x11:
                    assert body.byte() == 0
                    raw = body.b[body.p:]
                    names = raw.decode('utf-16-le').split('\x00')[:nfiles]
                elif pt == 0x15:
                    dd = defined(body, nfiles)
                    assert body.byte() == 0
                    for i, x in enumerate(dd):
                        if x: attrs[i] = body.u32()
        else: raise ValueError('top %x' % t)
    if not empty: empty = [False]*nfiles
    entries = []; ei = 0; si = 0
    for i in range(nfiles):
        if empty[i]:
            isdir = not (emptyfile[ei] if ei < len(emptyfile) else False); ei += 1
            entries.append((names[i], None, isdir))
        else:
            entries.append((names[i], si, False)); si += 1
    if mode == '--list':
        k = 0
        for n, s, isd in entries:
            print(('D' if isd else 'F'), (ss[s] if s is not None else 0), n)
        return
    out = sys.argv[2]
    os.makedirs(out, exist_ok=True)
    # decode folders sequentially
    streams = []; pidx = 0
    for f, c in zip(fo, sc):
        npk = len(f['pk'])
        blob = decode_folder(d, 32+pp, ps, pidx, f); pidx += npk
        p = 0
        for _ in range(c):
            streams.append((blob, p)); p += 0  # placeholder
        # slice properly
        streams = streams[:len(streams)-c]
        pos = 0
        base_i = len(streams)
        for j in range(c):
            sz = ss[base_i + j]
            streams.append(blob[pos:pos+sz]); pos += sz
    errs = 0
    for n, s, isd in entries:
        tgt = os.path.join(out, n.replace('\\', '/'))
        if '..' in n.split('/'): continue
        if isd: os.makedirs(tgt, exist_ok=True); continue
        os.makedirs(os.path.dirname(tgt) or out, exist_ok=True)
        with open(tgt, 'wb') as fh:
            if s is not None: fh.write(streams[s])
    print('extracted', len(entries), 'entries')

main()
