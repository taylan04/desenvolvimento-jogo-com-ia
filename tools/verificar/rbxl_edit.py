"""Edicao de .rbxl binario: trocar propriedades e ADICIONAR instancias clonando uma existente da mesma classe.
So decodifica as classes que forem tocadas. Tipos suportados nessas classes:
0x01 string, 0x02 bool, 0x12 enum, 0x1B int64, 0x1C sharedstring, 0x1F UniqueId, 0x21 SecurityCapabilities."""
import struct, uuid, os, random
import zstandard, lz4.block

FIXED = {0x12: 4, 0x1B: 8, 0x1C: 4, 0x1F: 16, 0x21: 8, 0x03: 4}

def _rstr(b, p):
    n = struct.unpack_from('<I', b, p)[0]
    return b[p + 4:p + 4 + n], p + 4 + n

def _wstr(s):
    return struct.pack('<I', len(s)) + s

def _deint(b, p, n, w):
    rows = [bytearray(w) for _ in range(n)]
    for k in range(w):
        seg = b[p + k * n:p + (k + 1) * n]
        for i in range(n): rows[i][k] = seg[i]
    return [bytes(r) for r in rows], p + n * w

def _int(rows):
    n = len(rows); w = len(rows[0]) if rows else 0
    out = bytearray(n * w)
    for k in range(w):
        for i in range(n): out[k * n + i] = rows[i][k]
    return bytes(out)

def _zz(v): return ((v << 1) ^ (v >> 31)) & 0xffffffff
def _unzz(u): return (u >> 1) ^ -(u & 1)

def _read_refs(b, p, n):
    rows, p = _deint(b, p, n, 4)
    acc = 0; out = []
    for r in rows:
        acc += _unzz(struct.unpack('>I', r)[0]); out.append(acc)
    return out, p

def _write_refs(refs):
    rows = []; prev = 0
    for r in refs:
        rows.append(struct.pack('>I', _zz(r - prev))); prev = r
    return _int(rows)

