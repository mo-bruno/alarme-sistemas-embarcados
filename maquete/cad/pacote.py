"""PACOTE FINAL de impressao da maquete G6: todas as pecas dos tres lotes, na posicao de impressao, arranjadas em MESAS
(uma cor por mesa). Gera um STL por mesa, as pecas soltas, as estatisticas, a estimativa de tempo e a figura das mesas.
Os tres porticos sao iguais; cada um ocupa uma mesa (207 x 157 mm) e dois deles levam meio painel dentro.
Confere sozinho: malha fechada, pecas dentro da area util, distancia minima entre pecas e contagem de cada peca.
So usa numpy, trimesh e OpenCV (nada de bibliotecas novas)."""
import os, sys, json, math, shutil
import numpy as np
import cv2
import trimesh
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cadquery as cq
import lote1 as L
import pecas as P

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'saida')
MESA, AREA, FOLGA_MIN = 220.0, 208.0, 4.0   # mesa da K1C, area que eu me permito usar e distancia minima entre pecas
DENS = 1.24
PX = 5                                       # pontos por mm nas mascaras das pegadas
LADO = int(260 * PX)


def malha(s):
    v, f = s.val().tessellate(0.01, 0.1)
    m = trimesh.Trimesh(np.array([[p.x, p.y, p.z] for p in v]), np.array(f), process=True)
    m.fix_normals()
    return m


def pecas_de_impressao():
    """nome -> (malha na posicao de impressao, cor, quantidade necessaria, nome por extenso)"""
    P.monta()
    out = {}
    nomes = {'A1': 'Base da frente, esquerda', 'A2': 'Base da frente, direita', 'B1': 'Base do meio, esquerda', 'B2': 'Base do meio, direita'}
    for k, t in L.TILES.items():
        out[f'base_{k}'] = (malha(L.to_print(L.tile(**t))), 'preto', 1, nomes[k])
    out['clipe'] = (malha(L.clip(3.3, 1)), 'preto', 16, 'Clipe de união das placas (14 usados, 2 de sobra)')
    for pid, p in P.PECAS.items():
        out[pid] = (malha(P.deitar(p['solidos'][0], p['face'])), p['cor'], p['qtd'], p['nome'])
    return out


def mascara(m, margem=20.0):
    """Pegada da peca vista de cima, como imagem binaria (origem deslocada de 'margem' mm)."""
    img = np.zeros((LADO, LADO), np.uint8)
    sobe = m.face_normals[:, 2] > 1e-6                        # so as faces viradas para cima: a pegada e a uniao delas
    tri = np.round((m.triangles[sobe][:, :, :2] + margem) * PX).astype(np.int32)
    for t in tri:                                             # um triangulo por vez (fillPoly com varios faria par-impar)
        cv2.fillConvexPoly(img, t, 1)
    return img


def distancia(ma, mb):
    """Menor distancia em mm entre duas pegadas (0 se se tocam)."""
    if (ma & mb).any():
        return 0.0
    d = cv2.distanceTransform((1 - ma).astype(np.uint8), cv2.DIST_L2, 5)
    return float(d[mb > 0].min()) / PX


def gira(m, ang):
    m = m.copy()
    m.apply_transform(trimesh.transformations.rotation_matrix(math.radians(ang), [0, 0, 1]))
    m.apply_translation(-m.bounds[0])
    return m


# ---------------------------------------------------------------- arranjo das mesas
# (peca, x, y, giro) = canto de baixo a esquerda da caixa da peca, ja girada
MESAS = [
    ('PRETO_1', 'preto', [('base_A1', 0, 0, 0), ('muro_F1', 0, 126, 0), ('muro_F2', 0, 165, 0)]),
    ('PRETO_2', 'preto', [('base_A2', 0, 0, 0), ('muro_E1', 0, 126, 90), ('muro_E2', 0, 165, 90),
                          ('cantoneira', 125, 130, 0), ('cantoneira', 141, 130, 0), ('cantoneira', 157, 130, 0), ('cantoneira', 173, 130, 0)]),
    ('PRETO_3', 'preto', [('base_B1', 0, 0, 0), ('muro_D1', 0, 116, 90), ('muro_D2', 0, 155, 90)]),
    ('PRETO_4', 'preto', [('base_B2', 0, 0, 0), ('sela_pir', 0, 116, 0), ('tubo_ldr', 54, 116, 0)]
                         + [('clipe', 80 + 12 * i, 116 + 15 * j, 0) for j in range(2) for i in range(8)]),
    ('PRETO_5', 'preto', [('base_C1', 0, 0, 0), ('lum_E', 0, 116, 0)]),
    ('PRETO_6', 'preto', [('base_C2', 0, 0, 0), ('lum_D', 0, 116, 0)]),
    # meio painel cabe DENTRO do portico (entre a viga e o pe), a mais de 4 mm de tudo: duas mesas a menos
    ('PRETO_7', 'preto', [('portico', 0, 50, 0), ('quadro_E', 17.3, 0, 0)]),
    ('PRETO_8', 'preto', [('portico', 0, 50, 0), ('quadro_D', 22.4, 5, 0)]),
    ('PRETO_9', 'preto', [('portico', 0, 0, 0)]),
    ('BRANCO_1', 'branco', [('modulo_Z1', 0, 0, 0), ('modulo_Z2', 0, 104.8, 0)]),
    ('BRANCO_2', 'branco', [('modulo_Z3', 0, 0, 0), ('modulo_Z4', 0, 104.8, 0), ('porta', 155, 0, 0), ('placa_pisada', 155, 68, 0), ('pedestal', 155, 114, 0)]),
]


