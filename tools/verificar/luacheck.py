"""Parser Lua 5.1 (+ alguns extras do Luau) com checagem de escopo: acha erro de sintaxe e nome global desconhecido."""
import re, sys

KW = {'and', 'break', 'do', 'else', 'elseif', 'end', 'false', 'for', 'function', 'if', 'in', 'local', 'nil', 'not', 'or',
      'repeat', 'return', 'then', 'true', 'until', 'while', 'continue'}
GLOBALS = set('''game workspace script Instance Vector3 CFrame Color3 Enum Random RaycastParams TweenInfo UDim2 UDim Vector2
math string table task typeof print warn error pcall ipairs pairs tostring tonumber assert os buffer Content select next
unpack type setmetatable getmetatable require tick time wait delay spawn xpcall rawget rawset utf8 bit32 debug NumberRange
NumberSequence ColorSequence NumberSequenceKeypoint ColorSequenceKeypoint PhysicalProperties Region3 Ray BrickColor
OverlapParams DateTime shared _G coroutine'''.split())

class Tok:
    def __init__(s, k, v, line): s.k, s.v, s.line = k, v, line
    def __repr__(s): return f'{s.k}:{s.v}@{s.line}'

def lex(src):
    toks = []; i = 0; line = 1; n = len(src)
    while i < n:
        c = src[i]
        if c == '\n': line += 1; i += 1; continue
        if c in ' \t\r': i += 1; continue
        if src.startswith('--', i):
            m = re.match(r'--\[(=*)\[', src[i:])
            if m:
                close = ']' + m.group(1) + ']'
                j = src.find(close, i)
                if j < 0: raise SyntaxError(f'comentario longo sem fim, linha {line}')
                line += src.count('\n', i, j); i = j + len(close); continue
            j = src.find('\n', i); i = n if j < 0 else j; continue
        m = re.match(r'\[(=*)\[', src[i:])
        if m:
            close = ']' + m.group(1) + ']'
            j = src.find(close, i)
            if j < 0: raise SyntaxError(f'string longa sem fim, linha {line}')
            toks.append(Tok('str', src[i:j], line)); line += src.count('\n', i, j); i = j + len(close); continue
        if c in '"\'':
            j = i + 1
            while j < n and src[j] != c:
                if src[j] == '\\': j += 1
                if src[j] == '\n': raise SyntaxError(f'string sem fim, linha {line}')
                j += 1
            if j >= n: raise SyntaxError(f'string sem fim, linha {line}')
            toks.append(Tok('str', src[i + 1:j], line)); i = j + 1; continue
        if c == '`': raise SyntaxError(f'string interpolada (crase) na linha {line}')
        m = re.match(r'0[xX][0-9a-fA-F_]+|(\d[\d_]*\.?\d*([eE][+-]?\d+)?|\.\d+([eE][+-]?\d+)?)', src[i:])
        if m and (c.isdigit() or (c == '.' and i + 1 < n and src[i + 1].isdigit())):
            toks.append(Tok('num', m.group(0), line)); i += len(m.group(0)); continue
        m = re.match(r'[A-Za-z_][A-Za-z0-9_]*', src[i:])
        if m:
            w = m.group(0); toks.append(Tok('kw' if w in KW else 'name', w, line)); i += len(w); continue
        for op in ('...', '..', '==', '~=', '<=', '>=', '+=', '-=', '*=', '/=', '::', '->'):
            if src.startswith(op, i): toks.append(Tok('op', op, line)); i += len(op); break
        else:
            if c in '+-*/%^#<>=(){}[];:,.': toks.append(Tok('op', c, line)); i += 1
            else: raise SyntaxError(f'caractere inesperado {c!r} na linha {line}')
    toks.append(Tok('eof', '', line))
    return toks

