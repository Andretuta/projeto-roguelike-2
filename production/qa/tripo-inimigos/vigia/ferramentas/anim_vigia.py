# -*- coding: utf-8 -*-
"""anim_vigia.py - poses e animacoes do Vigia 3D (rig v1: 15 ossos, peca rigida por osso).
Eixos do mundo: X = frente, Y = esquerda do boneco (laminas +Y, pendulo -Y), Z = cima.
Convencoes de giro (rotacao em eixo de MUNDO, pivo na cabeca do osso):
  Pendulo (direito, -Y): X+ aproxima do corpo, X- abre; Y- = para frente, Y+ = para tras; Z = torcao.
  CuboLaminas (esquerdo, +Y): X+ abre para a esquerda; Y- = para frente.
  Lamina_hora / Lamina_minuto: como o cubo (pivo no centro do cubo).
  Coxa/Canela: X lateral, Y- = frente; Canela Y+ = dobra o joelho para tras. Pe: Y- levanta a ponta.
  Cabeca: Z+ vira para a esquerda; Y+ = olha para baixo. Tronco/Bacia: Y+ inclina para frente; X+ inclina para a direita.
  Chave: giro livre em torno de X do mundo.
LIMITES DO PENDULO (regra de animacao, chefe 01/12): frente ate 78, tras ate 82, fora ate 88, dentro ate 23 (a partir do
repouso, que e 28 graus aberto); para passar disso abrir de lado >= 14 (frente) / >= 10 (tras). Joelho ate ~70.
Quando chegar o rig v2 (Braco_D + Pendulo, Braco_E + CuboLaminas) so as funcoes braco_d / braco_e mudam."""
import math
import bpy
from mathutils import Matrix, Vector
import pose_lib as P

VX = Vector((1, 0, 0))
VY = Vector((0, 1, 0))
VZ = Vector((0, 0, 1))
TAU = 2 * math.pi
S = math.sin
C = math.cos

TUNE = dict(
    key_amp=50.0,
    # refino de pose (02/12): antecipacao de corpo nos avisos
    ant_shy=0.030, ant_twist=13.0, ant_cab=8.0, ant_roll=3.5, ant_bob=-0.045, ant_bob3=-0.014,
    # C (badalada): gesto levantado
    c_fwd=40.0, c_hfwd=55.0, c_out=65.0, c_hout=0.0, c_roll=80.0,
    # A (varredura) q3: braco para o lado
    b0_tw=78.0, d_ne_twist=-55.0, d_ne_fwd=75.0, d_ne_out=40.0, d_ne_tw=-40.0, d_ne_shx=0.15, d_fwd=78.0, d_out=0.0, d_lean=26.0, d_shx=0.10, c0_fwd=58.0, c0_out=8.0, c0_lean=22.0, a3_fwd=50.0, a3_out=60.0, a3_tw=0.0, a3_dtwist=-10.0,
)

# quadros por lado (se / ne; o resto vem de espelho no jogo)
QUADROS = {
    "idle": 4, "andar": 6, "despertar": 6, "virada": 6, "morte": 6, "brecha": 2,
    "aviso_a": 4, "ataque_a": 3, "aviso_b": 4, "ataque_b": 6,
    "aviso_c": 4, "ataque_c": 3, "aviso_d": 4, "ataque_d": 6,
}
HAS = lambda arm, n: n in arm.pose.bones  # noqa: E731


def _transl(arm, nome, v):
    pb = arm.pose.bones[nome]
    AW = arm.matrix_world
    pb.matrix = AW.inverted() @ (Matrix.Translation(Vector(v)) @ (AW @ pb.matrix))
    bpy.context.view_layer.update()


def g(arm, nome, eixo, graus):
    if graus and nome in arm.pose.bones:
        P.gira(arm, nome, eixo, graus)


