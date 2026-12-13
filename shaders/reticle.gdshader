shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint:source_color;
uniform float time;
void fragment(){
    vec2 q=UV-.5;
    float r=length(q);
    float phi=atan(q.y,q.x);
    float offset=r-.381;
    float ring=1.-smoothstep(.009,.028,abs(offset));
    float dotted=step(-.35,cos(14.*phi-time*5.));
    float center=1.-smoothstep(.01,.21,r);
    ALBEDO=tint*2.+vec3(.65);
    ALPHA=clamp(ring*dotted*.83+.3*center,0.,1.);
}
