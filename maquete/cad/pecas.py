"""Pecas dos lotes 2 e 3 da maquete G6, todas em coordenadas de MONTAGEM (mm).

X direita, Y fundo, Z cima; mesa em z = 0, piso em z = ZD. Reaproveita a geometria do lote 1
(baias, assento dos modulos, rasgos do muro). Cada peca entra no dicionario PECAS com a cor,
o lote, a quantidade e a face que vai na mesa da impressora.

Medidas que vieram de teste real:
  - lingueta de 2,0 em rasgo de 2,3 entrou "justa, sem forcar" (peca de teste do lote 1);
  - modulo na baia com G = 0,25 por lado: certo em preto (falta o reteste em branco);
  - capa de CD da janela: 1,1 mm (Bruno, 2/12).
"""
import os, sys
from collections import OrderedDict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cadquery as cq
import lote1 as L
from lote1 import bx, ZD, TD, G, TF

HW = 64.0                       # altura das paredes
TE, TP = 2.0, 1.2               # parede externa e de divisa
PY, TPN, HP = 334.0, 2.0, 130.0  # face da frente, espessura e altura do painel do quadro
BH = ZD + 203.0                 # face de baixo do tampo da luminaria (era 215: o portico inteiro tem de caber deitado em 208 mm)
Z0, Z1 = ZD, ZD + HW
FOLGA = 0.3                     # folga total de encaixe (0,15 por lado), a mesma do muro
# REVISAO FINAL (2/12, 23h30): nada pode depender de peca de teste nem de medir componente.
#   - encaixe do tipo que JA passou no teste impresso (lingueta de 2,0 em rasgo de 2,3; modulo com G = 0,25): fica como esta;
#   - todo encaixe de tipo ainda nao impresso ganha folga FN por lado;
#   - onde falta a medida de um componente (Basys, fita de LED, protoboard), a peca aceita a faixa inteira de valores plausiveis.
FN = 0.25
FOLHA, CAN, LAB = 1.1, 1.8, 1.2  # capa de CD de 1,1; canaleta de 1,8 (0,35 por lado) e labio do trilho da janela
PIR0, PIR1, PIR_ZB = 58.0, 82.0, 36.0   # rasgo do PIR: 24 mm para a cupula de 23; fundo a 36 mm do piso


# ------------------------------------------------------------------ ajudantes
def prisma_x(pts_yz, x0, x1):
    """Poligono no plano YZ, extrudado em X de x0 a x1."""
    s = cq.Workplane("XY").polyline(pts_yz).close().extrude(x1 - x0)
    return s.rotate((0, 0, 0), (1, 1, 1), 120).translate((x0, 0, 0))


def prisma_y(pts_xz, y0, y1):
    """Poligono no plano XZ, extrudado em Y de y0 a y1."""
    s = cq.Workplane("XY").polyline(pts_xz).close().extrude(y1 - y0)
    return s.rotate((0, 0, 0), (1, 0, 0), 90).translate((0, y1, 0))


def cil_y(x, z, r, y0, y1):
    s = cq.Workplane("XY").circle(r).extrude(y1 - y0)
    return s.rotate((0, 0, 0), (1, 0, 0), 90).translate((x, y1, z))


def cil_x(y, z, r, x0, x1):
    s = cq.Workplane("XY").circle(r).extrude(x1 - x0)
    return s.rotate((0, 0, 0), (1, 1, 1), 120).translate((x0, y, z))


def deitar(s, face):
    """Gira a peca para a face indicada ('-z', '+z', '-x', '+x', '-y', '+y') ficar na mesa e leva ao canto (0,0,0)."""
    rot = {'-z': None, '+z': ((1, 0, 0), 180), '-y': ((1, 0, 0), 90), '+y': ((1, 0, 0), -90),
           '+x': ((0, 1, 0), 90), '-x': ((0, 1, 0), -90)}[face]
    if rot:
        s = s.rotate((0, 0, 0), rot[0], rot[1])
    bb = s.val().BoundingBox()
    return s.translate((-bb.xmin, -bb.ymin, -bb.zmin))