# --- bracos (v1: peca unica por braco; v2 trocara so estas duas funcoes) ---
def braco_d(arm, fwd=0.0, out=0.0, tw=0.0, haste_fwd=0.0, haste_out=0.0, roll=0.0):
    """Braco direito (pendulo). fwd: + = para frente; out: + = abre para fora (alem do repouso); tw: torcao."""
    if "Braco_D" in arm.pose.bones:  # rig v2
        g(arm, "Braco_D", VY, -fwd)
        g(arm, "Braco_D", VX, -out)
        g(arm, "Braco_D", VZ, tw)
        g(arm, "Pendulo", VY, -haste_fwd)
        g(arm, "Pendulo", VX, -haste_out)
        if roll:   # gira o peso em torno do eixo da haste (mostra o peso de frente em vez de de perfil)
            pb = arm.pose.bones["Pendulo"]
            eixo = (arm.matrix_world.to_3x3() @ (pb.tail - pb.head)).normalized()
            P.gira(arm, "Pendulo", eixo, roll)
    else:
        g(arm, "Pendulo", VY, -(fwd + haste_fwd))
        g(arm, "Pendulo", VX, -(out + haste_out))
        g(arm, "Pendulo", VZ, tw)


def braco_e(arm, fwd=0.0, out=0.0, tw=0.0, punho_fwd=0.0, punho_out=0.0):
    """Braco esquerdo (cubo + 2 laminas). fwd: + = para frente; out: + = abre para fora."""
    if "Braco_E" in arm.pose.bones:  # rig v2
        g(arm, "Braco_E", VY, -fwd)
        g(arm, "Braco_E", VX, out)
        g(arm, "Braco_E", VZ, tw)
        g(arm, "CuboLaminas", VY, -punho_fwd)
        g(arm, "CuboLaminas", VX, punho_out)
    else:
        g(arm, "CuboLaminas", VY, -(fwd + punho_fwd))
        g(arm, "CuboLaminas", VX, out + punho_out)
        g(arm, "CuboLaminas", VZ, tw)


def perna(arm, lado, coxa=0.0, joelho=0.0, abre=0.0, pe_extra=0.0):
    """coxa: + = para frente; joelho: + = dobra (graus, ate ~70); pe fica reto no chao (soma oposta)."""
    c, k, p = f"Coxa_{lado}", f"Canela_{lado}", f"Pe_{lado}"
    sinal = 1.0 if lado == "E" else -1.0
    if abre:
        g(arm, c, VX, sinal * abre)
    g(arm, c, VY, -coxa)
    g(arm, k, VY, joelho)
    g(arm, p, VY, coxa - joelho + pe_extra)  # mantem a sola paralela ao chao
    if abre:
        g(arm, p, VX, -sinal * abre)           # e sem rolar de lado


def pose(arm, bob=0.0, shx=0.0, shy=0.0, lean=0.0, roll=0.0, twist=0.0, bacia_lean=0.0,
         cab_z=0.0, cab_y=0.0, cab_x=0.0, cab_t=(0.0, 0.0, 0.0), chave=0.0,
         d_fwd=0.0, d_out=0.0, d_tw=0.0, d_haste_fwd=0.0, d_haste_out=0.0, d_roll=0.0,
         e_fwd=0.0, e_out=0.0, e_tw=0.0, e_punho_fwd=0.0, e_punho_out=0.0, lam_h=0.0, lam_m=0.0,
         pd=(0.0, 0.0), pe=(0.0, 0.0), abre_d=0.0, abre_e=0.0, pe_extra_d=0.0, pe_extra_e=0.0, pin=False):
    P.zera(arm)
    if pin and not _REF:
        for l in "DE":
            _REF[l] = _np_arr(_pe_pos(arm, l))
    if bob or shx or shy:
        _transl(arm, "Bacia", (shx, shy, bob))
    if bacia_lean:
        g(arm, "Bacia", VY, bacia_lean)
    if lean:
        g(arm, "Tronco", VY, lean)
    if roll:
        g(arm, "Tronco", VX, roll)
    if twist:
        g(arm, "Tronco", VZ, twist)
    if any(cab_t):
        _transl(arm, "Cabeca", cab_t)
    if cab_z:
        g(arm, "Cabeca", VZ, cab_z)
    if cab_y:
        g(arm, "Cabeca", VY, cab_y)
    if cab_x:
        g(arm, "Cabeca", VX, cab_x)
    if chave:
        g(arm, "Chave", VX, chave)
    braco_d(arm, d_fwd, d_out, d_tw, d_haste_fwd, d_haste_out, d_roll)
    braco_e(arm, e_fwd, e_out, e_tw, e_punho_fwd, e_punho_out)
    g(arm, "Lamina_hora", VX, lam_h)
    g(arm, "Lamina_minuto", VX, lam_m)
    if pin:
        pd, pe, abre_d, abre_e = _pina(arm, pd, pe, abre_d, abre_e, pe_extra_d, pe_extra_e,
                                       repr((bob, shx, shy, bacia_lean)))
    perna(arm, "D", pd[0], pd[1], abre_d, pe_extra_d)
    perna(arm, "E", pe[0], pe[1], abre_e, pe_extra_e)
    bpy.context.view_layer.update()


