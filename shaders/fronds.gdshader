shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform float time;
varying vec3 world_p;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float wind_wave=sin(1.43*time+.83*p.x+.47*p.z);
    float breeze=sin(2.61*time+.37*p.x-.72*p.z);
    float flex=.21+.79*smoothstep(1.5,8.,VERTEX.y);
    VERTEX.xz+=flex*vec2(.115*wind_wave+.08*breeze,-.066*wind_wave);
    VERTEX.y+=flex*.086*cos(2.7*time+p.x+p.z);
    world_p=p;
}
void fragment(){
    if(!FRONT_FACING)NORMAL=-NORMAL;
    float grain=.946+.055*sin(world_p.x*12.+world_p.y*8.46+world_p.z*8.23);
    float light=smoothstep(.72,8.,world_p.y);
    ALBEDO=COLOR.rgb*mix(vec3(.77,.76,.58),vec3(1.39,1.15,.84),light)*grain;
    BACKLIGHT=vec3(.39,.451,.14);
    ROUGHNESS=.673;
}