# ------------------------------------------------------------------ modulos das zonas
BAIA = {1: L.TILES['A1']['bay'], 2: L.TILES['A2']['bay'], 3: L.TILES['B1']['bay'], 4: L.TILES['B2']['bay']}
ESP = {1: dict(L=TE, F=TE, R=TP, B=TP), 2: dict(L=TP, F=TE, R=TE, B=TP),
       3: dict(L=TE, F=TP, R=TP, B=TE), 4: dict(L=TP, F=TP, R=TE, B=TE)}
# aberturas: lado -> [(inicio, fim, z de baixo)]; todas abertas em cima
ABERT = {1: dict(B=[(50, 90, Z0)], R=[(45, 85, Z0)], L=[(PIR0, PIR1, Z0 + PIR_ZB)]),
         2: dict(F=[(250, 290, Z0)], L=[(45, 85, Z0)], B=[(195, 235, Z0)]),
         3: dict(F=[(50, 90, Z0)], L=[(150, 200, Z0 + 24)]),
         4: dict(F=[(195, 235, Z0)])}
# rasgos no piso para os rabichos descerem ate a caixa de passagem (x0, x1, y0, y1)
RASGOS = {1: [(33.5, 37.5, 74, 86), (154, 166, 112, 116)],          # LDR; laser
          2: [(232, 244, 23.5, 27.5), (264, 276, 112, 116)],        # reed; ultrassom
          3: [(36, 40, 133, 145), (48, 60, 192, 196)],              # vibracao; cauda do FSR
          4: [(250, 260, 165, 175), (322, 326, 192, 204)]}          # toque (sob o pedestal); som
JAN_Y0, JAN_Y1, JAN_Z = 150.0, 200.0, Z0 + 24.0                     # vao da janela (zona 3)
JAN_PASSA, JAN_LADO, JAN_APOIO = 2.5, 0.4, 3.0
PIVO_X = 293.0                                                       # eixo da dobradica da porta (zona 2)


def retangulo(z):
    b = BAIA[z]
    return b[0] + G, b[1] - G, b[2] + G, b[3] - G


def trilhos_janela(xi):
    """Dois trilhos em L na face de dentro da parede (x = xi): a folha desce entre a parede e o labio."""
    zap = JAN_Z - JAN_APOIO
    out = None
    for sg, ye in ((-1, JAN_Y0), (1, JAN_Y1)):
        yb = ye + sg * (JAN_PASSA + JAN_LADO)          # fundo da canaleta
        yo = yb + sg * 1.6                             # face de fora do calco
        yl = yo - sg * 4.0                             # ponta do labio
        pecas = [bx(xi, xi + CAN, min(yb, yo), max(yb, yo), Z0, Z1),             # calco
                 bx(xi + CAN, xi + CAN + LAB, min(yo, yl), max(yo, yl), Z0, Z1),  # labio
                 bx(xi, xi + CAN, min(yb, yl), max(yb, yl), Z0, zap)]            # macico ate o apoio da folha
        for p in pecas:
            out = p if out is None else out.union(p)
        # boca chanfrada em cima, para a folha entrar facil
        out = out.cut(prisma_y([(xi + CAN - 0.01, Z1 + 0.01), (xi + CAN + 0.7, Z1 + 0.01), (xi + CAN - 0.01, Z1 - 0.7)],
                               min(yb, yl), max(yb, yl)))
    return out


def dobradica(yi):
    """Dois olhais na face de dentro da parede da frente (y = yi). O de baixo nasce do piso; o de cima tem chanfro de 45 graus."""
    yp = yi + 1.65
    # olhal de 6 x 4,45 com furo de 3,4: o pino da porta tem 1,8 x 2,0 (diagonal 2,7). Sobra 0,7 no diametro,
    # o bastante para furo vertical que fecha um pouco e pino com pe de elefante. Parede de 1,1 a 1,3 em volta do furo.
    kx0, kx1, ky1 = PIVO_X - 3.0, PIVO_X + 3.0, yi + 4.45
    s = bx(kx0, kx1, yi, ky1, Z0, Z0 + 10)
    s = s.union(prisma_x([(yi, Z0 + 40), (ky1, Z0 + 44.45), (ky1, Z0 + 52), (yi, Z0 + 52)], kx0, kx1))
    furo = cq.Workplane("XY").circle(1.7).extrude(60).translate((PIVO_X, yp, Z0 + 3))
    return s.cut(furo)