# --- pes plantados: resolve coxa/joelho/abre de cada perna para o pe ficar onde estava no repouso (sem deslizar) ---
_REF = {}
_CACHE = {}


def _np_arr(v):
    import numpy as np
    return np.array(v[:], float)


def _pe_pos(arm, lado):
    return arm.matrix_world @ arm.pose.bones["Pe_" + lado].head


def _zera_pernas(arm):
    for l in "DE":
        for pre in ("Coxa_", "Canela_", "Pe_"):
            arm.pose.bones[pre + l].matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def _pina(arm, pd, pe, abre_d, abre_e, ped, pee, chave_cache):
    """Chamado com o corpo ja posto (bacia, tronco). Devolve (pd, pe, abre_d, abre_e) que mantem os pes no repouso."""
    import numpy as np
    key = chave_cache + repr((pd, pe, abre_d, abre_e, TUNE.get("ant_bob")))
    if key in _CACHE:
        return _CACHE[key]
    x = {"D": np.array([pd[0], max(pd[1], 25.0), abre_d], float), "E": np.array([pe[0], max(pe[1], 25.0), abre_e], float)}
    ex = {"D": ped, "E": pee}
    lim = ((-40.0, 40.0), (0.0, 72.0), (-25.0, 25.0))

    def avalia(xx):
        _zera_pernas(arm)
        for l in "DE":
            perna(arm, l, xx[l][0], xx[l][1], xx[l][2], ex[l])
        return {l: np.array(_pe_pos(arm, l)[:]) for l in "DE"}

    def clampa(v):
        return np.array([min(max(v[j], lim[j][0]), lim[j][1]) for j in range(3)])

    lamb = {"D": 1e-3, "E": 1e-3}
    r0 = avalia(x)
    for _it in range(24):
        err = {l: _REF[l] - r0[l] for l in "DE"}
        if max(np.linalg.norm(err[l]) for l in "DE") < 3e-4:
            break
        J = {l: np.zeros((3, 3)) for l in "DE"}
        for j in range(3):
            xx = {l: x[l].copy() for l in "DE"}
            for l in "DE":
                xx[l][j] += 1.0
            r1 = avalia(xx)
            for l in "DE":
                J[l][:, j] = (r1[l] - r0[l]) / 1.0
        cand = {}
        for l in "DE":
            A_ = J[l]
            dx = np.linalg.solve(A_.T @ A_ + lamb[l] * np.eye(3) * (np.trace(A_.T @ A_) / 3.0 + 1e-12), A_.T @ err[l])
            cand[l] = clampa(x[l] + np.clip(dx, -15.0, 15.0))
        r1 = avalia(cand)
        for l in "DE":
            if np.linalg.norm(_REF[l] - r1[l]) < np.linalg.norm(err[l]):
                x[l] = cand[l]
                lamb[l] = max(lamb[l] * 0.5, 1e-6)
            else:
                lamb[l] = min(lamb[l] * 4.0, 1e3)
        r0 = avalia(x)
    _zera_pernas(arm)
    out = (tuple(x["D"][:2]), tuple(x["E"][:2]), float(x["D"][2]), float(x["E"][2]))
    _CACHE[key] = out
    return out


