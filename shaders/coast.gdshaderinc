// Strand: shared sea clock for the geometry and the two foam history buffers.
// Textures in the WebGL original used flipY, so restore that addressing here.
uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
uniform float time;
uniform float wind = 0.87;
uniform float heightScale = 0.91;
uniform float tide = 0.0;
uniform vec3 islands[7];
uniform vec4 hull_a;
uniform vec4 hull_b;
uniform vec4 monster;
uniform vec4 wakes;
const float span = 156.0;
float sq(float f){return f*f;}
float sat(float v){return clamp(v,0.0,1.0);}
vec2 flip(vec2 uv) {return vec2(uv.x,-uv.y);}
vec3 fleck(vec2 p){return texture(flow,flip(p)).rgb-.5;}

// Closest strand in the archipelago. Returns onshore direction, signed reach,
// and a continuous coordinate along a shore, so ripples don't tear at a seam.
vec4 nearest_bank(vec2 p) {
    vec2 axis=vec2(0.,1.);
    float reach=-1000.;
    float along=0.;
    for(int i=0;i<7;i++){
        vec2 d=islands[i].xy-p;
        float len=length(d);
        float z=islands[i].z-len;
        if(z>reach) {
            reach=z;
            axis=d/max(len,.001);
            along=d.x*.93+d.y*.37+float(i)*4.7;
        }
    }
    reach+=.57*sin(p.x*.62-.43*p.y)+.41*sin(p.x*.29+p.y*.46);
    return vec4(axis,along,reach);
}

vec2 vessel_frame(vec2 p,vec4 ship){
    vec2 delta=p-ship.xy;
    return vec2(dot(delta,vec2(-ship.w,ship.z)),dot(delta,ship.zw));
}
const float cycle = 6.65;
const float speed = 3.28;
const float base = -4.65;
float beach(vec2 p) {
    return min(p.y,18.)*.087-.095+.045*sin(p.x*1.35+.3*sin(p.y))+.019*sin(2.8*p.x+1.3*p.y);
}
// Longshore phase variations make a crest peel down the beach.
float clockAt(float x,float t){
    return t+.44*sin(.36*t)+.19*sin(.85*t)-.078*x+.25*sin(.41*x+.63*t)+.11*sin(1.22*x-.59*t);
}
float breaker(float x,float t){
    return .29*sin(x*.69+t*.34)+.18*cos(x*1.47-t*.85)+.055*sin(x*3.5+t);
}
float crestHeight(float x,float t){
    return heightScale*(1.16+.15*cos(t*.46)+.085*sin(t*.25-.16*x)+.15*sin(t*.83+x*.45)+.11*sin(t*.52-x*1.22));
}
float surge(float x,float age,float t) {
    float a=clamp((age-.84)/2.68,0.,1.);
    float back=smoothstep(3.43,cycle+.55,age);
    float reach=2.84+.43*cos((t-age)*.46)+.29*sin(x*1.38+t*.54)+.18*sin(x*2.7-t*.59)+.22*sin(x*.52)+.08*cos(4.4*x+.7*t);
    return tide*8.-.91+(reach+.91+.8*(heightScale-1.))*(a*(2.-a)-back);
}
// q is horizontal distance from the local crest. The leading lip moves
// ahead of its base as it rolls over, then collapses into the wash.
vec3 ocean(vec2 p,out vec4 wave,out vec4 shore){
    float x=p.x,z=p.y, local=clockAt(x,time);
    float age=mod(local-.64,cycle)+.64;
    float line=surge(x,age,time);
    float a=mod(local-(z-base)/speed+cycle*.5,cycle)-cycle*.5;
    float q=-a*speed;
    float b=(z-base)/speed+a-breaker(x,time);
    float rough=.24+.76*sqrt(wind);
    float near_band= smoothstep(-16.,-5.,z);
    float crash=smoothstep(-.06,.57,b);
    float band=exp(-sq(q/(q>0.?mix(1.05,.74,near_band):mix(2.5,1.6,near_band))));
    float h=crestHeight(x,time)*mix(.49,1.,near_band);
    float curl=near_band*min(1.,heightScale)*smoothstep(-1.32,-.18,b)*(1.-smoothstep(.05,.46,b));
    float falling=smoothstep(-.32,.39,b);
    float lip=exp(-sq((q-.13)/.48));
    float dx=curl*lip*(.97+.19*falling);
    dx+=near_band*band*.23*(1.-crash);
    float side=-.13*dx+.036*band*sin(2.6*x+time);
    float wash=smoothstep(-2.95,-.62,z-tide*8.);
    vec3 n=textureLod(ripples,flip((p-vec2(.16,.97)*time)*.077),0.).rgb-.5;
    vec3 v=textureLod(flow,flip((p-vec2(-.18,1.6)*time)*.23),0.).rgb-.5;
    float water=tide+.095*cos(q*.288)-.09;
    water+=band*h*(1.-.63*crash)-curl*lip*h*(.07+.38*falling)*smoothstep(-.15,.42,q);
    float steep=band*smoothstep(-.88,-.15,b);
    float foam=steep*(.52+.48*crash);
    water+=n.b*.17*rough+v.r*(.029+foam*.26)+v.b*foam*.13;
    water+=rough*(.065*sin(x*1.7+.86*z-3.1*time)+.048*sin(2.83*z-.53*x-4.9*time)+.035*sin(4.3*z+2.*x-6.1*time));
    // A shorter swell crosses the main set obliquely.
    float phase=z*.78+x*.25-2.27*time+.38*sin(.7*x+.43*z-.9*time);
    float crossSwell=.147*sin(phase)+.044*sin(phase*2.-1.4);
    water+=crossSwell*(.54+.46*rough)*(1.-smoothstep(-9.,-2.,z))*(1.-.7*band);
    water+=.14*sin(z*.30-.15*x-1.42*time)*(1.-smoothstep(-29.,-8.,z));
    float depth=line-z;
    float sandY=beach(p);
    float thin=smoothstep(-.04,.52,depth);
    float stream=sin(14.*depth+x*1.47+.66*time+2.6*v.r);
    float swash=sandY+thin*(.024+.013*v.b+.009*n.b+.004*stream+.054*exp(-sq((depth-.21)/.39))+.026*min(max(depth,0.),2.));
    float y=mix(water,swash,wash);
    wave=vec4(q,b,band,foam);
    shore=vec4(depth,smoothstep(3.55,6.53,age)*(1.-smoothstep(6.6,7.26,age)),wash,sandY);
    return vec3(x+side,max(y,sandY),z+dx);
}
