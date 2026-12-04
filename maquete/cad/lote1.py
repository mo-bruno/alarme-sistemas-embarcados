"""Lote 1 da maquete G6: peca de teste, clipes e placas da base A1, A2, B1, B2.

Coordenadas de projeto em mm: X direita, Y fundo, Z cima; mesa em z=0, piso em z=ZD.
Cada peca e exportada ja na posicao de impressao (face boa na mesa da impressora).
"""
import os, cadquery as cq
from cadquery.selectors import BoxSelector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'saida_lote1')
ZD, TD, TSK = 32.0, 1.6, 1.6          # altura da base, tampo, saia externa
GS, LAND, SV, SC = 0.15, 0.6, 0.6, 1.0  # folga na emenda, faixa plana, parte reta e chanfro do assento
G = 0.25                               # folga do modulo no assento
ZF0, ZR0 = 4.0, 18.0                   # inicio das abas de emenda e das bordas das baias
TF = 1.6                               # piso do modulo


def bx(x0, x1, y0, y1, z0, z1):
    return cq.Workplane("XY").box(x1 - x0, y1 - y0, z1 - z0, centered=False).translate((x0, y0, z0))


def pocket(b, ztop=ZD):
    """Volume a retirar para a baia: reto 0,6 mm, chanfro de 45 graus por 1,0 mm e furo livre abaixo."""
    bx0, bx1, by0, by1 = b
    cx, cy, w, h = (bx0 + bx1) / 2, (by0 + by1) / 2, bx1 - bx0, by1 - by0
    top = bx(bx0, bx1, by0, by1, ztop - SV, ztop + 2)
    taper = (cq.Workplane("XY").workplane(offset=ztop - SV - SC).center(cx, cy).rect(w - 2 * SC, h - 2 * SC)
             .workplane(offset=SC).rect(w, h).loft(combine=True))
    bot = bx(bx0 + SC, bx1 - SC, by0 + SC, by1 - SC, -40, ztop - SV - SC)
    return top.union(taper).union(bot)


def tile(r, outer, seams, bay, bay_seam, corner=None, windows=(), cuts=()):
    x0, x1, y0, y1 = r
    ex0 = x0 + (GS if 'L' in seams else 0); ex1 = x1 - (GS if 'R' in seams else 0)
    ey0 = y0 + (GS if 'F' in seams else 0); ey1 = y1 - (GS if 'B' in seams else 0)
    s = bx(ex0, ex1, ey0, ey1, 0, ZD)
    if corner:
        cxr, cyr = corner
        s = s.edges(BoxSelector((cxr - 0.5, cyr - 0.5, -1), (cxr + 0.5, cyr + 0.5, ZD + 1))).fillet(2.0)
    es = []
    if 'L' in outer: es += s.edges(BoxSelector((ex0 - 0.1, ey0 - 1, ZD - 0.1), (ex0 + 0.1, ey1 + 1, ZD + 0.1))).vals()
    if 'R' in outer: es += s.edges(BoxSelector((ex1 - 0.1, ey0 - 1, ZD - 0.1), (ex1 + 0.1, ey1 + 1, ZD + 0.1))).vals()
    if 'F' in outer: es += s.edges(BoxSelector((ex0 - 1, ey0 - 0.1, ZD - 0.1), (ex1 + 1, ey0 + 0.1, ZD + 0.1))).vals()
    if 'B' in outer: es += s.edges(BoxSelector((ex0 - 1, ey1 - 0.1, ZD - 0.1), (ex1 + 1, ey1 + 0.1, ZD + 0.1))).vals()
    if corner:
        cxr, cyr = corner
        es += s.edges(BoxSelector((cxr - 2.2, cyr - 2.2, ZD - 0.1), (cxr + 2.2, cyr + 2.2, ZD + 0.1))).vals()
    seen, uniq = set(), []
    for e in es:
        k = tuple(round(v, 3) for v in e.Center().toTuple())
        if k not in seen:
            seen.add(k); uniq.append(e)
    s = s.newObject(uniq).chamfer(0.4)
    ix0 = ex0 + (TSK if 'L' in outer else -1); ix1 = ex1 - (TSK if 'R' in outer else -1)
    iy0 = ey0 + (TSK if 'F' in outer else -1); iy1 = ey1 - (TSK if 'B' in outer else -1)
    s = s.cut(bx(ix0, ix1, iy0, iy1, -1, ZD - TD))
    fl = TSK
    if 'L' in seams: s = s.union(bx(ex0, ex0 + fl, ey0, ey1, ZF0, ZD))
    if 'R' in seams: s = s.union(bx(ex1 - fl, ex1, ey0, ey1, ZF0, ZD))
    if 'F' in seams: s = s.union(bx(ex0, ex1, ey0, ey0 + fl, ZF0, ZD))
    if 'B' in seams: s = s.union(bx(ex0, ex1, ey1 - fl, ey1, ZF0, ZD))
    if bay:
        bx0, bx1, by0, by1 = bay
        ya, yb = max(ey0, by0 - 0.6), min(ey1, by1 + 0.6)
        xa, xb = max(ex0, bx0 - 0.6), min(ex1, bx1 + 0.6)
        for sd in 'LRFB':
            if sd in bay_seam:
                continue
            if sd == 'L': s = s.union(bx(bx0 - 0.6, bx0 + SC, ya, yb, ZR0, ZD))
            if sd == 'R': s = s.union(bx(bx1 - SC, bx1 + 0.6, ya, yb, ZR0, ZD))
            if sd == 'F': s = s.union(bx(xa, xb, by0 - 0.6, by0 + SC, ZR0, ZD))
            if sd == 'B': s = s.union(bx(xa, xb, by1 - SC, by1 + 0.6, ZR0, ZD))
        s = s.cut(pocket(bay))
    for (wa, wb) in windows:
        s = s.cut(bx(wa, wb, y0 - 1, y0 + TSK + 1, 8, 24))
    for c in cuts:
        s = s.cut(bx(*c))
    return s.clean()