def modulo(z):
    m0, m1, n0, n1 = retangulo(z)
    e = ESP[z]
    # paredes: quatro caixas unidas, com os quatro cantos de fora arredondados
    w = bx(m0, m1, n0, n0 + e['F'], Z0, Z1).union(bx(m0, m1, n1 - e['B'], n1, Z0, Z1))
    w = w.union(bx(m0, m0 + e['L'], n0, n1, Z0, Z1)).union(bx(m1 - e['R'], m1, n0, n1, Z0, Z1)).clean()
    eds = [ed for ed in w.edges("|Z").vals()
           if min(abs(ed.Center().x - m0), abs(ed.Center().x - m1)) < 0.01
           and min(abs(ed.Center().y - n0), abs(ed.Center().y - n1)) < 0.01]
    try:
        wf = w.newObject(eds).fillet(0.8)
        w = wf if wf.val().isValid() else w
    except Exception as ex:                      # sem arredondar, a peca continua valida
        print('  aviso: canto vivo no modulo', z, type(ex).__name__)
    # piso com o chanfro de assento do lote 1 (0,85 embaixo)
    s = L.module_floor(BAIA[z]).union(w)
    for lado, lst in ABERT[z].items():
        for a0, a1, zz in lst:
            if lado == 'F':
                c = bx(a0, a1, n0 - 1, n0 + e['F'] + 0.5, zz, Z1 + 1)
            elif lado == 'B':
                c = bx(a0, a1, n1 - e['B'] - 0.5, n1 + 1, zz, Z1 + 1)
            elif lado == 'L':
                c = bx(m0 - 1, m0 + e['L'] + 0.5, a0, a1, zz, Z1 + 1)
            else:
                c = bx(m1 - e['R'] - 0.5, m1 + 1, a0, a1, zz, Z1 + 1)
            s = s.cut(c)
    for (a, b, c, d) in RASGOS[z]:
        s = s.cut(bx(a, b, c, d, ZD - TF - 1, ZD + 0.01))
    if z == 3:
        s = s.union(trilhos_janela(m0 + e['L']))
    if z == 2:
        s = s.union(dobradica(n0 + e['F']))
    return s.clean()


def porta():
    """Folha da porta de entrada, fechada. Dois ganchos com pino descem nos olhais (dobradica de levantar)."""
    yi = retangulo(2)[2] + TE
    yp = yi + 1.65
    y0, y1 = yp - 1.0, yp + 1.0
    s = bx(249, 289.5, y0, y1, Z0 + 1, Z0 + 63)
    s = s.cut(bx(286.0, 291, y0 - 1, y1 + 1, Z0, Z0 + 10)).cut(bx(286.0, 291, y0 - 1, y1 + 1, Z0 + 39.5, Z0 + 52.3))
    for zb in (Z0 + 10, Z0 + 52.3):                       # braco e pino de cada gancho
        s = s.union(bx(289.5, PIVO_X + 0.9, y0, y1, zb, zb + 2.5)).union(bx(PIVO_X - 0.9, PIVO_X + 0.9, y0, y1, zb - 6, zb))
    return s.clean()


def folha_janela():
    xi = retangulo(3)[0] + TE
    return bx(xi + 0.25, xi + 0.25 + FOLHA, JAN_Y0 - JAN_PASSA, JAN_Y1 + JAN_PASSA, JAN_Z - JAN_APOIO, Z1)


# ------------------------------------------------------------------ muro
MURO = OrderedDict([
    ('E1', ('y', 5.0, 119.85, 6.0, (25, 62, 100), '-x')), ('E2', ('y', 120.15, 228.0, 6.0, (140, 175, 210), '-x')),
    ('F1', ('x', 7.15, 179.85, 6.0, (30, 93, 155), '-y')), ('F2', ('x', 180.15, 352.85, 6.0, (205, 267, 330), '-y')),
    ('D1', ('y', 5.0, 119.85, 354.0, (25, 62, 100), '+x')), ('D2', ('y', 120.15, 228.0, 354.0, (140, 175, 210), '+x'))])


def tira(eixo, a0, a1, pos, tabs, _face=None):
    if eixo == 'y':
        s = bx(pos - 1, pos + 1, a0, a1, ZD, ZD + 30)
        for c in tabs:
            s = s.union(bx(pos - 1, pos + 1, c - 5, c + 5, ZD - 3, ZD))
    else:
        s = bx(a0, a1, pos - 1, pos + 1, ZD, ZD + 30)
        for c in tabs:
            s = s.union(bx(c - 5, c + 5, pos - 1, pos + 1, ZD - 3, ZD))
    return s.clean()


