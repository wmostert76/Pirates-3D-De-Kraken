shader_type sky;
uniform sampler2D sky_map:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 sun;
uniform float time;
void sky(){
    vec3 d=EYEDIR;
    vec2 uv=vec2(.526+atan(d.x,-d.z)*.159155-time*.00091,asin(clamp(d.y,0.,.9999))*.63662);
    vec3 photo=textureLod(sky_map,vec2(uv.x,1.-max(.0005,uv.y)),.4).rgb;
    float angle=length(d-sun);
    vec3 zenith=mix(vec3(.315,.774,1.18),vec3(.018,.317,.864),smoothstep(.0,.344,d.y));
    vec3 col=mix(zenith,photo,smoothstep(.12,.83,photo.r)*.64);
    col+=vec3(1.,.79,.49)*(.095*exp(-angle*10.)+.27*exp(-angle*50.)+1.4*(1.-smoothstep(.007,.009,angle)));
    COLOR=col;
}
