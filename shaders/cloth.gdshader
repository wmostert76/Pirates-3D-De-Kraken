shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D canvas_tex: source_color, hint_default_white,filter_linear_mipmap_anisotropic;
uniform float time;
uniform float banner;
uniform float damage;
uniform float seed;

void vertex(){
    // The top edge stays on the yard. Pennants are pinned at the mast instead.
    float flutter=sin(14.2*UV.x-6.1*time+seed+VERTEX.y)+.41*sin(UV.y*14.+UV.x*21.-8.1*time);
    float belly=sin(UV.y*PI)*sin(UV.x*PI);
    if(banner>.5){
        VERTEX.x+=UV.x*(.195*flutter+.12*sin(2.5*time));
        VERTEX.y+=UV.x*.073*sin(UV.x*13.-4.1*time+seed);
        NORMAL.z+=.19*flutter;
    }else{
        VERTEX.z-=.21*sin(2.1*time+seed+VERTEX.x*.73)*belly;
        VERTEX.z+=.033*flutter*sin(UV.y*PI);
        VERTEX.y+=.028*flutter*sin(UV.x*PI)*UV.y;
        NORMAL.x+=.12*flutter*sin(UV.y*PI);
    }
}
float wear(vec2 uv) {
    vec2 p=uv+vec2(.01*sin(uv.y*107.+seed)+.012*sin(uv.y*42.),.017*cos(uv.x*113.));
    float a=length((p-vec2(.265,.673))*vec2(1.6,1.))+.008;
    float b=length((p-vec2(.796,.287))*vec2(.93,1.))+.036;
    float c=length((p-vec2(.58,.933))*vec2(1.51,1.))-.013;
    return min(a,min(b,c));
}
void fragment(){
    vec3 n=normalize(NORMAL);
    if(!FRONT_FACING)n=-n;
    vec3 c=texture(canvas_tex,UV).rgb*COLOR.rgb;
    if(damage>.0 && banner<.5){
        float g=wear(UV)-damage*.118;
        if(g<0.)discard;
        c*=mix(vec3(.12,.054,.03),vec3(1.),smoothstep(0.,.065,g));
    }
    NORMAL=n;
    ROUGHNESS=.86;
    ALBEDO=c*1.07;
    EMISSION=c*.087;
    BACKLIGHT=vec3(.195,.143,.11);
}