# ------------------------------------------------------------------ quadro tecnico
TAGS = [(129, 113, 82, 12), (62, 30, 52, 9), (222, 88, 30, 9), (311, 121, 60, 9),
        (201, 57, 14, 7), (243, 57, 14, 7), (201, 79, 14, 7), (243, 79, 14, 7)]   # cx, z acima do piso, largura, altura
# ESTRUTURA (3/12): tres PORTICOS iguais, de 4 mm, que pisam direto no tampo e levam a luminaria. O painel e so um anteparo
# preso no garfo deles. Substituem os tres bracos, as tres maos-francesas e a tala da versao anterior, que penduravam a
# luminaria num painel de 2 mm com encaixes folgados (ia cair para a frente e balancar de lado).
PORT_X, PORT_T = (8.5, 183.0, 347.5), 4.0      # x da face esquerda de cada portico e espessura
XP0, XPS, XP1 = 8.5, 185.0, 351.5              # painel: rente a face de fora dos porticos das pontas; a emenda fica atras do do meio
H_N, H_F = 80.0, 122.0                         # altura da alma que atravessa o painel (= entalhe do painel) e topo do dedo de tras
YPF, YT, YB = 308.0, 233.0, 339.8              # face da frente do pilar, ponta do pe e face de tras do dedo
VIGA, PE = 13.0, 5.0                           # altura da viga de cima e do pe (com 13 e 5 cabe meio painel dentro do portico, na mesma mesa)
GANCHO = 0.6                                   # folga do gancho da ponta do pe sob o tampo (boca de 2,2 para o tampo de 1,6): entra inclinado ate uns 13 graus
USB0, USB1 = 42.0, 118.0          # recorte do cabo USB: 76 mm de largura, pega o micro-USB em qualquer ponto da metade esquerda da borda da Basys
ABRAC = {'E': (28, 150), 'D': (212, 240)}      # pares de furos para abracadeira (x do centro), a 30 mm do piso
PAINEL_LING = {'E': (30, 140, 170), 'D': (200, 265, 335)}


def painel(lado):
    """Metade do painel do quadro. Desce de cima para dentro do garfo dos porticos, que ja estao na base: cada entalhe
    (aberto embaixo) passa pela alma do portico. A emenda das duas metades fica atras do portico do meio."""
    x0, x1 = (XP0, XPS - 0.15) if lado == 'E' else (XPS + 0.15, XP1)
    s = bx(x0, x1, PY, PY + TPN, ZD, ZD + HP)
    for c in PAINEL_LING[lado]:
        s = s.union(bx(c - 5, c + 5, PY, PY + TPN, ZD - 3, ZD))
    cortes = []
    if lado == 'E':
        cortes.append((USB0, USB1, ZD - 1, ZD + 20))                              # passagem do cabo USB da Basys
    ent = [(xp - FN, xp + PORT_T + FN) for xp in PORT_X if xp + PORT_T + FN > x0 and xp - FN < x1]
    for a, b in ent:                                                               # entalhe da alma de cada portico
        cortes.append((max(a, x0 - 1), min(b, x1 + 1), ZD - 4, ZD + H_N + 0.3))
    for xc in ABRAC[lado]:
        for dx in (-3.5, 3.5):
            cortes.append((xc + dx - 0.8, xc + dx + 0.8, ZD + 28, ZD + 32))
    for (a, b, c, d) in cortes:
        s = s.cut(bx(a, b, PY - 1, PY + TPN + 1, c, d))
    for a, b in ent:                                                               # boca do entalhe alargada: acha a alma sozinha
        if a > x0 + 0.5:
            s = s.cut(prisma_y([(a + 0.01, ZD - 0.01), (a - 1.5, ZD - 0.01), (a + 0.01, ZD + 1.5)], PY - 1, PY + TPN + 1))
        if b < x1 - 0.5:
            s = s.cut(prisma_y([(b - 0.01, ZD - 0.01), (b + 1.5, ZD - 0.01), (b - 0.01, ZD + 1.5)], PY - 1, PY + TPN + 1))
    for (cx, cz, w, h) in TAGS:                                                    # rebaixo de 0,4 para a etiqueta
        if x0 < cx < x1:
            s = s.cut(bx(cx - w / 2, cx + w / 2, PY - 1, PY + 0.4, ZD + cz - h / 2, ZD + cz + h / 2))
    return s.clean()


