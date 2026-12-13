shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://shaders/coast.gdshaderinc"

uniform sampler2D previous: filter_linear,repeat_disable;
uniform float stepTime;

float trail(vec2 p,vec4 ship,float drive,vec2 churn){
    vec2 q=vessel_frame(p,ship)+churn*.61;
    float edge=abs(q.x)-1.9+.052*sq(max(0.,q.y))+.047*q.y;
    float bow=exp(-sq(edge/.67))*smoothstep(-6.,-.5,q.y)*(1.-smoothstep(4.2,6.2,q.y));
    float stern=exp(-sq(length((q-vec2(0.,-5.3))/vec2(2.12,1.87))));
    float wake=exp(-sq((abs(q.x)-1.84+.24*q.y)/.64))*smoothstep(-11.,-2.,q.y)*(1.-smoothstep(-1.,1.,q.y));
    return (bow*.87+stern*.88+wake*.67)*drive;
}

// Strand's memory pass in world coordinates. R=surf, G=stranded froth,
// B=wet sand, A=surface film. New sources are wakes and the whirlpool.
void fragment(){
    vec2 p=(UV-.5)*span;
    vec4 bank=nearest_bank(p);
    vec3 e=fleck(p*.19-vec2(.031,.104)*time);
    vec3 f=fleck(p*.49+e.xy*.06+vec2(.064,-.127)*time);
    vec2 velocity=vec2(.11+e.y*.43+.23*f.y,.27+.23*e.x+.29*f.x);
    float wet=1.;
    float injection=0.;
    float left=0.;
    if(bank.w>-13.){
        float x=bank.z;
        float local=clockAt(x,time), age=mod(local-.64,cycle)+.64;
        float line=surge(x,age,time);
        float past=mod(clockAt(x,time-.032)-.64,cycle)+.64;
        float rate=clamp((line-surge(x,past,time-.032))/.032,-1.7,3.8);
        float edge=line-bank.w;
        wet=smoothstep(-.035,.035,edge);
        float w=smoothstep(-3.,-.55,bank.w-tide*8.);
        float moving=local-cycle*floor((local+2.7)/cycle);
        float q=bank.w-base-moving*speed;
        float br=moving-breaker(x,time);
        float roller=exp(-sq((q-.38)/1.14))*smoothstep(-.23,.25,br);
        float wash=mix(rate,.36*rate,smoothstep(.04,3.7,edge));
        velocity+=bank.xy*mix(roller*2.35,wash,w);
        injection=max(roller,exp(-sq((edge-.12)/.33))*w*sat(rate*1.35));
        left=exp(-sq(edge/.186))*sat(-rate*2.)*sat(.57+e.g+f.r);
    }
    injection=max(injection,max(trail(p,hull_a,wakes.x,e.xy),trail(p,hull_b,wakes.y,e.xy)));
    vec2 d=p-monster.xy;
    float r=length(d);
    float whirl=monster.z*(1.-smoothstep(4.,14.,r));
    velocity+=whirl*(vec2(-d.y,d.x)*.71-d*.22);
    injection+=whirl*smoothstep(.21,.56,f.x+e.g+.23)*smoothstep(2.,6.,r);
    vec4 old=texture(previous,UV);
    vec4 upstream=texture(previous,UV-velocity*stepTime/span);
    float breakup=1.+e.b*.65+f.g*.56;
    float surf=max(upstream.r*exp(-stepTime*.55*breakup),sat(injection*(.91+.51*e.r+.42*f.g)));
    left=max(old.g*exp(-stepTime*.93*breakup),left);
    float damp=max(wet,old.b*exp(-stepTime*.074));
    float film=max(wet,old.a*exp(-stepTime*.72*breakup));
    COLOR=vec4(surf*wet,left,damp,film);
}