def monta_mesas(PC):
    mesas, usados, erros = [], {}, []
    for nome, cor, itens in MESAS:
        ms, rot = [], []
        for (pid, x, y, ang) in itens:
            m0, c, q, _ = PC[pid]
            if c != cor:
                erros.append(f'{nome}: {pid} e {c}, mesa {cor}')
            g = gira(m0, ang)
            g.apply_translation((x, y, 0))
            ms.append(g); rot.append(pid)
            usados[pid] = usados.get(pid, 0) + 1
        lo = np.min([g.bounds[0] for g in ms], axis=0); hi = np.max([g.bounds[1] for g in ms], axis=0)
        if hi[0] - lo[0] > AREA or hi[1] - lo[1] > AREA:
            erros.append(f'{nome}: ocupa {hi[0] - lo[0]:.1f} x {hi[1] - lo[1]:.1f}, passa de {AREA}')
        mks = [mascara(g) for g in ms]
        dmin = 999.0
        for i in range(len(ms)):
            for j in range(i + 1, len(ms)):
                a, b = ms[i].bounds, ms[j].bounds
                if a[1][0] + 12 < b[0][0] or b[1][0] + 12 < a[0][0] or a[1][1] + 12 < b[0][1] or b[1][1] + 12 < a[0][1]:
                    continue                                   # longe demais para importar
                d = distancia(mks[i], mks[j])
                dmin = min(dmin, d)
                if d < FOLGA_MIN:
                    erros.append(f'{nome}: {rot[i]} e {rot[j]} a {d:.1f} mm')
        desl = np.array([MESA / 2 - (lo[0] + hi[0]) / 2, MESA / 2 - (lo[1] + hi[1]) / 2, 0.0])   # centra na mesa de 220
        for g in ms:
            g.apply_translation(desl)
        mesas.append(dict(nome=nome, cor=cor, malhas=ms, pecas=rot, larg=float(hi[0] - lo[0]), prof=float(hi[1] - lo[1]),
                          dmin=dmin, alt=float(hi[2])))
    for pid, (m, c, q, _) in PC.items():
        if usados.get(pid, 0) != q:
            erros.append(f'{pid}: precisa de {q}, as mesas tem {usados.get(pid, 0)}')
    return mesas, erros


# ---------------------------------------------------------------- estimativa de tempo (fatiamento proprio, camada a camada)
CAM, LARG, LARG_1A = 0.2, 0.45, 0.50       # camada, largura de linha e largura da primeira camada
V_EXT, V_INT = 160.0, 175.0                # parede externa; parede interna e preenchimento (limite de ~16 mm3/s do PLA comum)
V_1A_PAREDE, V_1A_CHEIO = 55.0, 100.0      # primeira camada
PERDA = 1.2                                # aceleracoes, cantos e trechos curtos
T_ILHA, T_CAMADA = 0.3, 0.25               # retracao + deslocamento por contorno; troca de camada
T_INICIO = 6 * 60                          # aquecer e nivelar, por mesa (fora do tempo de impressao)