LY0, LY1 = 186.0, 254.0            # luminaria do estrobo: de y = 186 a 254


def portico(xp):
    """Pilar + viga + pe numa chapa so de 4 mm (os tres sao iguais). Fica em pe sozinho e leva a luminaria direto ao tampo.
      - pe de y = 233 a 339,8; na ponta, lingueta com gancho virado para a frente, que entra inclinado sob o tampo;
        atras, lingueta reta que desce no rasgo e impede o portico de correr;
      - alma que atravessa o plano do painel ate H_N e dedo de tras ate H_F: o painel desce nesse garfo de 2,4 mm;
      - viga de cima com o assento rebaixado da luminaria."""
    g0, g1 = PY - 0.2, PY + TPN + 0.2
    pts = [(YT, ZD), (YB, ZD), (YB, ZD + H_F), (g1, ZD + H_F), (g1, ZD + H_N), (g0, ZD + H_N), (g0, BH), (LY0 - 3, BH), (LY0 - 3, BH - VIGA),
           (YPF - 20, BH - VIGA), (YPF, BH - VIGA - 20), (YPF, ZD + PE + 40), (YPF - 40, ZD + PE), (YT, ZD + PE)]
    s = prisma_x(pts, xp, xp + PORT_T)
    zg = ZD - TD - GANCHO                                                          # face de cima do gancho
    s = s.union(bx(xp, xp + PORT_T, YT + 2.5, YT + 6.5, zg - 2.0, ZD))             # lingueta da ponta
    s = s.union(bx(xp, xp + PORT_T, YT, YT + 2.5, zg - 2.0, zg))                   # gancho sob o tampo, virado para a frente
    t2 = bx(xp, xp + PORT_T, 300, 308, ZD - 3, ZD)                                 # lingueta de tras, reta, com as quinas quebradas
    for ya, sg in ((300, 1), (308, -1)):
        t2 = t2.cut(prisma_x([(ya - sg * 0.01, ZD - 3.01), (ya + sg * 0.7, ZD - 3.01), (ya - sg * 0.01, ZD - 2.3)], xp - 1, xp + PORT_T + 1))
    s = s.union(t2)
    s = s.cut(bx(xp - 1, xp + PORT_T + 1, LY0 - 0.4, LY1 + 0.4, BH - 4, BH + 1))   # assento da luminaria (as fitas passam por cima)
    s = s.cut(prisma_x([(g1 - 0.01, ZD + H_F + 0.01), (g1 + 1.4, ZD + H_F + 0.01), (g1 - 0.01, ZD + H_F - 3.0)], xp - 1, xp + PORT_T + 1))  # boca do garfo
    return s.clean()


# ------------------------------------------------------------------ estrobo
def luminaria(lado):
    x0, x1 = (6.0, XPS - 0.15) if lado == 'E' else (XPS + 0.15, 354.0)
    s = bx(x0, x1, LY0, LY1, BH, BH + 2)
    s = s.union(bx(x0, x1, LY0, LY0 + 2, BH - 8, BH)).union(bx(x0, x1, LY1 - 2, LY1, BH - 8, BH))
    xe = x0 if lado == 'E' else x1 - 2
    s = s.union(bx(xe, xe + 2, LY0, LY1, BH - 8, BH))
    for i, xp in enumerate(PORT_X):                                                # recorte das bordas em cada portico
        f = 0.3 if i == 1 else FN                                                  # o do meio pega as duas metades: folga maior
        a, b = xp - f, xp + PORT_T + f
        if i == 0:
            a = 8.0                                                                # ate a tampa da ponta (0,5 de folga)
        if i == 2:
            b = 352.0
        a, b = max(a, x0 - 1), min(b, x1 + 1)
        if b > x0 and a < x1:
            for (ya, yb) in ((LY0 - 1, LY0 + 3), (LY1 - 3, LY1 + 1)):
                s = s.cut(bx(a, b, ya, yb, BH - 9, BH - 4))
    xf = 20 if lado == 'E' else 334                                                # saida dos fios das fitas
    s = s.cut(bx(xf, xf + 6, LY1 - 3, LY1 + 1, BH - 9, BH - 4))
    return s.clean()


