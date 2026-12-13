shader_type sky;
uniform sampler2D sky_map:source_color,repeat_enable,filter_linear_mipmap;
uniform vec3 sun;
uniform float time;
uniform float dusk=0.;
void sky(){
    vec3 d=EYEDIR;
    vec2 uv=vec2(.526+atan(d.x,-d.z)*.159155-time*.00091,asin(clamp(d.y,0.,.9999))*.63662);
    vec3 photo=textureLod(sky_map,vec2(uv.x,1.-max(.0005,uv.y)),.4).rgb;
    float angle=length(d-sun);
    vec3 zenith=mix(vec3(.315,.774,1.18),vec3(.018,.317,.864),smoothstep(.0,.344,d.y));
    vec3 col=mix(zenith,photo,smoothstep(.12,.83,photo.r)*.64);
    col+=vec3(1.,.79,.49)*(.095*exp(-angle*10.)+.27*exp(-angle*50.)+1.4*(1.-smoothstep(.007,.009,angle)));
    if(dusk>.0){
        // Warm cloud bases and a narrow rim where the disk meets the horizon.
        float y=max(.0,d.y);
        vec3 sunset=mix(vec3(1.32,.219,.043),vec3(.476,.082,.177),smoothstep(.0,.152,y));
        sunset=mix(sunset,vec3(.082,.069,.235),smoothstep(.17,.57,y));
        float mist=exp(-angle*5.61);
        float cloud=smoothstep(.26,.9,photo.r);
        vec3 cloud_tint=mix(vec3(.22,.094,.224),vec3(1.12,.256,.128),min(1.,photo.r+.52*mist));
        sunset=mix(sunset,cloud_tint,cloud*.51);
        sunset+=vec3(1.22,.437,.094)*(mist+exp(-angle*13.)*.75);
        sunset+=vec3(9.,6.57,2.26)*(1.-smoothstep(.026,.028,angle));
        col=mix(col,sunset,dusk);
    }
    COLOR=col;
}