class P:
    def __init__(s, toks): s.t = toks; s.i = 0; s.scopes = [set()]; s.unknown = []; s.assigned_globals = []
    def peek(s, k=0): return s.t[s.i + k]
    def nxt(s): t = s.t[s.i]; s.i += 1; return t
    def check(s, v): return s.peek().v == v and s.peek().k in ('op', 'kw')
    def accept(s, v):
        if s.check(v): s.i += 1; return True
        return False
    def expect(s, v, ctx=''):
        if not s.accept(v):
            t = s.peek(); raise SyntaxError(f'esperava {v!r} {ctx} mas veio {t.v!r} na linha {t.line}')
    def name(s):
        t = s.nxt()
        if t.k != 'name': raise SyntaxError(f'esperava nome, veio {t.v!r} na linha {t.line}')
        return t
    def declare(s, n): s.scopes[-1].add(n)
    def use(s, t):
        for sc in reversed(s.scopes):
            if t.v in sc: return
        if t.v not in GLOBALS: s.unknown.append((t.v, t.line))
    def push(s): s.scopes.append(set())
    def pop(s): s.scopes.pop()

    def block(s, ends):
        while not (s.peek().k in ('kw', 'eof') and s.peek().v in ends) and s.peek().k != 'eof':
            if s.check('return'):
                s.nxt()
                if not (s.peek().v in ends or s.check(';')) and s.peek().k != 'eof': s.explist()
                s.accept(';')
                if not (s.peek().v in ends): raise SyntaxError(f'codigo depois de return na linha {s.peek().line}')
                return
            if s.check('break') or s.check('continue'): s.nxt(); s.accept(';'); continue
            s.statement()
            s.accept(';')

    def statement(s):
        t = s.peek()
        if t.v == 'local' and t.k == 'kw':
            s.nxt()
            if s.accept('function'):
                n = s.name(); s.declare(n.v); s.funcbody(); return
            names = [s.name().v]
            while s.accept(','): names.append(s.name().v)
            if s.accept('='): s.explist()
            for n in names: s.declare(n)
            return
        if t.v == 'function' and t.k == 'kw':
            s.nxt(); n = s.name(); s.use(n)
            is_method = False
            while s.check('.') or s.check(':'):
                if s.nxt().v == ':': is_method = True
                s.name()
            s.funcbody(method=is_method); return
        if t.v == 'if':
            s.nxt(); s.expr(); s.expect('then', 'no if'); s.push(); s.block({'elseif', 'else', 'end'}); s.pop()
            while s.accept('elseif'): s.expr(); s.expect('then', 'no elseif'); s.push(); s.block({'elseif', 'else', 'end'}); s.pop()
            if s.accept('else'): s.push(); s.block({'end'}); s.pop()
            s.expect('end', f'(if da linha {t.line})'); return
        if t.v == 'while':
            s.nxt(); s.expr(); s.expect('do'); s.push(); s.block({'end'}); s.pop(); s.expect('end', f'(while da linha {t.line})'); return
        if t.v == 'do':
            s.nxt(); s.push(); s.block({'end'}); s.pop(); s.expect('end', f'(do da linha {t.line})'); return
        if t.v == 'repeat':
            s.nxt(); s.push(); s.block({'until'}); s.expect('until'); s.expr(); s.pop(); return
        if t.v == 'for':
            s.nxt(); n1 = s.name()
            if s.accept('='):
                s.expr(); s.expect(','); s.expr()
                if s.accept(','): s.expr()
                names = [n1.v]
            else:
                names = [n1.v]
                while s.accept(','): names.append(s.name().v)
                s.expect('in'); s.explist()
            s.expect('do'); s.push()
            for n in names: s.declare(n)
            s.block({'end'}); s.pop(); s.expect('end', f'(for da linha {t.line})'); return
        # chamada ou atribuicao
        first = s.suffixed()
        if s.check('=') or s.check(','):
            targets = [first]
            while s.accept(','): targets.append(s.suffixed())
            s.expect('='); s.explist()
            for kind, tok in targets:
                if kind == 'call': raise SyntaxError(f'nao da para atribuir a chamada na linha {tok.line}')
            return
        for op in ('+=', '-=', '*=', '/='):
            if s.accept(op): s.expr(); return
        if first[0] != 'call':
            raise SyntaxError(f'expressao solta (nao e chamada) na linha {first[1].line}')

    def funcbody(s, method=False):
        s.expect('('); s.push()
        if method: s.declare('self')
        if not s.check(')'):
            while True:
                if s.accept('...'): break
                s.declare(s.name().v)
                if not s.accept(','): break
        s.expect(')'); s.block({'end'}); s.pop(); s.expect('end', '(funcao)')

    def primary(s):
        t = s.peek()
        if t.k == 'name': s.nxt(); s.use(t); return ('name', t)
        if s.accept('('): s.expr(); s.expect(')'); return ('paren', t)
        raise SyntaxError(f'expressao inesperada {t.v!r} na linha {t.line}')

    def suffixed(s):
        kind, tok = s.primary()
        while True:
            if s.accept('.'): s.name(); kind = 'index'
            elif s.accept('['): s.expr(); s.expect(']'); kind = 'index'
            elif s.accept(':'): s.name(); s.args(); kind = 'call'
            elif s.check('(') or s.check('{') or s.peek().k == 'str': s.args(); kind = 'call'
            else: return (kind, tok)

    def args(s):
        if s.peek().k == 'str': s.nxt(); return
        if s.check('{'): s.table(); return
        s.expect('(')
        if not s.check(')'): s.explist()
        s.expect(')')

    def table(s):
        s.expect('{')
        while not s.check('}'):
            if s.accept('['): s.expr(); s.expect(']'); s.expect('='); s.expr()
            elif s.peek().k == 'name' and s.peek(1).v == '=' and s.peek(1).k == 'op': s.nxt(); s.nxt(); s.expr()
            else: s.expr()
            if not (s.accept(',') or s.accept(';')): break
        s.expect('}', '(tabela)')

    def explist(s):
        s.expr()
        while s.accept(','): s.expr()

    BIN = {'or': 1, 'and': 2, '<': 3, '>': 3, '<=': 3, '>=': 3, '~=': 3, '==': 3, '..': 5, '+': 6, '-': 6,
           '*': 7, '/': 7, '%': 7, '^': 10}

    def simple(s):
        t = s.peek()
        if t.k in ('num', 'str'): s.nxt(); return
        if t.k == 'kw' and t.v in ('nil', 'true', 'false'): s.nxt(); return
        if s.accept('...'): return
        if s.check('{'): s.table(); return
        if t.k == 'kw' and t.v == 'function': s.nxt(); s.funcbody(); return
        if t.k == 'kw' and t.v == 'if':  # if-expressao do Luau
            s.nxt(); s.expr(); s.expect('then'); s.expr()
            while s.accept('elseif'): s.expr(); s.expect('then'); s.expr()
            s.expect('else'); s.expr(); return
        s.suffixed()

    def expr(s, limit=0):
        t = s.peek()
        if (t.k == 'kw' and t.v == 'not') or (t.k == 'op' and t.v in ('-', '#')):
            s.nxt(); s.expr(8)
        else:
            s.simple()
        while True:
            t = s.peek()
            if t.k in ('op', 'kw') and t.v in s.BIN and s.BIN[t.v] > limit:
                s.nxt()
                p = s.BIN[t.v]
                s.expr(p - 1 if t.v in ('..', '^') else p)
            else:
                return

def check(path, extra_globals=()):
    src = open(path, encoding='utf-8').read()
    toks = lex(src)
    p = P(toks)
    p.scopes[0].update(extra_globals)
    p.block({'eof'})
    if p.peek().k != 'eof': raise SyntaxError(f'sobrou {p.peek().v!r} na linha {p.peek().line}')
    return p.unknown

if __name__ == '__main__':
    ok = True
    for f in sys.argv[1:]:
        try:
            unk = check(f)
            print(f, 'SINTAXE OK', ('| nomes desconhecidos: ' + ', '.join(f'{n}@{l}' for n, l in unk)) if unk else '| escopo OK')
            if unk: ok = False
        except SyntaxError as e:
            print(f, 'ERRO:', e); ok = False
    sys.exit(0 if ok else 1)