class Place:
    def __init__(self, path):
        data = open(path, 'rb').read()
        self.header = bytearray(data[:32])
        pos = 32
        zd = zstandard.ZstdDecompressor()
        self.chunks = []   # [name, raw_bytes, body, dirty]
        while pos < len(data):
            name = data[pos:pos + 4]
            clen, ulen, _ = struct.unpack_from('<III', data, pos + 4)
            size = clen if clen else ulen
            raw = data[pos:pos + 16 + size]
            braw = data[pos + 16:pos + 16 + size]
            if clen == 0: body = braw
            elif braw[:4] == b'\x28\xb5\x2f\xfd': body = zd.decompress(braw, max_output_size=ulen)
            else: body = lz4.block.decompress(braw, uncompressed_size=ulen)
            self.chunks.append([name, raw, body, False])
            pos += 16 + size
            if name == b'END\x00': break
        self.classes = {}   # cid -> dict(name, fmt, refs, chunk)
        self.byname = {}
        for c in self.chunks:
            if c[0] == b'INST':
                b = c[2]; cid = struct.unpack_from('<i', b, 0)[0]
                nm, p = _rstr(b, 4); fmt = b[p]; p += 1
                n = struct.unpack_from('<i', b, p)[0]; p += 4
                refs, p = _read_refs(b, p, n)
                self.classes[cid] = dict(name=nm.decode(), fmt=fmt, refs=refs, chunk=c, tail=b[p:])
                self.byname[nm.decode()] = cid
        self.props = {}     # cid -> {pname: [type, values(list per instance), chunk]}
        self.parent = {}
        self.order = []
        for c in self.chunks:
            if c[0] == b'PRNT':
                b = c[2]; n = struct.unpack_from('<i', b, 1)[0]
                ch, p = _read_refs(b, 5, n); pa, _ = _read_refs(b, p, n)
                self.order = ch
                self.parent = dict(zip(ch, pa))
                self.prnt = c
        self.names = {}
        for c in self.chunks:
            if c[0] == b'PROP':
                b = c[2]; cid = struct.unpack_from('<i', b, 0)[0]; pn, p = _rstr(b, 4)
                if pn == b'Name' and b[p] == 1:
                    p += 1
                    for r in self.classes[cid]['refs']:
                        s, p = _rstr(b, p); self.names[r] = s.decode('utf-8', 'replace')

    def path(self, r):
        out = []
        while r != -1 and r in self.names:
            out.append(self.names[r]); r = self.parent.get(r, -1)
        return '/'.join(reversed(out))

    def find(self, cname, path):
        cid = self.byname[cname]
        for r in self.classes[cid]['refs']:
            if self.path(r) == path: return r
        return None

    def _decode_class(self, cid):
        if cid in self.props: return
        n = len(self.classes[cid]['refs'])
        cols = {}
        for c in self.chunks:
            if c[0] != b'PROP': continue
            b = c[2]
            if struct.unpack_from('<i', b, 0)[0] != cid: continue
            pn, p = _rstr(b, 4); t = b[p]; p += 1
            if t == 0x01:
                vals = []
                for _ in range(n):
                    s, p = _rstr(b, p); vals.append(s)
            elif t == 0x02:
                vals = [bytes([x]) for x in b[p:p + n]]; p += n
            elif t in FIXED:
                vals, p = _deint(b, p, n, FIXED[t])
            else:
                raise ValueError(f'tipo {hex(t)} nao suportado em {self.classes[cid]["name"]}.{pn.decode()}')
            assert p == len(b), (pn, p, len(b))
            cols[pn.decode()] = [t, vals, c]
        self.props[cid] = cols

    def get(self, ref, pname):
        cid = self._cid(ref); self._decode_class(cid)
        i = self.classes[cid]['refs'].index(ref)
        return self.props[cid][pname][1][i]

    def _cid(self, ref):
        for cid, c in self.classes.items():
            if ref in c['refs']: return cid
        raise KeyError(ref)

    def set(self, ref, pname, value):
        cid = self._cid(ref); self._decode_class(cid)
        i = self.classes[cid]['refs'].index(ref)
        col = self.props[cid][pname]
        if col[0] == 0x01 and isinstance(value, str): value = value.encode('utf-8')
        col[1][i] = value
        col[2][3] = True

    def clone(self, template, name, parent):
        """cria uma instancia nova igual a template (mesma classe), com outro nome e pai"""
        cid = self._cid(template); self._decode_class(cid)
        cls = self.classes[cid]
        assert cls['fmt'] == 0, 'classe de servico'
        i = cls['refs'].index(template)
        allrefs = [r for c in self.classes.values() for r in c['refs']]
        new = max(allrefs) + 1
        cls['refs'].append(new)
        cls['chunk'][3] = True
        for pn, col in self.props[cid].items():
            v = col[1][i]
            if pn == 'Name': v = name.encode('utf-8')
            elif pn == 'ScriptGuid': v = ('{' + str(uuid.uuid4()).upper() + '}').encode()
            elif col[0] == 0x1F:
                if any(v):
                    existing = set(col[1])
                    while True:
                        nv = bytearray(v)
                        for k in range(8): nv[k] = random.randrange(256)
                        nv = bytes(nv)
                        if nv not in existing: break
                    v = nv
            col[1].append(v)
            col[2][3] = True
        self.order.append(new)
        self.parent[new] = parent
        self.names[new] = name
        self.prnt[3] = True
        n = struct.unpack_from('<i', self.header, 20)[0]
        struct.pack_into('<i', self.header, 20, n + 1)
        return new

    def save(self, path):
        # recodifica o que mudou
        for cid, cls in self.classes.items():
            c = cls['chunk']
            if c[3]:
                nm = cls['name'].encode()
                c[2] = struct.pack('<i', cid) + _wstr(nm) + bytes([cls['fmt']]) + struct.pack('<i', len(cls['refs'])) + _write_refs(cls['refs']) + cls['tail']
        for cid, cols in self.props.items():
            for pn, (t, vals, c) in cols.items():
                if not c[3]: continue
                body = struct.pack('<i', cid) + _wstr(pn.encode()) + bytes([t])
                if t == 0x01: body += b''.join(_wstr(v) for v in vals)
                elif t == 0x02: body += b''.join(vals)
                else: body += _int(vals)
                c[2] = body
        if self.prnt[3]:
            ch = self.order
            self.prnt[2] = b'\x00' + struct.pack('<i', len(ch)) + _write_refs(ch) + _write_refs([self.parent[r] for r in ch])
        out = bytearray(self.header)
        for name, raw, body, dirty in self.chunks:
            if dirty:
                out += name + struct.pack('<III', 0, len(body), 0) + body
            else:
                out += raw
        open(path, 'wb').write(bytes(out))

def attrs_blob(items):
    """items: [(nome, ('s', texto) | ('b', bool) | ('d', numero))]"""
    out = struct.pack('<I', len(items))
    for k, (t, v) in items:
        out += _wstr(k.encode())
        if t == 's': out += b'\x02' + _wstr(v.encode())
        elif t == 'b': out += b'\x03' + bytes([1 if v else 0])
        elif t == 'd': out += b'\x06' + struct.pack('<d', float(v))
    return out
