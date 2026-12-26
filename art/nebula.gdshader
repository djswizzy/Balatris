shader_type canvas_item;
render_mode unshaded;

float grain(vec2 p){
    return fract(52.982 * fract(dot(p,vec2(.06711056,.00583715))));
}
void fragment(){
    vec2 p = floor(UV*vec2(640.,400.))/400.-vec2(.8,.5);
    float t = TIME*.072;
    vec2 q = p;
    for(int i=1; i<=4; i++){
        float f=float(i);
        q+=.24/f*sin(q.yx*(3.*f)+vec2(t,1.1-t)+f);
    }
    float k=sin(9.*q.x+5.*q.y+2.*sin(4.*q.y)+t);
    float ribbons = .5+.5*sin(k*3.+q.y*7.);
    float stars=grain(floor(UV*vec2(640.,400.)));
    float v = floor((.52+.29*k+.19*ribbons+stars*.036)*11.)/11.;
    vec3 haze = mix(vec3(.055,.40,.43),vec3(.41,.16,.40),smoothstep(-.48,.45,p.x+p.y*.4+.12*k));
    vec3 c=mix(vec3(.042,.052,.118),haze,v*v*.84);
    c+=vec3(.015,.02,.04)*stars;
    c*=1.-smoothstep(.48,1.2,length(p))*.58;
    COLOR=vec4(c,1.);
}