def fatias(m):
    """Para cada camada: area solida (mm2), perimetro (mm) e numero de contornos, direto dos triangulos da malha."""
    tri, nrm = m.triangles, m.face_normals
    zs = np.arange(CAM / 2, m.bounds[1][2], CAM)
    zmin, zmax = tri[:, :, 2].min(1), tri[:, :, 2].max(1)
    out = []
    for z in zs:
        sel = (zmin < z) & (zmax > z)
        T, N = tri[sel], nrm[sel]
        if not len(T):
            out.append((0.0, 0.0, 0)); continue
        segs = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            pa, pb = T[:, a], T[:, b]
            cruza = (pa[:, 2] - z) * (pb[:, 2] - z) < 0
            t = np.where(cruza, (z - pa[:, 2]) / np.where(cruza, pb[:, 2] - pa[:, 2], 1), np.nan)
            segs.append(pa[:, :2] + (pb[:, :2] - pa[:, :2]) * t[:, None])
        S = np.stack(segs, 1)                                   # (n, 3 arestas, 2): duas das tres tem ponto
        ok = ~np.isnan(S[:, :, 0])
        idx = np.argsort(~ok, axis=1)[:, :2]                    # as duas arestas que cruzam
        p = S[np.arange(len(S)), idx[:, 0]]; q = S[np.arange(len(S)), idx[:, 1]]
        bom = ok.sum(1) == 2
        p, q, n = p[bom], q[bom], N[bom]
        d = q - p
        # orienta cada segmento com o solido a esquerda (normal para fora a direita): a soma de Green da a area
        inv = (d[:, 0] * n[:, 1] - d[:, 1] * n[:, 0]) > 0
        p2 = np.where(inv[:, None], q, p); q2 = np.where(inv[:, None], p, q)
        area = 0.5 * float(np.sum(p2[:, 0] * q2[:, 1] - q2[:, 0] * p2[:, 1]))
        per = float(np.sum(np.linalg.norm(d, axis=1)))
        # contornos: componentes conexos dos extremos (arredondados a 0,01 mm)
        ka = np.round(p * 100).astype(np.int64); kb = np.round(q * 100).astype(np.int64)
        chave = {}
        ia = [chave.setdefault((int(u), int(v)), len(chave)) for u, v in ka]
        ib = [chave.setdefault((int(u), int(v)), len(chave)) for u, v in kb]
        pai = list(range(len(chave)))

        def acha(i):
            while pai[i] != i:
                pai[i] = pai[pai[i]]; i = pai[i]
            return i
        for u, v in zip(ia, ib):
            ru, rv = acha(u), acha(v)
            if ru != rv:
                pai[ru] = rv
        out.append((abs(area), per, len({acha(i) for i in range(len(pai))})))
    return out


def tempo_mesa(malhas, v_ext=V_EXT):
    """Segundos de impressao de uma mesa (sem aquecimento e nivelamento). Modelo simples e conservador:
    tudo macico (quase todas as secoes sao paredes de 1,2 a 2,4 mm ou chapas de 1,6 a 2 mm), um contorno externo por camada."""
    porz = {}
    for m in malhas:
        for k, (a, p, n) in enumerate(fatias(m)):
            A, Pm, Nn = porz.get(k, (0.0, 0.0, 0))
            porz[k] = (A + a, Pm + p, Nn + n)
    total = 0.0
    for k in sorted(porz):
        a, p, n = porz[k]
        if k == 0:
            comp = a / LARG_1A
            ext = min(p, comp)
            t = ext / V_1A_PAREDE + (comp - ext) / V_1A_CHEIO
        else:
            comp = a / LARG
            ext = min(p, comp)
            t = ext / v_ext + (comp - ext) / V_INT
        total += t * PERDA + n * T_ILHA + T_CAMADA
    return total


def desenha(mesas, arq):
    import matplotlib; matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    from matplotlib.patches import Rectangle
    fig, axs = plt.subplots(3, 4, figsize=(16.4, 14.4), dpi=110)
    for ax in axs.flat[len(mesas):]:
        ax.axis('off')
    for ax, ms in zip(axs.flat, mesas):
        escuro = ms['cor'] == 'preto'
        ax.add_patch(Rectangle((0, 0), MESA, MESA, fc='#eef1f5', ec='#8b95a5', lw=1.2))
        for g in ms['malhas']:
            mk = mascara(g, 0.0)
            cs, _ = cv2.findContours(mk, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE)
            for c in cs:
                c = c[:, 0, :] / PX
                if len(c) > 2:
                    ax.fill(c[:, 0], c[:, 1], fc='#3a3f47' if escuro else '#ffffff', ec='#11151b' if escuro else '#555b66', lw=0.6)
        ax.set_xlim(-6, MESA + 6); ax.set_ylim(-6, MESA + 6); ax.set_aspect('equal'); ax.axis('off')
        leg = ms['legenda'] if '\n' in ms['legenda'] else ms['legenda'] + '\n'
        ax.set_title(f"mesa {ms['n']:02d}  ·  {ms['cor'].upper()}  ·  {ms['tempo']}\n{leg}", fontsize=10.5, loc='left')
    fig.suptitle(f'Maquete G6: as {len(mesas)} mesas de impressão (mesa de 220 × 220 mm, vista de cima). Cada mesa é um arquivo da pasta "mesas".', fontsize=15, x=0.01, ha='left')
    fig.tight_layout(rect=(0, 0, 1, 0.96), h_pad=5.0)
    fig.savefig(arq); plt.close(fig)