# ---------------------------------------------------------------------------------------------
def p_idle(k, n):
    t = k / n
    return dict(
        bob=0.006 * S(TAU * t), lean=2.0 + 1.5 * S(TAU * t + 0.6), roll=1.2 * S(TAU * t + 1.5),
        cab_z=6.0 * S(TAU * t + 2.0), cab_y=2.0,
        d_out=0.0, d_haste_fwd=5.0 * S(TAU * t), d_haste_out=-4.0 * S(TAU * t + 0.8),   # pendulo oscila (lento, ~+-5 graus)
        e_fwd=3.0 + 1.5 * S(TAU * t + 1.2), e_out=0.0, lam_h=1.5 * S(TAU * t), lam_m=-2.0 * S(TAU * t + 0.4),
        pd=(1.5, 1.0), pe=(-1.5, 1.0),
    )


def p_andar(k, n):
    t = k / n
    a = 24.0
    sd = S(TAU * t)                    # perna direita: + = frente
    se = -sd
    # joelho dobra quando a perna vem para frente (fase de balanco)
    jd = 38.0 * max(0.0, C(TAU * t))
    je = 38.0 * max(0.0, -C(TAU * t))
    return dict(
        bob=-0.010 + 0.020 * abs(sd) * 0.0 + 0.012 * abs(C(TAU * t)), lean=5.0 + 1.2 * C(TAU * 2 * t),
        roll=-3.0 * sd, twist=4.0 * sd, cab_z=-3.0 * sd,
        pd=(a * sd, jd), pe=(a * se, je),
        d_fwd=-14.0 * se * 0.0 + 10.0 * se, d_haste_fwd=-8.0 * sd, d_haste_out=3.0 * C(TAU * t),
        e_fwd=14.0 * sd, e_out=0.0, lam_h=4.0 * S(TAU * t + 0.5), lam_m=-5.0 * S(TAU * t + 0.2),
    )


def p_despertar(k, n):
    # cabeca baixa, apagado -> ergue o tronco, mostrador acende, maos acordam; ultimo = idle q0
    u = k / (n - 1)
    e = u * u * (3 - 2 * u)
    i0 = p_idle(0, 4)
    d = dict(i0)
    d["lean"] = i0["lean"] + 16.0 * (1 - e)
    d["cab_y"] = i0["cab_y"] + 14.0 * (1 - e)
    d["bob"] = i0["bob"] - 0.018 * (1 - e)
    d["d_fwd"] = 6.0 * (1 - e)
    d["e_fwd"] = i0["e_fwd"] + 8.0 * (1 - e)
    d["pd"] = (i0["pd"][0], i0["pd"][1] + 12.0 * (1 - e))
    d["pe"] = (i0["pe"][0], i0["pe"][1] + 12.0 * (1 - e))
    d["roll"] = 3.0 * S(TAU * u * 1.5) * (1 - e)
    return d


def p_virada(k, n):
    u = k / (n - 1)
    seq = [  # para, ombros caem, tremor, vapor (so desenho), volta a guarda
        dict(lean=3, bob=0.0),
        dict(lean=14, bob=-0.020, cab_y=6, d_fwd=4, e_fwd=6, roll=3),
        dict(lean=20, bob=-0.030, cab_y=8, d_fwd=8, e_fwd=10, roll=-3, cab_z=-8),
        dict(lean=22, bob=-0.034, cab_y=9, d_fwd=10, e_fwd=12, roll=4, cab_z=8),
        dict(lean=12, bob=-0.020, cab_y=5, d_fwd=4, e_fwd=6, roll=-2, cab_z=0),
        dict(lean=4, bob=-0.004, cab_y=2),
    ]
    p = dict(seq[k])
    p.setdefault("pd", (2.0, 8.0 + 14 * (1 if 0 < k < 5 else 0)))
    p["pe"] = (p["pd"][0] * -1, p["pd"][1])
    return p


