float2 p = WP.xy * .01;
float swell = sin(p.y*.34 - p.x*.21 + sin(p.x*.41 + p.y*.17)*1.6 + T*.52);
float shift = sin(p.x*.75 + p.y*.12 - T*.41) * 1.1 + cos(p.y*.43 - p.x*.31) * 1.7;
float wave = .46*sin(p.y*2.74 + p.x*.51 + shift + T*1.42)
            + .28*sin(p.x*1.68 - p.y*2.2 + shift*.74 - T*1.55);
float shelf = lerp(11.6,22.2,smoothstep(13.5,37.,p.x)) + 1.14*sin(p.x*.22) + .48*sin(p.x*.61);
float edge = (1-smoothstep(.25,2.45,abs((-p.y)-shelf))) * smoothstep(-23.,-13.,p.x) * (1-smoothstep(71.,78.,p.x));
float crest = wave + .16*sin(dot(p,float2(4.6,6.2))+swell*.77-T*2.0);
float foam = edge * smoothstep(.45,.75,crest) * (.62+.36*swell);
float3 base = lerp(float3(.014,.050,.075),float3(.024,.146,.126),saturate(.12+swell*.075+edge*.65+wave*.10));
return lerp(base,float3(.55,.67,.59),foam*.7);
