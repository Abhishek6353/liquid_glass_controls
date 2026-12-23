#include <flutter/runtime_effect.glsl>

uniform vec2 center;
uniform float offsetX;
uniform float expansion;
uniform vec4 track;
uniform float dark;
out vec4 fragColor;

// Signed distance to a horizontal capsule, in logical points.
float capsule(vec2 p, float halfWidth, float radius) {
    return length(vec2(max(abs(p.x) - (halfWidth - radius), 0.0), p.y)) - radius;
}
float coverage(float distance) {
    return 1.0 - smoothstep(-0.30, 0.30, distance);
}
float band(float x) {
    return 1.0 / ((1.0 + x*x) * (1.0 + x*x));
}

// The track is known, so the lens can sample it directly. No screen copy
// or Impeller-only backdrop shader is needed for a standalone switch.
float sampleTrack(vec2 p, vec2 normal, float bend, float feather) {
    float dist = capsule(p - normal * bend, 31.5, 14.0);
    return 1.0 - smoothstep(-feather, feather, dist);
}
void main() {
    vec2 p = FlutterFragCoord().xy - center;
    vec2 q = p - vec2(offsetX, 0.0);
    float t = expansion;
    float radius = mix(12.0, 19.0, t);
    float halfWidth = mix(18.5, 29.0, t);
    float depth = -capsule(q, halfWidth, radius);
    float inLens = coverage(-depth);
    float inTrack = coverage(capsule(p, 31.5, 14.0));
    float shadowDist = max(0.0, capsule(q - vec2(0, 0.6+2.2*t), halfWidth, radius));
    float shadow = (0.045+0.027*t)*band(shadowDist/(1.4+6.2*t));
    // Fade the ambient shadow before it can clip against the widget bounds.
    shadow *= smoothstep(0.0, 5.0, min(center.x-abs(p.x),center.y-abs(p.y)));
    vec3 ambient = dark * t * mix(vec3(.38), track.rgb, .33);
    vec4 under = mix(vec4(ambient*shadow,shadow),vec4(track.rgb*track.a,track.a),inTrack);
    if (inLens == 0.0) { fragColor = under; return; }

    if (t < .001) { fragColor = mix(under, vec4(1), inLens); return; }

    vec2 n = q - vec2(clamp(q.x, radius-halfWidth, halfWidth-radius),0.0);
    n /= max(0.001,length(n));
    float edge = clamp(1.0 - depth/9.0,0.0,1.0);
    float bend = (13.2 + 1.65*dark)*edge*edge*edge;
    vec2 ray = q * vec2(1.14,1.29) + vec2(offsetX,0.0);
    // The short wavelengths collect inside the gold line at the outer rim.
    float dispersion = (1.0 - dark*.78) * 2.7 * edge*edge
                     * (1.0 - 2.0*smoothstep(.12,1.35,depth));
    float blur = 0.62 + 1.65*edge + 3.4*(1.0-t);
    vec3 amount = vec3(sampleTrack(ray,n,bend-dispersion,blur),
                       sampleTrack(ray,n,bend,blur),
                       sampleTrack(ray,n,bend+dispersion,blur));
    float rim = band((depth-.40)/.43);
    float glint = dot(n,vec2(.62,.784));
    float sheen = glint*glint*edge;
    float attenuation = (0.08*edge + .15*rim + .07*sheen) * (1.0-glint);
    vec3 backdrop = mix(vec3(1),vec3(.12,.12,.13),dark);
    vec3 glass = mix(backdrop,track.rgb,amount*track.a);
    glass = mix(glass, vec3(1), .038 + .04*sheen);
    glass *= 1.0-attenuation;
    glass += rim*(.1+.17*glint)*track.rgb;
    // Neutral tracks still pick up a faint spectrum along the rim.
    float neutral = 1.0-smoothstep(.0,.25,abs(track.g-track.r));
    glass *= 1.0 - neutral*0.13*edge*(1.0-glint)*(1.0-dark);
    float fringe = band((depth-1.0)/1.0) * neutral;
    glass += vec3(-glint*.05, .012, glint*.075) * fringe;
    glass += vec3(.24,-.08,-.07)*rim*neutral*max(0.,-glint)*(1.0-dark);
    glass += dark * vec3(.055) * (1.0-amount) * (1.0-edge*.9);
    glass = clamp(glass, 0.0, 1.0);
    float alpha = smoothstep(.03,.97,t);
    fragColor = mix(under,vec4(mix(vec3(1),glass,alpha),1),inLens);
}