def p_morte(k, n):
    seq = [
        dict(lean=8, bob=-0.004, cab_z=-10, cab_y=8, d_fwd=4, e_fwd=6),
        dict(lean=18, bob=-0.030, cab_z=-18, cab_y=12, roll=5, d_fwd=8, e_fwd=10, pd=(6, 40), pe=(-3, 34)),
        dict(lean=34, bob=-0.075, cab_z=-26, cab_y=16, roll=9, d_fwd=14, e_fwd=18, pd=(14, 62), pe=(-5, 55), cab_t=(0.03, -0.02, 0.0)),
        dict(lean=52, bob=-0.115, cab_z=-34, cab_y=30, roll=14, d_fwd=20, e_fwd=24, pd=(24, 70), pe=(-6, 68), d_haste_fwd=30, cab_t=(0.12, -0.10, -0.12)),
        dict(lean=62, bob=-0.130, cab_z=-40, cab_y=70, roll=16, d_fwd=26, e_fwd=30, pd=(30, 70), pe=(-8, 70), d_haste_fwd=50, cab_t=(0.20, -0.16, -0.25)),
        dict(lean=64, bob=-0.130, cab_z=-40, cab_y=90, roll=16, d_fwd=28, e_fwd=32, pd=(30, 70), pe=(-8, 70), d_haste_fwd=60, cab_t=(0.21, -0.17, -0.27)),
    ]
    return dict(seq[k])


def p_brecha(k, n):
    t = k / n
    return dict(lean=14 + 1.5 * S(TAU * t), bob=-0.022, cab_y=6, roll=2.0 * S(TAU * t + 0.5),
                d_fwd=0.0, d_haste_fwd=0.0, e_fwd=-4.0, pd=(0.0, 14.0), pe=(0.0, 14.0))


def _ant(k, lado, d, bob_extra=0.0):
    """Antecipacao de corpo nos avisos (refino 02/12): peso numa perna (quadril ~3% para o lado do golpe), tronco girando
    ~13 graus para o lado do golpe, cabeca inclinando ~8, joelhos dobrando em q2 (corpo ~4% mais baixo) e subindo em q3.
    lado = +1 golpe pela esquerda (+Y), -1 pela direita (-Y). Pes plantados por _pina (pin=True)."""
    T = TUNE
    f = (0.15, 0.65, 1.0, 1.0)[k]
    bob = (-0.004, -0.018, T["ant_bob"], T["ant_bob3"])[k]
    d.update(pin=True, shy=d.get("shy", 0.0) + lado * T["ant_shy"] * f, bob=d.get("bob", 0.0) + bob + bob_extra,
             twist=d.get("twist", 0.0) + lado * T["ant_twist"] * f,
             roll=d.get("roll", 0.0) + lado * T["ant_roll"] * f,
             cab_x=-lado * T["ant_cab"] * f)
    return d


# Varredura (A): recua o tronco, cruza as 2 laminas, abre os bracos; q final = laminas abertas (vermelho)
def p_aviso_a(k, n):
    seq = [
        dict(lean=-3, e_fwd=20, e_out=-8, e_tw=0, lam_h=-10, lam_m=10, d_fwd=4),
        dict(lean=-6, e_fwd=30, e_out=10, e_tw=0, lam_h=-24, lam_m=20, d_fwd=8, d_out=6),
        dict(lean=-9, e_fwd=10, e_out=40, e_tw=24, lam_h=-30, lam_m=30, d_fwd=10, d_out=10),
        dict(lean=-12, e_fwd=0, e_out=62, e_tw=48, lam_h=-18, lam_m=18, d_fwd=12, d_out=14),
    ]
    return _ant(k, +1, dict(seq[k]))


