// Vidrio líquido (ADR 0012): refracción en el canto y aberración cromática
// leve, sobre lo que ya llega desenfocado y saturado.
//
// Se usa como ImageFilter.shader dentro de un BackdropFilter recortado a la
// forma del vidrio. El motor rellena u_size (tamaño de la textura de
// entrada, en píxeles físicos) y u_texture (lo que hay detrás). La textura
// es la pantalla entera, así que u_rect dice dónde está este vidrio.
#include <flutter/runtime_effect.glsl>

precision mediump float;

uniform vec2 u_size;
// Rectángulo del vidrio en la textura: x, y, ancho, alto (píxeles físicos).
uniform vec4 u_rect;
// Radio de las esquinas, desplazamiento máximo en el canto y ancho del
// bisel que refracta. Los tres en píxeles físicos.
uniform float u_radius;
uniform float u_refraction;
uniform float u_bezel;
uniform sampler2D u_texture;

out vec4 frag_color;

// Distancia con signo a un rectángulo redondeado centrado (negativa dentro).
float roundRect(vec2 p, vec2 half_size, float r) {
  vec2 q = abs(p) - half_size + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
  vec2 frag = FlutterFragCoord().xy;
  vec2 half_size = u_rect.zw * 0.5;
  vec2 p = frag - (u_rect.xy + half_size);
  float r = min(u_radius, min(half_size.x, half_size.y));
  float d = roundRect(p, half_size, r);

  // Normal hacia fuera (gradiente de la distancia).
  vec2 e = vec2(1.0, 0.0);
  vec2 n = vec2(
    roundRect(p + e.xy, half_size, r) - roundRect(p - e.xy, half_size, r),
    roundRect(p + e.yx, half_size, r) - roundRect(p - e.yx, half_size, r));
  n = n / max(length(n), 1e-4);

  // 0 en el interior plano, 1 en el canto: la curva del bisel.
  float bezel = max(u_bezel, 1.0);
  float t = clamp(1.0 + d / bezel, 0.0, 1.0);
  float bend = t * t * t * u_refraction;

  // Hacia dentro: el canto "aumenta" lo que hay detrás, como una lente.
  vec2 offset = -n * bend;
  vec2 uv_r = clamp((frag + offset * 1.08) / u_size, 0.0, 1.0);
  vec2 uv_g = clamp((frag + offset) / u_size, 0.0, 1.0);
  vec2 uv_b = clamp((frag + offset * 0.92) / u_size, 0.0, 1.0);
  vec4 base = texture(u_texture, uv_g);
  vec3 color = vec3(texture(u_texture, uv_r).r, base.g, texture(u_texture, uv_b).b);

  frag_color = vec4(color, base.a);
}
