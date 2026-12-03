import sys
p=sys.argv[1]; t=open(p,encoding="utf8").read()
a='''    lin = srgb_lin(rgb) * ganho_luz
    warm_gain = np.array([1.05, 1.00, 0.93], np.float32)[None, None, :]
    lin_warm = lin * (warm_gain * (1.0 - verm_mask[..., None]) + verm_mask[..., None])'''
b='''    # rodada 2: cobre menos laranja (iguala matiz/saturacao do desenho de hoje) e ferro sem o ganho quente
    _mx = rgb.max(-1)
    _d = _mx - rgb.min(-1) + 1e-6
    _s = _d / (_mx + 1e-6)
    _hue = 60.0 * (rgb[..., 1] - rgb[..., 2]) / _d
    m_cu = ((rgb[..., 0] >= rgb[..., 1]) & (rgb[..., 1] >= rgb[..., 2])).astype(np.float32) \\
        * smoothstep(0.42, 0.52, _s) * smoothstep(1.0, 4.0, _hue) * smoothstep(33.0, 29.0, _hue)
    rgb = np.stack([rgb[..., 0] * (1.0 - COBRE_R * m_cu), rgb[..., 1] * (1.0 + COBRE_G * m_cu),
                    np.minimum(1.0, rgb[..., 2] * (1.0 + COBRE_B * m_cu))], -1)
    m_fe = smoothstep(0.34, 0.22, _s) * (_mx > 0.04)
    lin = srgb_lin(rgb) * ganho_luz
    warm_gain = np.array([1.05, 1.00, 0.93], np.float32)[None, None, :]
    warm_gain = 1.0 + (warm_gain - 1.0) * (1.0 - m_fe[..., None])
    lin_warm = lin * (warm_gain * (1.0 - verm_mask[..., None]) + verm_mask[..., None])'''
assert t.count(a)==1
t=t.replace(a,b)
a2='def processa_quadro('
t=t.replace(a2,'COBRE_R, COBRE_G, COBRE_B = 0.02, 0.04, 0.35\n\n\n'+a2,1)
open(p,"w",encoding="utf8").write(t); print("ok")