# ------------------------------------------------------------------ placas C1 e C2 e berco da Basys
BX0, BX1, BY0, BY1 = 38.0, 160.0, 238.0, 309.5        # Basys 3: 122 x 71,5 mm (medida de 30/11)
CABOS_C2 = (192, 252, 320, 328)                        # rasgo no tampo por onde os cabos das zonas sobem ao quadro


def cantos_basys():
    for cx, sx in ((BX0, -1), (BX1, 1)):
        for cy, sy in ((BY0, -1), (BY1, 1)):
            yield cx, cy, sx, sy


CANT_ABA, CANT_ALT, CANT_ESP = 3.0, 10.0, 4.0     # aba para dentro do canto, altura acima do tampo e espessura


def cant_ling(cx, cy, sx, sy, f=0.0):
    """Lingueta em L da cantoneira (2,0 de espessura, no meio dos 4,0 da parede), com folga f por lado: devolve dois retangulos."""
    a = (min(cx + sx * 1.4, cx + sx * 3.4) - f, max(cx + sx * 1.4, cx + sx * 3.4) + f,
         min(cy + sy * 3.4, cy - sy * 2.5) - f, max(cy + sy * 3.4, cy - sy * 2.5) + f)
    b = (min(cx + sx * 3.4, cx - sx * 2.5) - f, max(cx + sx * 3.4, cx - sx * 2.5) + f,
         min(cy + sy * 1.4, cy + sy * 3.4) - f, max(cy + sy * 1.4, cy + sy * 3.4) + f)
    return a, b


def cantoneira(cx, cy, sx, sy):
    """Canto em L que segura a Basys. Parede de 4,0 com lingueta em L de 2,0 que entra num rasgo do tampo (o encaixe do muro).
    As quatro sao IGUAIS (a peca e simetrica na diagonal), entao e um arquivo so, quatro copias.
    Abas de 3 mm para dentro do canto: a Basys tem furo de fixacao em cada canto, entao nenhum conector de borda (Pmod, USB,
    VGA) chega tao perto, e o plugue Pmod de placa ilhada nao bate. Altura de 10 mm: segura a placa com pes de borracha de
    2 a 8 mm. Nada aqui depende de medir a Basys."""
    xa, xb = sorted((cx + sx * 0.4, cx + sx * (0.4 + CANT_ESP)))
    ya, yb = sorted((cy + sy * (0.4 + CANT_ESP), cy - sy * CANT_ABA))
    s = bx(xa, xb, ya, yb, ZD, ZD + CANT_ALT)
    xa, xb = sorted((cx + sx * (0.4 + CANT_ESP), cx - sx * CANT_ABA))
    ya, yb = sorted((cy + sy * 0.4, cy + sy * (0.4 + CANT_ESP)))
    s = s.union(bx(xa, xb, ya, yb, ZD, ZD + CANT_ALT))
    for (a, b, c, d) in cant_ling(cx, cy, sx, sy):
        s = s.union(bx(a, b, c, d, ZD - 3, ZD))
    return s.clean()


def rasgo_tampo(xa, xb, ya, yb):
    return (xa, xb, ya, yb, ZD - TD - 1, ZD + 1)


def rasgos_portico(xp):
    """Dois rasgos no tampo para um portico: o da ponta do pe (comprido, para o gancho entrar inclinado) e o da lingueta de tras."""
    return [rasgo_tampo(xp - 0.15, xp + PORT_T + 0.15, YT + 2.25, YT + 10.8), rasgo_tampo(xp - 0.15, xp + PORT_T + 0.15, 299.85, 308.15)]