def p_ataque_a(k, n):
    seq = [  # q0 = acerto (varre ~100 graus da traseira para a frente)
        dict(lean=12, e_out=62, e_tw=-8, lam_h=-6, lam_m=6, twist=-14, d_fwd=8, shx=0.02),
        dict(lean=10, e_out=54, e_tw=-42, lam_h=-6, lam_m=6, twist=-30, d_fwd=8),
        dict(lean=4, e_out=20, e_tw=-52, twist=-10, d_fwd=4),
    ]
    return dict(seq[k])


# Pendulo (B): ergue o braco do pendulo, haste de lado; q final = pendulo no alto
def p_aviso_b(k, n):
    seq = [
        dict(d_out=14, d_haste_out=0, d_fwd=6, lean=-2),
        dict(d_out=40, d_haste_out=14, d_fwd=0, lean=-4),
        dict(d_out=62, d_haste_out=40, d_fwd=0, lean=-5, roll=-3),
        dict(d_out=75, d_haste_out=68, d_fwd=0, lean=-6, roll=-5),
    ]
    return _ant(k, -1, dict(seq[k]))


def p_ataque_b(k, n):
    seq = [  # q0 = 1o acerto (a frente); varre ate atras, freia, volta (2o acerto no q final)
        dict(d_out=75, d_haste_out=26, d_tw=TUNE['b0_tw'], lean=10, twist=-10),
        dict(d_out=75, d_haste_out=6, d_tw=40, lean=10, twist=-18),
        dict(d_out=75, d_haste_out=0, d_tw=0, lean=6, twist=-6),
        dict(d_out=75, d_haste_out=0, d_tw=-40, lean=2, twist=8),
        dict(d_out=75, d_haste_out=0, d_tw=-72, lean=0, twist=16),
        dict(d_out=75, d_haste_out=20, d_tw=TUNE['b0_tw'], lean=10, twist=-10),
    ]
    return dict(seq[k])


# Badalada (C): puxa o pendulo para tras como um badalo; bate no chao
def p_aviso_c(k, n):
    T = TUNE
    seq = [
        dict(d_fwd=-14, d_out=14, lean=-3),
        dict(d_fwd=T["c_fwd"] * 0.45, d_haste_fwd=T["c_hfwd"] * 0.35, d_out=T["c_out"] * 0.7, d_roll=T["c_roll"] * 0.5, lean=-6),
        dict(d_fwd=T["c_fwd"], d_haste_fwd=T["c_hfwd"], d_out=T["c_out"], d_haste_out=T["c_hout"], d_roll=T["c_roll"], lean=-9, roll=-3),
        dict(d_fwd=T["c_fwd"] + 6, d_haste_fwd=T["c_hfwd"] + 6, d_out=T["c_out"] + 4, d_haste_out=T["c_hout"], d_roll=T["c_roll"], lean=-11, roll=-4),
    ]
    return _ant(k, -1, dict(seq[k]))


def p_ataque_c(k, n):
    seq = [  # q0 = o peso desce de cima e bate no chao na frente; q1 rebate; q2 volta
        dict(d_fwd=TUNE["c0_fwd"], d_out=TUNE["c0_out"], lean=TUNE["c0_lean"], bob=-0.020, d_roll=40.0),
        dict(d_fwd=40, d_out=6, lean=14, bob=-0.014, shy=0.0, d_roll=20.0),
        dict(d_fwd=12, d_out=6, lean=4, bob=-0.006),
    ]
    return dict(seq[k])


# Estocada (D): ergue as laminas sobre a cabeca; 5 estocadas no chao
def p_aviso_d(k, n):
    seq = [
        dict(e_fwd=40, e_out=-10, lean=-3, lam_h=-8, lam_m=8),
        dict(e_fwd=90, e_out=-18, lean=-6, lam_h=-14, lam_m=14),
        dict(e_fwd=140, e_out=-22, lean=-8, lam_h=-12, lam_m=12),
        dict(e_fwd=165, e_out=-20, lean=-10, lam_h=-8, lam_m=8),
    ]
    return _ant(k, +1, dict(seq[k]))


