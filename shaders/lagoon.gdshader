shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#include "res://shaders/coast.gdshaderinc"
uniform sampler2D foamTex: repeat_enable,filter_linear_mipmap;
uniform sampler2D sand: repeat_enable,filter_linear_mipmap;
uniform sampler2D grit: repeat_enable,filter_linear_mipmap;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform sampler2D sky_map: repeat_enable,filter_linear_mipmap,source_color;
uniform sampler2D trace: repeat_disable,filter_linear;
uniform float dusk=0.;
uniform vec3 sun=vec3(-.44,.75,.49);
uniform vec4 rings[8];
uniform vec4 head;
uniform vec4 ripples_arms[8];
uniform float bound_warning;
uniform bool mirrors=false;
uniform sampler2D reflection_view:repeat_disable,filter_linear;
uniform mat4 reflection_matrix;
varying vec3 P;
varying vec3 N;
varying vec4 W;
varying vec4 S;
varying float beachZ;
const mat2 rot=mat2(vec2(.825,.565),vec2(-.565,.825));

vec3 lagoon(vec2 p,vec4 bank,out vec4 wave,out vec4 shore){
    // Use Strand's deep-water solution offshore, its collapsing wave profile in
    // the local cross-section of each island and the original swash on sand.
    vec3 point=vec3(p.x,0.,p.y);
    vec4 w=vec4(0.),s=vec4(20.,0.,0.,-4.);
    float k=smoothstep(-16.,-8.8,bank.w);
    if(k<1.){
        vec2 offshore=p*.83-vec2(0.,125.);
        vec3 deep=ocean(offshore,w,s);
        point.y=deep.y*.83;
        point.x+=deep.x-offshore.x;
        w.w=.098*w.z;
    }
    if(k>0.){
        vec4 a,b;
        vec3 near_water=ocean(bank.zw,a,b);
        vec2 side=vec2(-bank.y,bank.x);
        point=mix(point,vec3(p.x,near_water.y,p.y),k);
        point.xz+=k*(side*(near_water.x-bank.z)+bank.xy*(near_water.z-bank.w));
        w=mix(w,a,k);s=mix(s,b,k);
    }
    float d=distance(p,monster.xy);
    if(monster.z>.0 && d<14.){
        point.y+=monster.z*(1.-smoothstep(5.,14.,d))*(-1.13*exp(-sq(d*.205))+.28*sin(d*2.13-time*6.));
    }
    wave=w;shore=s;
    return point;
}
void vertex(){
    vec2 p=VERTEX.xz;
    // Stretch just the edges of the grid to the horizon.
    p+=sign(p)*pow(max(vec2(0.),(abs(p)-74.)/16.),vec2(4.))*370.;
    vec4 bank=nearest_bank(p);
    vec4 a,b;
    P=lagoon(p,bank,a,b);
    W=a;S=b;
    beachZ=bank.w;
    float d=.097;
    vec2 off=vec2(d,0.);
    vec4 bx=bank+vec4(0.,0.,-.93*d,bank.x*d);
    vec4 bz=bank+vec4(0.,0.,-.37*d,bank.y*d);
    vec3 px=lagoon(p+off,bx,a,b);
    vec3 pz=lagoon(p+off.yx,bz,a,b);
    N=normalize(cross(pz-P,px-P));
    VERTEX=P;
}

