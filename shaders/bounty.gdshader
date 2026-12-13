shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float time;
uniform vec3 tint:source_color;
void fragment() {
    vec2 p=UV-vec2(.5);
    float r=length(p);
    float theta=atan(p.y,p.x);
    float d=r-.337-.009*sin(3.*theta+time*3.);
    float bands=1.-smoothstep(.007,.018,abs(d));
    float glow=exp(-abs(d)*23.);
    float halo=1.-smoothstep(.26,.485,r);
    float arc=pow(max(0.,cos(theta*3.-time*2.7)),6.);
    ALBEDO=tint*(1.22+arc*2.5)+vec3(.7,.44,.036)*bands;
    ALPHA=clamp(bands*.61+halo*.185+glow*.23+arc*bands*.5,0.,1.);
}
