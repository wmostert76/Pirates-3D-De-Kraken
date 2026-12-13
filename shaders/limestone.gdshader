shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D flow:repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    axis=abs(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    if(!FRONT_FACING)NORMAL=-NORMAL;
    vec3 w=pow(axis,vec3(4.));
    w/=max(.01,dot(w,vec3(1.)));
    vec3 a=texture(grain,p.zy*.237).rgb*w.x;
    a+=texture(grain,p.xz*.237).rgb*w.y;
    a+=texture(grain,p.xy*.237).rgb*w.z;
    vec2 weather=texture(flow,p.xz*.11+p.y*.039).rg-.5;
    float striation=sin(p.y*8.+.8*p.z+.431*p.x+2.7*weather.x);
    vec3 chalk=COLOR.rgb*(vec3(.79,.91,1.05)+.75*(a-.23)+.142*weather.x+.054*striation);
    float dry=smoothstep(.04,1.03,p.y+.282*weather.g);
    vec3 wet=chalk*vec3(.34,.44,.49);
    ALBEDO=mix(wet,chalk,dry);
    ROUGHNESS=mix(.28,.83,dry);
}
