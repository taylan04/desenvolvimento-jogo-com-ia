import struct, sys, json, zstandard, lz4.block

def read_rbxl(path):
    data = open(path, 'rb').read()
    assert data[:8] == b'<roblox!', 'not binary rbxl'
    pos = 14
    ver, ncls, ninst = struct.unpack_from('<Hii', data, pos); pos += 2 + 8 + 8
    chunks = []
    zd = zstandard.ZstdDecompressor()
    while pos < len(data):
        name = data[pos:pos+4]; clen, ulen, _ = struct.unpack_from('<III', data, pos+4); pos += 16
        if clen == 0:
            body = data[pos:pos+ulen]; pos += ulen
        else:
            raw = data[pos:pos+clen]; pos += clen
            if raw[:4] == b'\x28\xb5\x2f\xfd':
                body = zd.decompress(raw, max_output_size=ulen)
            else:
                body = lz4.block.decompress(raw, uncompressed_size=ulen)
        chunks.append((name, body))
        if name == b'END\x00': break
    return chunks

def rstr(b, p):
    n = struct.unpack_from('<I', b, p)[0]; return b[p+4:p+4+n], p+4+n

def deinterleave_i32(b, p, n):
    out = []
    for i in range(n):
        v = (b[p+i] << 24) | (b[p+n+i] << 16) | (b[p+2*n+i] << 8) | b[p+3*n+i]
        v = (v >> 1) ^ -(v & 1)
        out.append(v)
    return out, p + 4*n

def refs(b, p, n):
    vals, p = deinterleave_i32(b, p, n)
    acc = 0; out = []
    for v in vals:
        acc += v; out.append(acc)
    return out, p

def parse(path):
    chunks = read_rbxl(path)
    classes = {}  # id -> (name, [refs])
    inst = {}     # ref -> dict
    parent = {}
    for name, b in chunks:
        if name == b'INST':
            cid = struct.unpack_from('<i', b, 0)[0]
            cname, p = rstr(b, 4)
            fmt = b[p]; p += 1
            n = struct.unpack_from('<i', b, p)[0]; p += 4
            rs, p = refs(b, p, n)
            classes[cid] = (cname.decode(), rs)
            for r in rs:
                inst[r] = {'class': cname.decode(), 'props': {}}
    for name, b in chunks:
        if name == b'PROP':
            cid = struct.unpack_from('<i', b, 0)[0]
            pname, p = rstr(b, 4)
            pname = pname.decode()
            t = b[p]; p += 1
            rs = classes[cid][1]
            if t == 0x01 and pname in ('Name', 'Source', 'Tags', 'AttributesSerialize', 'Value', 'Text', 'MeshId', 'TextureID', 'SoundId', 'Texture', 'ColorMap'):
                for r in rs:
                    s, p = rstr(b, p)
                    inst[r]['props'][pname] = s
            elif t == 0x02 and pname in ('Disabled', 'Enabled', 'Anchored'):
                for i, r in enumerate(rs):
                    inst[r]['props'][pname] = bool(b[p+i])
            elif t == 0x12 and pname == 'RunContext':
                vals = struct.unpack_from('>' + 'I'*len(rs), b, p)
                for r, v in zip(rs, vals): inst[r]['props'][pname] = v
            elif t == 0x0E and pname in ('Size',):  # Vector3 interleaved floats
                n = len(rs)
                def rf(off):
                    out=[]
                    for i in range(n):
                        v=(b[off+i]<<24)|(b[off+n+i]<<16)|(b[off+2*n+i]<<8)|b[off+3*n+i]
                        v=((v>>1)|((v&1)<<31))&0xffffffff
                        out.append(struct.unpack('>f', v.to_bytes(4,'big'))[0])
                    return out
                xs=rf(p); ys=rf(p+4*n); zs=rf(p+8*n)
                for r,x,y,z in zip(rs,xs,ys,zs): inst[r]['props'][pname]=(x,y,z)
            elif t == 0x10 and pname == 'CFrame':
                n = len(rs); q = p; rots=[]
                for i in range(n):
                    rid = b[q]; q += 1
                    if rid == 0: q += 36
                    rots.append(rid)
                def rf(off):
                    out=[]
                    for i in range(n):
                        v=(b[off+i]<<24)|(b[off+n+i]<<16)|(b[off+2*n+i]<<8)|b[off+3*n+i]
                        v=((v>>1)|((v&1)<<31))&0xffffffff
                        out.append(struct.unpack('>f', v.to_bytes(4,'big'))[0])
                    return out
                xs=rf(q); ys=rf(q+4*n); zs=rf(q+8*n)
                for r,x,y,z in zip(rs,xs,ys,zs): inst[r]['props']['Pos']=(x,y,z)
        elif name == b'PRNT':
            n = struct.unpack_from('<i', b, 1)[0]
            ch, p = refs(b, 5, n)
            pa, p = refs(b, p, n)
            for c, pr in zip(ch, pa): parent[c] = pr
    for r, d in inst.items():
        d['ref'] = r
        d['parent'] = parent.get(r, -1)
        d['name'] = d['props'].get('Name', b'').decode('utf-8', 'replace')
    return inst

if __name__ == '__main__':
    import pickle
    inst = parse(sys.argv[1])
    pickle.dump(inst, open(sys.argv[2], 'wb'))
    print(len(inst), 'instances')