def placa_c(tid):
    # rasgos do painel com 0,35 de folga no comprimento: as duas metades assentam cada uma na sua placa, mesmo se os clipes
    # fecharem a emenda C1/C2 (0,3 mm). Na espessura fica o 2,3 que ja passou no teste.
    ling = [rasgo_tampo(c - 5.35, c + 5.35, PY + TPN / 2 - 1.15, PY + TPN / 2 + 1.15) for c in PAINEL_LING['E' if tid == 'C1' else 'D']]
    if tid == 'C1':
        cuts = [(11, 25, 229, 233, -1, 16), (93, 107, 229, 233, -1, 16), (177, 181, 281, 307, -1, 16)] + ling + rasgos_portico(PORT_X[0])
        s = L.tile(r=(0, 180, 230, 340), outer='LB', seams='RF', bay=None, bay_seam='', corner=(0, 340), cuts=cuts)
        s = s.union(bx(89.2, 90.8, 232, 330, 16, ZD - TD))                         # nervura sob o tampo
        for c in cantos_basys():                                                    # rasgo em L da lingueta de cada cantoneira
            for r in cant_ling(*c, f=0.15):
                s = s.cut(bx(*rasgo_tampo(*r)))
    else:
        cuts = [(253, 267, 229, 233, -1, 16), (335, 349, 229, 233, -1, 16), (179, 183, 281, 307, -1, 16),
                rasgo_tampo(*CABOS_C2)] + ling + rasgos_portico(PORT_X[1]) + rasgos_portico(PORT_X[2])
        s = L.tile(r=(180, 360, 230, 340), outer='RB', seams='LF', bay=None, bay_seam='', corner=(360, 340), cuts=cuts)
        s = s.union(bx(269.2, 270.8, 232, 330, 16, ZD - TD))
    return s.clean()


# ------------------------------------------------------------------ pecas pequenas
def sela_pir():
    """Tampa de fora e viseira de dentro do PIR numa peca so, que assenta por cima da parede da zona 1.
    Folga FN por lado na parede. Tampa com 15,6 mm de fundo (a placa com os fios soldados mediu 11,6) e viseira com
    25,2 mm entre as laterais (cupula de 23)."""
    xo, xi = retangulo(1)[0], retangulo(1)[0] + TE         # faces de fora e de dentro da parede esquerda
    zt, xc = Z1, 13.0                                       # topo da parede; face de fora da tampa
    s = bx(xc, xi + FN, 51, 89, zt, zt + 1.6).union(bx(xi - FN, xi + 25, 55.8, 84.2, zt, zt + 1.6))   # teto em T
    s = s.union(bx(xc, xc + 1.6, 51, 89, ZD + 31, zt))                                                # parede de fora
    for (ya, yb) in ((51, 52.6), (87.4, 89)):
        s = s.union(bx(xc + 1.6, xo - FN, ya, yb, ZD + 31, zt))                                      # laterais da tampa
    for (ya, yb) in ((55.8, 57.4), (82.6, 84.2)):
        s = s.union(bx(xi + FN, xi + 25, ya, yb, ZD + 38, zt))                                       # laterais da viseira
    for (ya, yb) in ((PIR0 + FN, PIR0 + FN + 1.5), (PIR1 - FN - 1.5, PIR1 - FN)):
        s = s.union(bx(xo + FN, xi - FN, ya, yb, zt - 3, zt))                                        # chavetas no rasgo do PIR
    return s.clean()


TUBO_Y = 113.0     # eixo do tubo: 4,8 mm da parede do fundo (o feixe do KY-008 colado nela passa a uns 5 mm)


def tubo_ldr():
    xi = retangulo(1)[0] + TE
    # 8,0 por fora e furo de 5,8 para o LDR de 5 mm (furo em pe fecha uns 0,2); o tubo vai preso com cola quente
    return cil_x(TUBO_Y, ZD + 20, 4.0, xi + 2.5, xi + 17.5).cut(cil_x(TUBO_Y, ZD + 20, 2.9, xi + 1, xi + 19)).clean()


def pedestal():
    s = bx(240, 270, 155, 185, ZD, ZD + 30).cut(bx(241.6, 268.4, 156.6, 183.4, ZD - 1, ZD + 28.4))
    return s.cut(cq.Workplane("XY").circle(3.0).extrude(5).translate((255, 170, ZD + 27))).clean()


def placa_pisada():
    return bx(34.5, 74.5, 150.5, 190.5, ZD + 2, ZD + 4)