LEGENDA = {'PRETO_1': 'base A1 + muro F1 + muro F2', 'PRETO_2': 'base A2 + muro E1 e E2 + 4 cantoneiras',
           'PRETO_3': 'base B1 + muro D1 e D2', 'PRETO_4': 'base B2 + sela do PIR + tubo do LDR\n+ 16 clipes',
           'PRETO_5': 'base C1 + luminária E', 'PRETO_6': 'base C2 + luminária D', 'PRETO_7': 'pórtico + painel E', 'PRETO_8': 'pórtico + painel D',
           'PRETO_9': 'pórtico', 'BRANCO_1': 'módulos Z1 e Z2', 'BRANCO_2': 'módulos Z3 e Z4 + porta\n+ placa de pisada + pedestal'}

if __name__ == '__main__':
    PC = pecas_de_impressao()
    for pid, (m, c, q, nm) in PC.items():
        assert m.is_watertight and len(m.split(only_watertight=False)) == 1 and m.volume > 0, pid
    mesas, erros = monta_mesas(PC)
    print('pecas diferentes:', len(PC), '| pecas no total:', sum(q for _, _, q, _ in PC.values()), '| mesas:', len(mesas))
    print('ERROS:', erros if erros else 'nenhum')
    if erros:
        sys.exit(1)
    shutil.rmtree(RAIZ, ignore_errors=True)
    os.makedirs(RAIZ + '/mesas'); os.makedirs(RAIZ + '/pecas_soltas/PRETO'); os.makedirs(RAIZ + '/pecas_soltas/BRANCO')
    resumo = []
    for i, ms in enumerate(mesas, 1):
        ms['legenda'] = LEGENDA[ms['nome']]
        junto = trimesh.util.concatenate(ms['malhas'])
        arq = f"mesa_{i:02d}_{ms['cor'].upper()}.stl"
        junto.export(f"{RAIZ}/mesas/{arq}")
        g = sum(x.volume for x in ms['malhas']) / 1000 * DENS
        t = tempo_mesa(ms['malhas'], v_ext=100.0 if ms['cor'] == 'branco' else V_EXT)
        cont = {}
        for pid in ms['pecas']:
            cont[pid] = cont.get(pid, 0) + 1
        resumo.append(dict(n=i, arquivo=arq, nome=ms['nome'], cor=ms['cor'], legenda=ms['legenda'].replace('\n', ' '), pecas=cont,
                           larg=round(ms['larg'], 1), prof=round(ms['prof'], 1), alt=round(ms['alt'], 1), gramas=round(g, 1),
                           corpos=len(ms['malhas']), min=round(t / 60), dmin=round(ms['dmin'], 1)))
        ms['n'] = i; ms['tempo'] = f"{t / 3600:.1f} h".replace('.', ',')
        print(f"{arq:22s} {len(ms['malhas']):2d} pecas  {ms['larg']:6.1f} x {ms['prof']:6.1f} x {ms['alt']:5.1f} mm  {g:5.0f} g  {t / 3600:4.1f} h  {ms['legenda'].replace(chr(10), ' ')}")
    soltas = []
    for pid, (m, c, q, nm) in PC.items():
        arq = f"{pid}__x{q}.stl"
        m.export(f"{RAIZ}/pecas_soltas/{c.upper()}/{arq}")
        e = m.extents
        soltas.append(dict(id=pid, arquivo=arq, nome=nm, cor=c, qtd=q, x=round(float(e[0]), 1), y=round(float(e[1]), 1), z=round(float(e[2]), 1),
                           gramas=round(m.volume / 1000 * DENS, 1)))
    json.dump(dict(mesas=resumo, pecas=soltas), open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'saida', 'pacote.json'), 'w'), ensure_ascii=False, indent=1)
    desenha(mesas, RAIZ + '/mesas.png')
    for cor in ('preto', 'branco'):
        ms = [r for r in resumo if r['cor'] == cor]
        print(f"{cor}: {len(ms)} mesas, {sum(r['gramas'] for r in ms):.0f} g, {sum(r['min'] for r in ms) / 60:.1f} h")
    print('total:', len(resumo), 'mesas,', f"{sum(r['gramas'] for r in resumo):.0f} g,", f"{sum(r['min'] for r in resumo) / 60:.1f} h de impressao +", f"{len(resumo) * T_INICIO / 3600:.1f} h de aquecimento e nivelamento")
