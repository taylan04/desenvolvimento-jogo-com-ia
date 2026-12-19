"""Exporta a mumia para o jogo: malhas reduzidas com cor e sombra assadas nos vertices.
Roda no Blender em segundo plano. Nao salva nada no .blend original."""
import bpy, bmesh, json, sys, os, time

OUT = sys.argv[-1]
# alvo de triangulos por objeto (passe 1 = detalhado, passe 2 = leve)
ALVO = {
    'Mumia_corpo': 2600, 'Mumia_cabeca': 1700, 'Mumia_elmo': 3600,
    'Mumia_mao_direita': 700, 'Mumia_mao_esquerda': 800,
    'Faixas_Mumia linho': 6500, 'Faixas_Mumia linho escuro': 2200,
    'Metal_Mumia colar': 1500, 'Metal_Mumia ouro envelhecido': 1900, 'Metal_Mumia esmalte vermelho': 84,
    'Corpo_Mumia olho': 252, 'Corpo_Mumia unha': 300,
    'Arma_Mumia couro do cabo': 108, 'Arma_Mumia lamina': 420, 'Arma_Mumia ouro envelhecido': 296,
}
FORA = {'Chao', 'Rastro_Mumia rastro'}

sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 24
for o in bpy.data.objects:
    if o.name in FORA:
        o.hide_render = True
        o.hide_set(True)

dg = bpy.context.evaluated_depsgraph_get()

def reduced_copy(src, target, tag):
    ev = src.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(src.name + tag, me)
    ob.matrix_world = src.matrix_world.copy()
    sc.collection.objects.link(ob)
    n = len(me.polygons)
    if n > target:
        m = ob.modifiers.new('dec', 'DECIMATE')
        m.ratio = target / n
        m.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = ob
        for o in bpy.context.selected_objects: o.select_set(False)
        ob.select_set(True)
        bpy.ops.object.modifier_apply(modifier='dec')
    return ob

def bake(src, ob, attr):
    # cor do material lida na malha ORIGINAL (raios saem de fora da malha reduzida)
    me = ob.data
    if attr in me.color_attributes: me.color_attributes.remove(me.color_attributes[attr])
    ca = me.color_attributes.new(attr, 'FLOAT_COLOR', 'POINT')
    me.color_attributes.active_color = ca
    for o in bpy.context.selected_objects: o.select_set(False)
    src.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, target='VERTEX_COLORS',
                        use_selected_to_active=True, cage_extrusion=0.015, max_ray_distance=0.08)

def emission_color(mat):
    """cor de emissao (olhos) e se a superficie e metal"""
    em, metal, rough = None, 0.0, .5
    if mat and mat.node_tree:
        for n in mat.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                metal = float(n.inputs['Metallic'].default_value)
                rough = float(n.inputs['Roughness'].default_value)
                s = n.inputs.get('Emission Strength')
                if s and s.default_value > 0:
                    c = n.inputs['Emission Color'].default_value
                    em = [c[0], c[1], c[2], s.default_value]
            if n.type == 'EMISSION':
                c = n.inputs['Color'].default_value
                em = [c[0], c[1], c[2], n.inputs['Strength'].default_value]
    return em, metal, rough

# metal: o bake de cor difusa devolve preto; zera o Metallic so durante o bake
metal_info = {}
for m in bpy.data.materials:
    if m.node_tree:
        for n in m.node_tree.nodes:
            if n.type == 'BSDF_PRINCIPLED':
                inp = n.inputs['Metallic']
                metal_info[m.name] = (inp.default_value, inp.is_linked)
                if inp.is_linked:
                    for l in list(inp.links): m.node_tree.links.remove(l)
                inp.default_value = 0.0
result = {}
originals = [o for o in bpy.data.objects if o.type == 'MESH' and o.name in ALVO]
for passo, fator in ((1, 1.0), (2, .45)):
    copies = []
    for o in originals:
        t0 = time.time()
        c = reduced_copy(o, max(60, int(ALVO[o.name] * fator)), f'__p{passo}')
        copies.append((o, c))
    for o, c in copies:
        bake(o, c, 'cor')
        me = c.data
        mw = c.matrix_world
        verts = [list(mw @ v.co) for v in me.vertices]
        cor = me.color_attributes['cor'].data
        cols = [list(cor[i].color[:3]) for i in range(len(me.vertices))]
        aos = []
        tris = [list(p.vertices) for p in me.polygons if len(p.vertices) == 3]
        mat = o.material_slots[0].material if o.material_slots else None
        em, metal, rough = emission_color(mat)
        metal = float(metal_info.get(mat.name, (0, False))[0]) if mat else 0.0
        result.setdefault(o.name, {})[passo] = dict(v=verts, c=cols, ao=aos, f=tris, em=em, metal=metal, rough=rough)
        print('ok', passo, o.name, len(verts), len(tris), flush=True)
    for o, c in copies:
        bpy.data.objects.remove(c, do_unlink=True)

# luz dos olhos (posicao e cor)
L = bpy.data.objects.get('Brilho dos olhos')
if L:
    result['_luz_olhos'] = dict(pos=list(L.matrix_world.translation), cor=list(L.data.color), energia=L.data.energy)
json.dump(result, open(os.path.join(OUT, 'mumia_export.json'), 'w'))
print('FIM')