def to_print(s, flip=True):
    if flip:
        s = s.rotate((0, 0, 0), (1, 0, 0), 180)
    bb = s.val().BoundingBox()
    return s.translate((-bb.xmin, -bb.ymin, -bb.zmin))


def muro_slots(side, cs, pos):
    out = []
    for c in cs:
        if side in 'LR':
            out.append((pos - 1.15, pos + 1.15, c - 5.15, c + 5.15, ZD - TD - 1, ZD + 1))
        else:
            out.append((c - 5.15, c + 5.15, pos - 1.15, pos + 1.15, ZD - TD - 1, ZD + 1))
    return out


E = GS + LAND
TILES = {
    'A1': dict(r=(0, 180, 0, 120), outer='LF', seams='RB', bay=(30, 180 - E, 20, 120 - E), bay_seam='RB', corner=(0, 0),
               windows=[(20 + 36 * k, 52 + 36 * k) for k in range(4)],
               cuts=[(11, 25, 117, 121, -1, 16), (22, 31.2, 64, 76, 17, ZD + 2)]
               + muro_slots('L', (25, 62, 100), 6.0) + muro_slots('F', (30, 93, 155), 6.0)),
    'A2': dict(r=(180, 360, 0, 120), outer='RF', seams='LB', bay=(180 + E, 330, 20, 120 - E), bay_seam='LB', corner=(360, 0),
               windows=[(200 + 36 * k, 232 + 36 * k) for k in range(4)],
               cuts=[(335, 349, 117, 121, -1, 16)] + muro_slots('R', (25, 62, 100), 354.0) + muro_slots('F', (205, 267, 330), 6.0)),
    'B1': dict(r=(0, 180, 120, 230), outer='L', seams='RFB', bay=(30, 180 - E, 120 + E, 220), bay_seam='RF',
               cuts=[(11, 25, 119, 123, -1, 16), (11, 25, 227, 231, -1, 16), (93, 107, 227, 231, -1, 16)]
               + muro_slots('L', (140, 175, 210), 6.0)),
    'B2': dict(r=(180, 360, 120, 230), outer='R', seams='LFB', bay=(180 + E, 330, 120 + E, 220), bay_seam='LF',
               cuts=[(335, 349, 119, 123, -1, 16), (335, 349, 227, 231, -1, 16), (253, 267, 227, 231, -1, 16)]
               + muro_slots('R', (140, 175, 210), 354.0)),
}


def module_floor(bay):
    """Piso do modulo que assenta na baia: folga G, reto 0,85 e chanfro de 0,75 embaixo."""
    bx0, bx1, by0, by1 = bay
    f = bx(bx0 + G, bx1 - G, by0 + G, by1 - G, ZD - TF, ZD)
    return f.faces("<Z").edges().chamfer(TF - SV - G + 0.1)


