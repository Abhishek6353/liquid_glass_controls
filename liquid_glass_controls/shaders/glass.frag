#include <flutter/runtime_effect.glsl>
uniform vec2 uSize; // Bound by ImageFilter.shader.
uniform float radius;
uniform float strength;
uniform float pixelRatio;
uniform float softness;
uniform vec2 widgetOrigin;
uniform vec2 widgetSize;
uniform float pressure;
uniform vec2 touchPoint;
uniform sampler2D backdrop;
out vec4 fragColor;

vec4 sampleAt(vec2 pos){
    vec2 uv=clamp(pos/uSize,vec2(0.001),vec2(0.999));
    // The backdrop pass already supplies an oriented texture on the
    // tested Impeller GLES and Metal paths. Do not mirror the scene again.
    return texture(backdrop,uv);
}

void main(){
    vec2 p=FlutterFragCoord().xy;
    // Some backends bind the screen, others bind a cropped input.
    vec2 h=min(widgetSize,uSize)*0.5;
    vec2 local=p-step(widgetSize+vec2(2.),uSize)*widgetOrigin;
    float r=min(radius*pixelRatio,min(h.x,h.y));
    vec2 q=abs(local-h)-h+r;
    vec2 outer=max(q,vec2(0.0));
    float d=max(0.,r-length(outer)-min(max(q.x,q.y),0.));
    vec2 n=outer/max(length(outer),.001);
    if(length(outer)<.001)n=q.x>q.y?vec2(1,0):vec2(0,1);
    n*=sign(local-h);
    float edge=1.-smoothstep(0.,max(2.,min(r,14.*pixelRatio)),d);
    vec2 bend=n*strength*edge*edge*min(r*.55,8.*pixelRatio);
    // The held surface swells into a lens centered under the finger.
    vec2 delta=local-h*(1.+touchPoint);
    float falloff=1./(1.+dot(delta,delta)/max(1.,3.*h.y*h.y));
    float swell=pressure*(.55+.45*falloff);
    bend*=1.+swell*.84;
    vec2 mid=p-bend-delta*(falloff*pressure*.21*strength);
    vec2 a=vec2(softness*pixelRatio*(1.-edge*.7),0);
    vec2 b=a.yx;
    vec4 base=sampleAt(mid);
    vec4 blur=(sampleAt(mid+a)+sampleAt(mid-a)+sampleAt(mid+b)+sampleAt(mid-b)+
        sampleAt(mid+(a+b)*.46)+sampleAt(mid+(a-b)*.46)+
        sampleAt(mid-(a+b)*.46)+sampleAt(mid-(a-b)*.46)+base*2.)*.1;
    blur.r=mix(blur.r,sampleAt(mid+bend*(.12+.10*swell)).r,edge*.68);
    blur.b=mix(blur.b,sampleAt(mid-bend*(.12+.10*swell)).b,edge*.68);
    float light=dot(n,vec2(-.48,-.877));
    float shine=(light*light*.24+.05+.16*swell)*edge*edge;
    fragColor=vec4(mix(blur.rgb,vec3(blur.a),shine),blur.a);
}