def teste_branco():
    """Peca de teste do lote 2, em branco: canto de modulo (assento na base), trilho da janela e olhal da porta."""
    s = L.test_module()
    s = s.union(bx(8, 9.6, 2, 2 + CAN, TF, TF + 14)).union(bx(8, 12, 2 + CAN, 2 + CAN + LAB, TF, TF + 14))      # trilho
    k = bx(21, 26, 2, 6.05, TF, TF + 8).cut(cq.Workplane("XY").circle(1.6).extrude(10).translate((23.5, 3.65, TF + 2)))
    s = s.union(k)
    g = bx(0, 10, 0, 10, 0, 2).union(bx(10, 14, 7.5, 10, 0, 2)).union(bx(12, 14, 1.5, 7.5, 0, 2))             # gancho da porta
    return s.clean(), g.clean()


# ------------------------------------------------------------------ registro
PECAS = OrderedDict()


def reg(pid, nome, cor, lote, arquivo, solidos, face, qtd=None, grupo=''):
    PECAS[pid] = dict(nome=nome, cor=cor, lote=lote, arquivo=arquivo, solidos=solidos, face=face,
                      qtd=qtd or len(solidos), grupo=grupo)


def monta():
    NZ = {1: 'Hall', 2: 'Sala', 3: 'Quarto', 4: 'Escritório'}
    for z in (1, 2, 3, 4):
        reg(f'modulo_Z{z}', f'Módulo da zona {z}: {NZ[z]}', 'branco', 2, f'modulo_Z{z}', [modulo(z)], '-z', grupo='Casa')
    reg('porta', 'Porta de entrada', 'branco', 2, 'porta', [porta()], '-y', grupo='Casa')
    for k, v in MURO.items():
        reg(f'muro_{k}', f'Muro, tira {k}', 'preto', 2, f'muro_{k}', [tira(*v)], v[5], grupo='Muro')
    reg('quadro_E', 'Painel do quadro, metade esquerda', 'preto', 2, 'quadro_E', [painel('E')], '-y', grupo='Quadro técnico')
    reg('quadro_D', 'Painel do quadro, metade direita', 'preto', 2, 'quadro_D', [painel('D')], '-y', grupo='Quadro técnico')
    reg('portico', 'Pórtico (pilar da luminária e apoio do painel)', 'preto', 3, 'portico', [portico(x) for x in PORT_X], '-x', grupo='Estrutura')
    reg('base_C1', 'Base da faixa técnica, esquerda', 'preto', 3, 'base_C1', [placa_c('C1')], '+z', grupo='Base')
    reg('base_C2', 'Base da faixa técnica, direita', 'preto', 3, 'base_C2', [placa_c('C2')], '+z', grupo='Base')
    reg('cantoneira', 'Cantoneira do berço da Basys', 'preto', 3, 'cantoneira', [cantoneira(*c) for c in cantos_basys()], '+z', grupo='Quadro técnico')
    reg('lum_E', 'Luminária do estrobo, metade esquerda', 'preto', 3, 'luminaria_E', [luminaria('E')], '+z', grupo='Estrobo')
    reg('lum_D', 'Luminária do estrobo, metade direita', 'preto', 3, 'luminaria_D', [luminaria('D')], '+z', grupo='Estrobo')
    reg('sela_pir', 'Sela do PIR: tampa e viseira', 'preto', 3, 'sela_do_PIR', [sela_pir()], '+z', grupo='Suportes dos sensores')
    reg('tubo_ldr', 'Tubo do receptor do laser', 'preto', 3, 'tubo_do_LDR', [tubo_ldr()], '-x', grupo='Suportes dos sensores')
    reg('pedestal', 'Pedestal do objeto', 'branco', 3, 'pedestal', [pedestal()], '+z', grupo='Casa')
    reg('placa_pisada', 'Placa de pisada', 'branco', 3, 'placa_de_pisada', [placa_pisada()], '-z', grupo='Casa')
    return PECAS


if __name__ == '__main__':
    import time
    t0 = time.time()
    monta()
    for pid, p in PECAS.items():
        bb = p['solidos'][0].val().BoundingBox()
        vol = sum(s.val().Volume() for s in p['solidos']) / 1000
        print(f"{pid:13s} lote {p['lote']} {p['cor']:6s} x{p['qtd']} caixa {bb.xlen:6.1f} {bb.ylen:6.1f} {bb.zlen:6.1f}  vol {vol:6.1f} cm3  solidos {len(p['solidos'][0].solids().vals())}")
    print('tempo', round(time.time() - t0, 1), 's')