def clip(slot, marks):
    w, h, ln, pr = slot + 3.6, 10.0, 12.0, 1.8
    s = bx(0, w, 0, h, 0, ln).cut(bx(pr, pr + slot, 2, h + 1, -1, ln + 1))
    es = s.edges(BoxSelector((pr - 0.1, h - 0.1, -1), (pr + 0.1, h + 0.1, ln + 1))).vals()
    es += s.edges(BoxSelector((pr + slot - 0.1, h - 0.1, -1), (pr + slot + 0.1, h + 0.1, ln + 1))).vals()
    s = s.newObject(es).chamfer(0.6)
    for i in range(marks):
        xm = w / 2 - (marks - 1) * 0.9 + i * 1.8
        s = s.cut(bx(xm - 0.4, xm + 0.4, -1, 0.5, -1, ln + 1))
    return s.clean()


def test_tile():
    s = bx(0, 60, 0, 45, ZD - TD, ZD)
    s = s.union(bx(0, 3.4, 0, 45, ZD - 13, ZD))
    s = s.union(bx(25 - 0.6, 25 + SC, 20 - 0.6, 45, ZD - 12, ZD)).union(bx(25 - 0.6, 60, 20 - 0.6, 20 + SC, ZD - 12, ZD))
    s = s.cut(pocket((25, 90, 20, 80)))
    s = s.cut(bx(11.85, 14.15, 26.85, 37.15, ZD - TD - 1, ZD + 1))
    return s.clean()


def test_module():
    f = bx(0, 30, 0, 22, 0, TF)
    es = f.edges(BoxSelector((-0.1, -1, -0.1), (0.1, 23, 0.1))).vals() + f.edges(BoxSelector((-1, -0.1, -0.1), (31, 0.1, 0.1))).vals()
    f = f.newObject(es).chamfer(TF - SV - G + 0.1)
    return f.union(bx(0, 2, 0, 22, TF, TF + 14)).union(bx(0, 30, 0, 2, TF, TF + 14)).clean()


def test_muro():
    return (cq.Workplane("XY").polyline([(0, 3), (10, 3), (10, 0), (20, 0), (20, 3), (30, 3), (30, 17), (0, 17)]).close().extrude(2.0))


def export(shape, name):
    os.makedirs(OUT + '/step', exist_ok=True)
    cq.exporters.export(shape, f'{OUT}/{name}.stl', tolerance=0.01, angularTolerance=0.1)
    cq.exporters.export(shape, f'{OUT}/step/{name}.step')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    solids = {}
    for i, (k, t) in enumerate(TILES.items()):
        s = tile(**t)
        solids[k] = s
        export(to_print(s), f'{i + 2:02d}_base_{k}__x1')
        bb = s.val().BoundingBox()
        print(k, 'volume cm3', round(s.val().Volume() / 1000, 1), 'bbox', round(bb.xlen, 2), round(bb.ylen, 2), round(bb.zlen, 2))
    for letter, slot, marks in (('A', 3.3, 1), ('B', 3.5, 2), ('C', 3.7, 3)):
        export(clip(slot, marks), f'01_clipe_{letter}_{str(slot).replace(".", "")}__x16')
    # placa de teste: tudo junto
    tt = to_print(test_tile())
    tm = test_module().translate((66, 0, 0))
    mu = test_muro().translate((66, 28, 0))
    cl = [clip(sl, mk).translate((100 + j * 12, 0, 0)) for j, (sl, mk) in enumerate(((3.3, 1), (3.5, 2), (3.7, 3)))]
    comp = cq.Compound.makeCompound([x.val() for x in [tt, tm, mu] + cl])
    export(cq.Workplane(obj=comp), '00_TESTE_folgas__imprimir_primeiro')
    bb = comp.BoundingBox()
    print('teste bbox', round(bb.xlen, 1), round(bb.ylen, 1), round(bb.zlen, 1))
    # conferencia de encaixe: pisos dos modulos nao podem invadir as placas
    for k, t in TILES.items():
        mf = module_floor(t['bay'])
        inter = solids[k].intersect(mf)
        v = inter.val().Volume() if inter.vals() else 0.0
        print('interferencia piso x placa', k, round(v, 3), 'mm3')
