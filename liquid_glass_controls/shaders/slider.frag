#include <flutter/runtime_effect.glsl>
uniform vec2 center;
uniform float press;
uniform float direction;
uniform float dark;
uniform vec4 railFilled;
uniform vec4 railEmpty;
uniform vec2 limits;
out vec4 fragColor;

// The track is drawn by the slider. Trace it analytically through the thumb
// so even a grouped backdrop or an older GLES device can refract it.
float rail(vec2 p, float blur) {
    float x = p.x - clamp(p.x, limits.x + 3.5, limits.y - 3.5);
    return 1. - smoothstep(3.5 - blur, 3.5 + blur, length(vec2(x,p.y)));
}
void main() {
    vec2 q = FlutterFragCoord().xy - center;
    float radius = mix(12., 19., press);
    float width = mix(18., 28.5, press);
    vec2 n = q - vec2(clamp(q.x, radius-width, width-radius),0.);
    float depth = radius - length(n);
    float coverage = smoothstep(-.35, .35, depth);
    if (coverage == 0.) { fragColor=vec4(0.); return; }
    n /= max(length(n),.001);
    float edge = clamp(1. - depth / 10., 0., 1.);
    float bend = (13.2 + 1.65*dark)*edge*edge*edge;
    float fringe = 1.8*edge*edge;
    vec2 ray = q * vec2(.88,.72) - n * bend;
    float blur = .72 + 1.25*edge;
    vec3 bands = vec3(rail(ray+n*fringe,blur),rail(ray,blur),rail(ray-n*fringe,blur));
    vec4 track = mix(railFilled,railEmpty,smoothstep(-1.2,1.2,ray.x*direction));
    vec3 backing = mix(vec3(.98,.99,1.),vec3(.16,.17,.19),dark);
    vec3 glass = mix(backing,track.rgb,bands * track.a);
    float glint = dot(n,vec2(.62,.784));
    float rim = 1./(1.+pow(abs(depth-.45)*2.25,2.));
    glass = mix(glass,vec3(1.),.05+.16*glint*glint*edge);
    glass *= 1.-(.08*edge + .14*rim)*(1.-glint);
    glass += vec3(-.05,.015,.075) * glint * edge;
    float t = smoothstep(.03,.96,press);
    float alpha = coverage * (1. - .41*t*(1.-bands.g));
    fragColor = vec4(mix(vec3(1.),clamp(glass,0.,1.),t)*alpha,alpha);
}
