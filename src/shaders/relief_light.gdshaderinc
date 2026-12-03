// Relevo de luz do cenário (01/12/2026, [2] Programador Líder; pedido do chefe 6ffde6c2, combinado com o
// [2] Artista Técnico): a pintura de hoje continua como está e o mapa de normais só MOVE a luz sobre ela.
// Incluído por floor_lit.gdshader (chão), scenery_relief.gdshader (parede e objetos em pé) e
// front_wall_fade.gdshader (pilares). Sem luz 2D da engine (ADR-0002, item 11): a conta é feita aqui, com as
// luzes da sala (RoomScenery.light_sources) que o SceneryRelief empacota em px.
//
// A conta: para cada luz, peso = força x queda(distância); o ganho é a diferença entre o que a normal do pixel
// recebe (n.l) e o que uma superfície LISA, de frente, receberia (0, 0, 1).l. Uma superfície lisa dá ganho 0,
// então onde o mapa é liso (ou não existe) a cor sai igual à de hoje. O fator final fica preso entre
// 1 - sombra_máx e 1 + luz_máx (o teto do Diretor de Arte: o relevo nunca esconde inimigo nem aviso de golpe).
//
// Quadro de cada superfície (x, y, z em px; a normal e as luzes vêm no mesmo quadro):
//   chão:      x = gx, y = gy, z = para cima;
//   parede:    x = ao longo da parede, y = para cima, z = para dentro da sala;
//   em pé:     x = direita da tela, y = para cima, z = para a câmera (a profundidade é o y da tela x 2).
// Custo: até 8 voltas de contas por pixel (sem leitura de textura); só roda com relief_on ligado.

const int RELIEF_MAX = 7;

uniform int relief_count = 0;
// xyz = a luz no quadro da superfície; w = alcance em px.
uniform vec4 relief_pos[8];
// rgb = cor da luz (não tinge: o relevo só muda o valor); a = força.
uniform vec4 relief_col[8];
// x = ganho; y = teto de luz (fator máximo - 1); z = teto de sombra (1 - fator mínimo); w = quanto do relevo entra (0 a 1).
uniform vec4 relief_limits = vec4(1.0, 0.18, 0.14, 1.0);
// Tremor da lanterna: multiplica a força das luzes fixas (perto de 0).
uniform float relief_flicker = 0.0;
// Luz que anda (a do herói): mesma forma de relief_pos / relief_col; força 0 = desligada.
uniform vec4 relief_dyn_pos = vec4(0.0);
uniform vec4 relief_dyn_col = vec4(0.0);
// Luz-chave: a luz fria que entra pelas janelas, igual em toda a sala (direção, sem queda). xyz = a direção PARA a
// luz (comprimento 1) no quadro da superfície; w = força; 0 = desligada. Sem ela só as lanternas, os braseiros e
// os lustres dão relevo, e quase nada da sala fica ao alcance deles.
uniform vec4 relief_key = vec4(0.0);

float relief_one(vec3 n, vec3 p, vec4 pos, float power) {
	vec3 to_light = pos.xyz - p;
	float dist = length(to_light);
	vec3 l = to_light / max(dist, 0.001);
	float fade = pow(clamp(1.0 - dist / max(pos.w, 1.0), 0.0, 1.0), 1.5);
	return power * fade * (max(dot(n, l), 0.0) - max(l.z, 0.0));
}

// O fator de luz do relevo no ponto p (px) da superfície, com a normal n (comprimento 1).
float relief_factor(vec3 n, vec3 p) {
	float gain = 0.0;
	for (int i = 0; i < RELIEF_MAX; i++) {
		if (i >= relief_count) {
			break;
		}
		gain += relief_one(n, p, relief_pos[i], relief_col[i].a * (1.0 + relief_flicker));
	}
	if (relief_dyn_col.a > 0.0) {
		gain += relief_one(n, p, relief_dyn_pos, relief_dyn_col.a);
	}
	if (relief_key.w > 0.0) {
		gain += relief_key.w * (max(dot(n, relief_key.xyz), 0.0) - max(relief_key.z, 0.0));
	}
	float k = clamp(1.0 + relief_limits.x * gain, 1.0 - relief_limits.z, 1.0 + relief_limits.y);
	return mix(1.0, k, relief_limits.w);
}