def p_ataque_d(k, n):
    T = TUNE
    ata = dict(e_fwd=T["d_fwd"], e_out=T["d_out"], lean=T["d_lean"], shx=T["d_shx"], bob=-0.04, pin=True, lam_h=-6, lam_m=6)
    alto = dict(e_fwd=140, e_out=-20, lean=-4, shx=0.0, bob=-0.02, pin=True, lam_h=-8, lam_m=8)
    seq = [ata, alto, ata, alto, ata, dict(e_fwd=100, e_out=-10, lean=8, shx=0.04, bob=-0.02, pin=True, lam_h=-8, lam_m=8)]
    return dict(seq[k])


ANIMS = {
    "idle": p_idle, "andar": p_andar, "despertar": p_despertar, "virada": p_virada, "morte": p_morte, "brecha": p_brecha,
    "aviso_a": p_aviso_a, "ataque_a": p_ataque_a, "aviso_b": p_aviso_b, "ataque_b": p_ataque_b,
    "aviso_c": p_aviso_c, "ataque_c": p_ataque_c, "aviso_d": p_aviso_d, "ataque_d": p_ataque_d,
}

# oscilacao da chave (graus em torno de 0 = sempre de costas): nunca de perfil
KEY_OSC = {a: [0.0] * n for a, n in QUADROS.items()}
KEY_OSC["idle"] = [-40, 0, 40, 0]
KEY_OSC["andar"] = [-50, -25, 25, 50, 25, -25]
KEY_OSC["despertar"] = [0, 10, -15, 25, -25, 0]
KEY_OSC["brecha"] = [0, 0]
KEY_OSC["morte"] = [0, 30, -40, 20, 10, 10]
KEY_FACE = {"se": 0.0, "ne": 0.0}


def params(anim, k, n=None, d="se"):
    n = n or QUADROS[anim]
    p = dict(ANIMS[anim](k, n))
    ko = KEY_OSC.get(anim, [0.0] * n)
    p["chave"] = KEY_FACE.get(d, 0.0) + (ko[k] if k < len(ko) else 0.0)
    if anim == "aviso_a" and k == n - 1 and d == "se":
        # na se o braco que sobe aparecia atras da cabeca: leva para o lado, quase horizontal na tela (ne nao muda)
        p.update(e_fwd=TUNE["a3_fwd"], e_out=TUNE["a3_out"], e_tw=TUNE["a3_tw"], twist=p.get("twist", 0.0) + TUNE["a3_dtwist"])
    if anim == "ataque_a" and d == "ne":
        # no ne a lamina abria para o lado ERRADO da tela (esquerda); a mira e a direita/cima: tronco gira para a direita e o corpo avanca,
        # o braco varre para a frente (alcance 4-5 U para a direita, como no se)
        ov = [dict(twist=-48.0, e_fwd=70, e_out=62, e_tw=-40, shx=0.12, bob=-0.030),
              dict(twist=-60.0, e_fwd=70, e_out=62, e_tw=-40, shx=0.20, bob=-0.040),
              dict(twist=-40.0, e_fwd=60, e_out=55, e_tw=-30, shx=0.10, bob=-0.030)][k]
        p.update(ov); p["pin"] = True
    if anim == "ataque_d" and d == "ne" and k in (0, 2, 4):
        # no ne a estocada para a frente fica atras do corpo: gira o tronco para a direita para a ponta chegar a direita da tela
        p.update(twist=TUNE["d_ne_twist"], e_fwd=TUNE["d_ne_fwd"], e_out=TUNE["d_ne_out"], e_tw=TUNE["d_ne_tw"], shx=TUNE["d_ne_shx"])
    return p


def chao(anim, k):
    return "tudo" if (anim == "morte" and k >= 2) else "pes"


def aplica(arm, anim, k, n=None, d="se"):
    pose(arm, **params(anim, k, n, d))

