shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A tapered strip along the path actually travelled, with a bright core.
void fragment(){
    float along = UV.x;
    float radial = abs(UV.y*2.-1.);
    float core = 1.-smoothstep(.05,.46,radial);
    float halo = (1.-smoothstep(.05,1.,radial));
    float glow = smoothstep(.0,.69,along);
    vec3 orange = mix(vec3(1.7,.075,.008),vec3(3.2,.51,.035),along);
    ALBEDO = mix(orange,vec3(4.,2.85,.75),core*glow);
    ALPHA = halo * smoothstep(.0,.44,along) * (.66+.34*glow);
}