vec2 contact(vec2 p,vec4 ship,float drive,float afloat,vec2 swirl){
    vec2 q=vessel_frame(p,ship);
    float r=length(q/vec2(2.09,6.41));
    float shadow=(1.-smoothstep(.42,1.63,r))*.61;
    float w=exp(-sq((r-1.0)*5.4))*(.48+.38*drive);
    q+=swirl*.89;
    float bow=abs(q.x)-1.78+.32*q.y;
    float wake=exp(-sq(bow/.51))*(1.-smoothstep(5.,6.5,q.y))*smoothstep(-15.,1.4,q.y);
    return vec2(shadow,w+drive*wake*.62)*afloat;
}
vec3 sky_reflection(vec3 ref){
    vec2 st=vec2(.526+atan(ref.x,-ref.z)*.159155-time*.00091,asin(clamp(ref.y,0.,.9999))*.63662);
    vec3 horizon=textureLod(sky_map,flip(st),2.3).rgb;
    return mix(vec3(.12,.48,.56),horizon,smoothstep(-.21,.29,ref.y));
}
void fragment(){
    vec2 p=P.xz;
    vec3 cameraPosition=CAMERA_POSITION_WORLD;
    float dist=length(P-cameraPosition);
    vec3 I=(P-cameraPosition)/dist;
    float near_zone=1.-smoothstep(48.,108.,dist);
    float depth=S.x,retreat=S.y,wash=S.z;
    float q=W.x,b=W.y,band=W.z,white=W.w;
    vec3 n1=fleck(p*.255), n2=fleck(p*1.03);
    float edge=depth+.23*n1.y+.16*n2.r+.078*fleck(p*3.86).b;
    float sea=mix(1.,smoothstep(-.018,.021,edge),wash);
    vec2 huv=p/span+.5;
    float activeZone=1.-smoothstep(.473,.497,max(abs(huv.x-.5),abs(huv.y-.5)));
    vec4 hist=texture(trace,huv+.00061*n2.xy+.00069*n1.xy)*activeZone;
    float lit=1.;
    vec3 beachCol=vec3(0.);
    if(beachZ>-5.){
        vec3 s=texture(sand,flip(p*.54)).rgb;
        vec3 g=texture(grit,flip(p*.262)).rgb;
        float grains=texture(foamTex,flip(p*1.07)).b-.5;
        vec3 chips=texture(grain,flip(rot*p*.226+.016*n1.xy)).rgb;
        float bed=(chips.r-.39)*.55+(chips.b-.287)*.32;
        float wet=1.-smoothstep(2.77,3.54,beachZ-tide*8.+.42*n1.x-.31*n2.b-.36*sin(p.x*1.44));
        wet=mix(wet,smoothstep(.01,.8,hist.b),activeZone*.53);
        float recently=mix(1.-smoothstep(0.,2.55,-edge),hist.a,activeZone);
        float sheen=wet*smoothstep(.0,.68,recently+.14*n2.r+.23*n1.r);
        vec3 tint=mix(vec3(2.07,2.14,2.),vec3(1.34,1.22,1.1),wet);
        beachCol=(mix(s,g,.37+.37*n1.r)+grains*.155+bed*(.56+.61*n1.g)*(1.-.52*wet))*tint+vec3(.12,.08,.04);
        vec3 bn=normalize(vec3(.045*n1.r+.085*n2.y,1.,-.087+.055*n2.x+.042*grains));
        vec3 ref=reflect(I,bn);
        vec3 glow=sky_reflection(ref);
        float spec=pow(max(0.,dot(ref,sun)),240.);
        beachCol=mix(beachCol,glow,(.24*wet+.78*sheen)*(.39+.75*pow(1.+I.y,2.)));
        beachCol+=vec3(1.,.79,.45)*spec*wet*.5;
        vec3 fizz=texture(foamTex,flip(p*.94+n1.xy*.08)).rgb;
        float remnant=smoothstep(.46,.79,hist.g*.91+fizz.r*.38+.33*fizz.g+.35*n2.z);
        beachCol=mix(beachCol,vec3(.86,.91,.89),remnant*sat(hist.g*4.)*.88);
    }
    beachCol*=mix(vec3(1.),vec3(1.02,.531,.39),dusk);
    vec3 col=beachCol;
    if(sea>.0){
        float drift=time*.91+depth*.45*wash;
        vec2 st=p-vec2(.093*time,drift);
        vec3 small=texture(ripples,flip(rot*st*.38)).rgb-.5;
        vec3 big=texture(ripples,flip(p*.109-vec2(-.017,.142)*time)).rgb-.5;
        vec3 fine=texture(ripples,flip(st*1.22+vec2(.06,.73)*time)).rgb-.5;
        vec2 dn=(.23+.77*sqrt(wind))*(small.xy*.34+big.xy*.52+fine.xy*.22)*mix(1.,.48,wash);
        vec3 n=normalize(N+vec3(dn.x,0.,dn.y));
        if(dot(n,I)>0.)n=-n;
        vec3 ref=reflect(I,n);
        float fr=.027+.86*pow(1.-sat(dot(n,-I)),4.7);
        vec3 horizon=sky_reflection(ref);
        float glow=pow(max(dot(I,sun),0.),4.);
        float scatter=sat((P.y+.02)*.87+band*.18)*near_zone;
        // Turquoise shelf and darker submerged patches below the Strand surface.
        vec3 bed=fleck(p*.018);
        float pool=beachZ+.87*big.b+bed.x*7.+fleck(p*.057).g*2.8;
        float shoal=smoothstep(-29.,-3.1,pool);
        float reef=smoothstep(-.32,.32,bed.b+.21*big.g);
        vec3 body=mix(vec3(.004,.124,.248),vec3(.004,.334,.436),.4*near_zone+.48*reef);
        body=mix(body,vec3(.017,.66,.607),shoal);
        body=mix(body,vec3(.21,.806,.634),smoothstep(-8.,-1.,pool));
        float lines=pow(1.-sat(3.1*abs(small.r+.43*big.g+.21*fine.b)),5.);
        body+=vec3(.064,.12,.096)*(lines+.24*big.r)*shoal;
        body*=.65+.35*n.y;
        float translucence=pow(sat(scatter),1.3)*(.5+.5*glow);
        body+=vec3(.064,.364,.26)*translucence;
        body+=vec3(.095,.12,.08)*glow;
        body=mix(body,beachCol,sat(wash*.71+smoothstep(-2.86,-1.,beachZ)*.17+.08*small.b));
        vec2 ship_contact=contact(p,hull_a,wakes.x,wakes.z,n1.xy)+contact(p,hull_b,wakes.y,wakes.w,n1.xy);
        float turbulence_extra=ship_contact.y+.17*hist.r;
        float shade=ship_contact.x;
        if(monster.z>.0){
            vec2 k=p-monster.xy+n1.xy*.87;
            float radius=length(k);
            float theta=atan(k.y,k.x);
            float spiral=cos(4.*theta-1.27*radius+time*5.+.43*n2.y);
            // A swimming shadow precedes the real skinned arms. There are
            // eight moving silhouettes, fading into the whirlpool on ascent.
            if(monster.w>.0) {
                float reach=8.67+1.49*sin(theta*3.+time*1.6)+.83*cos(theta*5.);
                float t=theta+.19*sin(radius*.91-time*2.)+.23*sin(time+theta*2.);
                float arms=abs(sin(t*4.))*radius*.25;
                float limb=(1.-smoothstep(.0,.69,arms))*(1.-smoothstep(reach-2.6,reach,radius));
                float core=1.-smoothstep(2.31,4.57,length(k*vec2(.91,1.1)));
                float silhouette=sat(limb+core)*monster.z*monster.w;
                body=mix(body,vec3(.008,.025,.096),.92*silhouette);
                turbulence_extra+=silhouette*.11;
            }
            float whirl=smoothstep(-.4,.91,spiral)*smoothstep(2.,6.,radius)*(1.-smoothstep(5.,13.,radius))*(1.-.77*monster.w);
            shade+=monster.z*(.82-.54*monster.w)*(1.-smoothstep(2.,10.,radius+spiral));
            vec2 back=p-head.xz+n1.xy;
            shade+=monster.z*(1.-monster.w)*(1.-smoothstep(1.6,5.2,length(back)));
            turbulence_extra+=monster.z*(.54*whirl+.73*(1.-monster.w)*exp(-sq((length(back)-2.87)*1.32)));
            for(int i=0;i<8;i++){
                vec4 arm=ripples_arms[i];
                float len=length(p-arm.xy+n1.xy*.34);
                turbulence_extra+=arm.z*.79*exp(-sq((len-arm.w)/.59));
                shade+=arm.z*.44*(1.-smoothstep(.31,1.96,len));
            }
        }
        // Circular fronts left behind falling bombs.
        for(int i=0;i<8;i++){
            vec4 r=rings[i];
            if(r.w>0.){
                float a=length(p-r.xy+.37*n1.xy)-r.z;
                turbulence_extra+=r.w*(exp(-sq(a/.41))+.53*exp(-sq((a+1.36)/.56)));
            }
        }
        if(bound_warning>.0){
            float d=length(p);
            float dash=smoothstep(.2,.48,sin(atan(p.y,p.x)*76.));
            body+=bound_warning*vec3(1.06,.53,.06)*dash*exp(-sq((d-34.)/.145));
        }
        body*=1.-min(shade,.87);
        if(dusk>.0){
            vec3 cool=body*vec3(.77,.332,.625)+vec3(.016,.004,.022);
            body=mix(body,cool,dusk);
            float amber=pow(max(0.,dot(ref,sun)),6.);
            vec3 skyline=mix(vec3(.69,.164,.26),vec3(.121,.108,.32),smoothstep(.02,.77,ref.y));
            horizon=mix(horizon,skyline+vec3(1.24,.519,.096)*amber,dusk);
            fr=mix(fr,min(.94,fr*1.45+.063),dusk);
        }
        vec3 water=mix(body,horizon,fr);
        if(mirrors){
            vec4 clip=reflection_matrix*vec4(p.x,0.,p.y,1.);
            vec2 uv=clip.xy/clip.w*vec2(.5,-.5)+.5;
            vec3 perturb=mat3(VIEW_MATRIX)*vec3(n.x,P.y*.46,n.z);
            uv+=perturb.xy*vec2(.052,-.096)+.007*small.xy;
            vec4 mirror=texture(reflection_view,uv);
            float strength=mix(.235,.69,smoothstep(.03,.66,fr))*(1.-wash);
            water=mix(water,mirror.rgb/max(.08,mirror.a),mirror.a*strength);
        }
        float highlight=dot(sun,ref);
        float spec=pow(max(0.,highlight),1600.)*2.7+pow(max(0.,highlight),180.)*.42;
        if(dusk>.0){
            // A path of light elongated along the wind-ruffled facets.
            vec2 along=normalize(sun.xz);
            float align=dot(along,ref.xz);
            float across=dot(vec2(-along.y,along.x),ref.xz);
            float path=smoothstep(.12,.79,align)*exp(-sq(across*6.8)-sq((ref.y-sun.y)*2.56));
            float glitter=pow(max(0.,highlight),46.);
            water+=dusk*(vec3(1.24,.355,.043)*path+vec3(.813,.234,.061)*glitter);
            spec+=dusk*3.2*pow(max(0.,highlight),440.);
        }
        water+=mix(vec3(1.,.896,.65),vec3(1.,.524,.18),dusk)*spec;
        // Turbulent foam from Strand, advected with the breaking front and backwash.
        float front=1.-smoothstep(3.,9.,abs(q));
        vec2 fuv=vec2(p.x-.08*time,mix(p.y,.73*q+.42*p.y-1.08*P.y,front));
        fuv.y=mix(fuv.y,p.y*.46-depth*.65,wash);
        vec3 swirl=fleck(fuv*.286+vec2(time*.061,-time*.092));
        fuv+=.31*swirl.xy+.09*small.xy;
        vec3 foam1=texture(foamTex,flip(fuv*.275)).rgb-.5;
        vec3 foam2=texture(foamTex,flip(rot*fuv*1.04+swirl.xy*.08)).rgb-.5;
        float bubbles=.56*foam1.r+.52*foam1.g+.39*foam2.r+.26*foam2.g+.17*foam2.b;
        // q wraps by a wavelength. Reject interpolated zeroes unless the
        // sampled crest band really is there (prevents a 1px ring on the beach).
        float coherent=smoothstep(.005,.1,band);
        float breaking=smoothstep(-.8,.12,b+.63*swirl.x)*coherent;
        float turbulence=white*.89+breaking*exp(-sq((q+.32)/1.25))*.69;
        float trail=coherent*(1.-smoothstep(.15,1.45,q)) * smoothstep(-7.,-1.,q) * smoothstep(-.35,.27,b);
        float density=.02+.095*near_zone+.55*turbulence+.21*trail;
        density+=.42*hist.r*(1.-band);
        density+=smoothstep(-14.,-3.,beachZ)*.09+.31*swirl.b;
        density+=smoothstep(.65,.97,band)*(.18+.21*big.b);
        float lace=exp(-max(edge,0.)*2.19);
        float layer=.31+.55*lace+.31*swirl.x+.31*swirl.z-.165*retreat;
        layer+=.33*hist.r+.15*hist.g;
        layer+=.09*exp(-sq((edge-.48)/.7))*(1.-retreat);
        float coverage=mix(density,layer,wash)+turbulence_extra;
        float c=coverage+.94*bubbles+.14*foam1.g+.12*foam2.b+.15*foam1.r;
        c+=.16*smoothstep(.52,.92,band)*swirl.x;
        float opacity=smoothstep(.42,.75,c);
        float soft=smoothstep(.20,.75,c);
        vec3 foamColor=mix(vec3(.48,.615,.69),vec3(.99,.984,.925),
            sat(.38+.22*n.y+.19*dot(n,sun)+.39*foam1.g+.44*swirl.y+.08*P.y+.19*foam2.b));
        foamColor+=vec3(.084,.047,.015)*glow+vec3(.13)*sat(coverage-.5);
        foamColor*=1.-.1*sat(.5-foam1.g)*sat(2.-c*1.6);
        foamColor*=mix(vec3(1.),vec3(1.,.567,.59),dusk);
        water=mix(water,foamColor,.21*soft);
        water=mix(water,foamColor,opacity*.96);
        col=mix(col,water,sea);
        NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    }
    ALBEDO=col;
    ROUGHNESS=.29;
}
void light(){
    if(LIGHT_IS_DIRECTIONAL) {
        DIFFUSE_LIGHT+=mix(vec3(.35,.52,.62),vec3(1.),ATTENUATION);
    }else{
        DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*.31;
    }
}
