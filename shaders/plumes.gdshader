shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D flow: repeat_enable, filter_linear_mipmap;
uniform sampler2D depths :hint_depth_texture,filter_nearest,repeat_disable;
varying vec4 data;
void vertex(){
    data=INSTANCE_CUSTOM;
    vec2 scale_xy=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
    float a=data.y;
    VERTEX.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy*scale_xy);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
    vec2 uv=UV-.5;
    float age=data.x;
    float kind=data.z;
    float dst=dot(uv,uv)*4.;
    float radial=1.-dst;
    float alpha=0.;
    vec3 col=COLOR.rgb;
    if(kind>3.5){
        float tumble=abs(cos(age*17.+data.w*37.));
        alpha=(1.-smoothstep(.38,.47,abs(uv.y)))*(1.-smoothstep(.34,.48,abs(uv.x)/(.15+.85*tumble)))*(1.-smoothstep(.65,1.,age));
    }else if(kind<.5){
        // Lit embers and elongated spray
        alpha=clamp(radial*1.41,0.,1.)*(1.-age*age);
    }else if(kind<1.5){
        // Lens of light at the heart of a flash
        alpha=exp(-dst*4.4)*max(0.,radial)*(1.-age);
    }else{
        vec2 st=uv*.197+data.w+vec2(.0,age*.074);
        vec3 n=texture(flow,st).rgb-.5;
        vec3 d=texture(flow,st*3.1+n.xy*.041).rgb-.5;
        float vapor=radial+n.x*.52+n.g*.21+d.x*.29-.32;
        float screen_depth=textureLod(depths,SCREEN_UV,0.).x;
        vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,screen_depth,1.);
        float soft=clamp((VERTEX.z-back.z/back.w)*1.6,0.,1.);
        if(kind<2.5){
            // Steam or soot
            alpha=smoothstep(-.075,.587,vapor)*(1.-smoothstep(.24,1.,age))*soft;
            col*=.89-.46*uv.y+n.b*.36+d.g*.25;
        }else{
            // A hot core with an irregular, cooling edge
            float blaze=clamp(vapor+.47-age*1.085,0.,1.);
            col=mix(vec3(.66,.035,.003),vec3(3.71,.56,.018),smoothstep(.0,.56,blaze));
            col=mix(col,vec3(6.,4.25,.78),smoothstep(.49,1.,blaze));
            alpha=smoothstep(.04,.44,blaze)*soft;
        }
    }
    ALBEDO=col;
    ALPHA=clamp(alpha*COLOR.a,0.,1.);
}
