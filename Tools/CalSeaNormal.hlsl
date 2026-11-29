float2 p = WP.xy*.01;
float w = sin(p.x*.53+sin(p.y*.31))*1.9 + cos(p.y*.29+p.x*.25)*1.26 + sin(p.y*.69+p.x*.21)*.48;
float a = cos(p.y*2.8+p.x*.53+w+T*1.4);
float b = cos(p.x*2.11-p.y*1.45+w*.76-T*1.9);
float c = sin(p.x*6.1+p.y*7.5+w*1.4+T*2.5);
float energy = .40 + .35*smoothstep(-.64,.74,sin(p.x*.21-p.y*.18+T*.23)*.7+cos(p.y*.23+p.x*.38)*.4);
return normalize(float3((.048*a-.066*b+.025*c)*energy,(.097*a+.047*b+.018*c)*energy,1.0));
