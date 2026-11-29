"""Build the connected districts as grouped static meshes, using the Beco palette."""
import math
from random import Random


def build(use, box, solid, spar, line, lathe, facade_window, door, mesh):
    rng = Random(1372)
    stone = ("Gneiss_Ash", "Gneiss_Warm", "Gneiss_Cold", "Gneiss_Moss")
    blue = ("Slate_Denim", "Slate_Storm", "Slate_Violet", "Slate_Lichen")
    clay = ("Roof_Russet", "Roof_Oxide", "Roof_Russet", "Slate_Lichen")
    soil = use("SM_CalDistrictTerrain")
    west = use("SM_CalDistrictWest")
    square = use("SM_CalDistrictSquare")
    port = use("SM_CalDistrictPort")
    upper = use("SM_CalDistrictUpper")

    # The east route enters off the existing quay at (14,6) and widens into the civic square.
    # Each district is a solid ground island profile with paved, overlapping approaches.
    coast = [(14,2,10.7),(18,1.0,11.2),(23,1.2,17.0),(28,.4,20.5),
             (35,.0,23.0),(42,1.0,22.0),(48,1.8,20.4),(55,3.0,23.4),
             (61,6.6,22.1),(68,9.1,21.4),(74,11.1,20.5)]
    for (x0, y0, y1), (x1, y2, y3) in zip(coast, coast[1:]):
        outline=[(x0,y0,-.24),(x1,y2,-.24),(x1,y3,-.24),(x0,y1,-.24)]
        solid("Continuous solid land shelf",outline,(0,0,-2.0),"Road_Bed",soil,.025)
        for lo, hi, sign in ((y1,y3,1),(y0,y2,-1)):
            rock=[(x0,lo,-.37),(x1,hi,-.37),
                  (x1,hi+sign*.98,-1.28),(x0,lo+sign*.82,-1.44)]
            solid("Eroded coast ledge",rock,(0,0,-1.19),rng.choice(stone),soil,.074)
    box("Arrival path foundation",(-14.5,3.45,-.46),(14.9,10.0,.53),"Road_Bed",soil,.091)

    def path(name, points, width, owner):
        for start,end in zip(points,points[1:]):
            ax,ay,az=start
            bx,by,bz=end
            distance=math.hypot(bx-ax,by-ay)
            dx,dy=(bx-ax)/distance,(by-ay)/distance
            n=max(1,round(distance/.38))
            rows=max(3,round(width/.46))
            for i in range(n+1):
                t=i/n
                for j in range(rows):
                    cross=(j-(rows-1)*.5)*.465
                    step=(.09 if j%2 else 0.)+rng.uniform(-.024,.024)
                    p=(ax+(bx-ax)*t+dx*step-dy*cross,
                       ay+(by-ay)*t+dy*step+dx*cross,
                       az+(bz-az)*t+rng.uniform(-.018,.018))
                    box(name,p,(distance/n*.98,.454,.115),rng.choice(stone),owner,.049,math.atan2(dy,dx))

    path("Old arrival setts",[(-20.8,2.01,-.14),(-16.4,3.18,-.11),(-12.2,4.20,-.10),(-7.2,4.76,-.045)],3.6,soil)
    path("Trade street setts",[(14.3,6.45,-.12),(18,5.76,-.10),(22.2,5.39,-.04),(29.3,8.55,.0),
                               (35.2,9.10,.0),(41.0,8.45,.0),(47.8,9.35,.0),(55.4,11.9,.0),
                               (61.0,14.20,.0),(68.2,15.6,.0),(72.1,15.6,.0)],4.12,soil)
    path("Upper residential lane",[(34.1,9.3,.0),(37.5,12.4,.0),(42.0,14.2,.0),(47.5,13.9,.0),
                                     (53.8,12.2,.0)],3.04,soil)
    path("Port approach",[(26.8,7.5,.0),(27.4,11.8,-.01),(29.7,15.8,-.02),(32.2,19.2,-.05)],3.3,soil)
    for i in range(19):
        for j in range(16):
            x=28.15+i*.49+(j%2)*.22
            y=7.60+j*.43
            if (x-32.4)**2/24+(y-11.12)**2/16 < 1.13:
                box("Square pavement",(x,y,-.015+rng.uniform(-.018,.018)),(.474,.413,.11),
                    rng.choice(stone),soil,.04,rng.uniform(-.055,.055))

    # All parts are authored in meters with floor-level and window sizes set by the same character scale.
    def house(owner, name, family, x, y, w, d, h, turn=1):
        yface=y+turn*d*.5
        roof=clay if family in ("Trader","Manor","Depot") else blue
        base="Gneiss_Warm" if family in ("Humble","Depot") else ("Lime_Damp" if family=="Fisher" else "Lime")
        rise=min(2.,w*.41+(family=="Manor")*.28) if family!="Depot" else 1.02
        peak=x+w*.085 if family=="Fisher" else x
        eaves=h+.15
        box(name+" foundation",(x,y,-.35),(w+.42,d+.45,.80),"Gneiss_Cold",owner,.078)
        box(name+" deep facade",(x,y,h*.5),(w,d,h),base,owner,.055)
        for end in (-1,1):
            yy=y+end*d*.5
            solid(name+" framed gable",[(x-w*.5,yy,h-.08),(x+w*.5,yy,h-.08),(peak,yy,eaves+rise)],
                  (0,-end*.16,0),base,owner,.029)
            for side in (-1,1):
                spar("Gable rafter",(x+side*(w*.5+.17),yy+end*.17,eaves-.02),(peak,yy+end*.17,eaves+rise+.10),
                     .15,.18,"Oak",owner)
                for z in (.23,.51,.78):
                    box("Quoin",(x+side*(w*.5-.08),yy+end*.056,z),(.32,.35,.245),rng.choice(stone),owner,.046)
        for side in (-1,1):
            for row in range(9):
                u0=row/9
                u1=min(1.0,(row+1.35)/9)
                edge=x+side*(w*.5+.24)
                xa=peak+(edge-peak)*u0
                xb=peak+(edge-peak)*u1
                za=eaves+rise*(1-u0)
                zb=eaves+rise*(1-u1)
                cuts=max(6,round(d/.47))
                for col in range(cuts):
                    yy=y-d*.5-.24+(d+.49)*(col+.27*(row%2))/cuts
                    ye=yy+(d+.49)/cuts*.978
                    solid("Lapped ceramic or slate shingle",[(xa,yy,za),(xa,ye,za),(xb,ye,zb),(xb,yy,zb)],
                          (0,0,-.07),rng.choice(roof),owner,.012)
            spar("Eaves timber",(x+side*(w*.5+.18),y-d*.53,eaves-.075),
                 (x+side*(w*.5+.18),y+d*.54,eaves-.075),.17,.20,"Oak",owner)
            if family != "Depot":
                for ty in (y-d*.38,y+d*.38):
                    spar("Frame sill post",(x+side*(w*.5+.03),ty,.05),(x+side*(w*.5+.03),ty,h),.135,.18,"Oak",owner)
        spar("Ridge",(peak,y-d*.57,eaves+rise+.03),(peak,y+d*.57,eaves+rise+.03),.21,.21,roof[0],owner)
        if family in ("Humble","Trader","Manor","Fisher"):
            cx,cy=x+w*.27,y-d*.26
            for k in range(5):
                box("Coursed chimney",(cx,cy,eaves+rise*.48+k*.21),(.42,.47,.204),rng.choice(stone),owner,.031)
            box("Chimney coping",(cx,cy,eaves+rise*.48+1.05),(.56,.63,.15),"Gneiss_Warm",owner,.039)
        door_width=1.57 if family=="Depot" else 1.03
        door(owner,x,yface,.04,door_width,1.79,turn)
        box("Entry slab",(x,yface+turn*.27,-.011),(door_width+.33,.44,.16),"Gneiss_Warm",owner,.041)
        for side in (-1,1):
            if family!="Depot":
                facade_window(owner,x+side*w*.31,yface,h*.47,.56,.69,turn)
            else:
                box("Vent frame",(x+side*w*.32,yface+turn*.058,h*.72),(.36,.13,.43),"Oak",owner)
            if family in ("Trader","Manor"):
                facade_window(owner,x+side*w*.27,yface,h*.76,.72,.97,turn)
                for k in range(4):
                    box("Carved shutter slats",(x+side*w*.27+(k-1.5)*.084,yface+turn*.24,h*.76),(.069,.032,.40),"Roof_Oxide",owner,.007)
        if family=="Manor":
            box("Cantilevered balcony",(x,yface+turn*.43,h*.60),(w*.69,.92,.17),"Oak_Worn",owner)
            for i in range(8):
                xx=x-w*.30+i*w*.60/7
                spar("Balcony spindle",(xx,yface+turn*.87,h*.60),(xx,yface+turn*.87,h*.60+.57),.06,.07,"Oak",owner)
            spar("Balcony handrail",(x-w*.33,yface+turn*.87,h*.60+.59),(x+w*.33,yface+turn*.87,h*.60+.59),.10,.13,"Oak_Worn",owner)
        elif family in ("Trader","Fisher"):
            for q in range(8):
                u=x-door_width*.69+q*door_width*.20
                solid("Striped awning panel",[(u,yface,2.30),(u+.198*door_width,yface,2.30),
                      (u+.198*door_width,yface+turn*.66,2.07),(u,yface+turn*.66,2.07)],
                      (0,0,-.033),"Cloth_Indigo" if q%2 else "Cloth_Linen",owner,.014)

    specs=[
        (west,"Rosa","Fisher",-18.5,-.50,3.4,3.1,2.72,1),(west,"Baltas","Humble",-14.3,-.65,3.72,3.2,2.65,1),
        (west,"Vigia da estrada","Trader",-10.1,-1.25,3.6,3.32,3.50,1),(west,"Pescadores do caminho","Fisher",-18.2,7.82,3.67,2.81,2.72,-1),
        (square,"Casa da farinha","Trader",21.4,2.95,3.66,2.7,3.64,1),
        (square,"Casa da viúva","Humble",25.56,3.19,3.12,2.68,2.92,1),
        (square,"Pão de Dália","Trader",29.7,3.15,3.54,2.9,3.44,1),
        (square,"Casa das Marés","Manor",34.42,3.25,4.57,3.46,4.36,1),
        (square,"Cordoaria","Fisher",24.54,10.94,3.40,2.7,2.76,1),
        (square,"Escriba","Trader",36.31,15.48,3.25,3.24,3.68,-1),
        (port,"Depósito da boia","Depot",33.20,21.41,4.28,2.74,2.81,-1),
        (port,"Depósito do cais","Depot",38.10,20.13,4.25,2.73,2.84,-1),
        (port,"Casa de redes velhas","Fisher",26.4,16.65,3.44,3.0,2.47,1),
        (port,"Guarda das embarcações","Fisher",38.21,17.01,3.16,2.92,2.73,-1),
        (upper,"Quintal de louro","Humble",39.28,4.0,3.46,2.72,2.78,1),
        (upper,"Sobrado da tintureira","Trader",43.62,4.46,3.91,3.15,3.74,1),
        (upper,"Casa do guarda","Humble",48.22,4.82,3.66,3.06,2.91,1),
        (upper,"Pátio das ervas","Fisher",43.22,17.31,3.41,2.94,2.70,-1),
        (upper,"Janela dos Peregrinos","Manor",48.18,17.81,4.18,2.84,3.79,-1),
        (upper,"Residência das velas","Humble",53.95,7.92,3.57,3.02,2.81,1),
        (upper,"Casa das mangueiras","Fisher",62.86,10.05,3.25,2.91,2.73,1),
        (upper,"Casa do caminho","Humble",67.08,19.18,3.45,2.71,2.64,-1)]
    for entry in specs:
        house(*entry)

    # Harbor decking, railings, tide marks, boats and storage.
    for x in (30.1,35.87):
        for j in range(18):
            yy=20.8+j*.41
            box("Dock board",(x,yy,-.09),(3.67,.396,.17),"Oak_Worn" if j%4==0 else "Oak",port,.026)
        for s in (-1,1):
            for j in range(6):
                yy=21.42+j*1.18
                xx=x+s*1.70
                spar("Tidal pier post",(xx,yy,-2.40),(xx,yy,.60),.23,.24,"Oak",port)
                lathe("Post lashing",(xx,yy,.37),[(0,.169),(.085,.169),(.09,.142)],"Rope_Hemp",port,11)
    for x,y in ((31.8,25.18),(34.36,26.20),(40.28,23.57)):
        outline=[(x+math.cos(i*math.tau/14)*.66,
                  y+1.74*math.sin(i*math.tau/14),-1.75) for i in range(14)]
        solid("Keel and clinker strakes",outline,(0,0,-.37),"Oak",port,.066)
        line("Boat rail",outline+[outline[0]],.088,"Oak_Worn",port)
        for dy in (-.70,0.,.67):
            box("Boat bench",(x,y+dy,-1.64),(1.01,.23,.087),"Oak_Worn",port,.019)
    for i in range(11):
        x=30.10+(i%5)*.54
        y=18.34+(i//5)*.58
        lathe("Coopered herring cask",(x,y,.025),[(0,.22),(.11,.24),(.40,.29),(.68,.25),(.72,.22)],"Oak",port,14)
        for z in (.13,.58):
            lathe("Forged cask hoops",(x,y,z),[(0,.274),(.065,.274)],"Salt_Iron",port,14)
    for h in range(7):
        line("Drying net weft",[(26.58+i*.14,18.31,1.77-h*.13-.27*math.sin(i*math.pi/14))
                               for i in range(15)],.013,"Rope_Hemp",port)
    for i in range(15):
        line("Drying net warp",[(26.58+i*.14,18.31,1.77-h*.13-.27*math.sin(i*math.pi/14))
                               for h in range(7)],.012,"Rope_Hemp",port)

    # The well, covered stalls and small devotional building anchor the walk.
    for j in range(4):
        for i in range(17):
            a=(i+j%2*.52)*math.tau/17
            box("Well voussoir",(32.63+.86*math.cos(a),12.4+.86*math.sin(a),.11+j*.225),
                (.33,.39,.228),rng.choice(stone),square,.05,a)
    lathe("Still well water",(32.63,12.4,.21),[(0,.66),(.015,.67)],"Glass_Sea",square)
    for x in (31.77,33.49):
        spar("Well oak standard",(x,12.4,.05),(x,12.4,2.25),.15,.18,"Oak",square)
    spar("Well winding bar",(31.72,12.4,1.87),(33.53,12.4,1.87),.13,.13,"Oak_Worn",square)
    line("Bucket rope",[(32.62,12.4,1.89),(32.62,12.4,.92)],.020,"Rope_Hemp",square)
    for x,y in ((29.46,12.91),(34.87,12.94),(27.75,10.82)):
        for dx in (-.81,.81):
            for dy in (-.51,.51):
                spar("Stall upright",(x+dx,y+dy,0),(x+dx,y+dy,2.02+dy*.35),.095,.12,"Oak",square)
        box("Market counter",(x,y,.85),(1.73,.76,.13),"Oak_Worn",square)
        for i in range(8):
            a=x-.90+i*.227
            solid("Stall canvas panel",[(a,y-.64,1.80),(a+.221,y-.64,1.80),
                  (a+.221,y+.64,2.25),(a,y+.64,2.25)],(0,0,-.035),
                  "Cloth_Linen" if i%2 else "Banner_Red",square,.017)
        for i in range(4):
            lathe("Market crock or fruit basket",(x-.59+i*.37,y,.92),[(0,.09),(.10,.143),(.15,.128)],
                  "Ceramic_Green" if i%2 else "Rope_Hemp",square,13)
    house(upper,"Capela dos Sete","Manor",55.08,19.30,5.11,4.10,4.90,-1)
    box("Bell tower ashlar",(56.51,20.41,4.38),(1.56,1.54,8.42),"Gneiss_Warm",upper,.09)
    for k in range(3):
        box("Bell tower cornice",(56.51,20.41,6.17+k*.66),(1.85,1.78,.151),"Gneiss_Cold",upper,.039)
    lathe("Steep bronze bell tower spire",(56.51,20.41,8.49),[(0,1.12),(.19,.97),(1.92,.065),(2.16,0)],
          "Slate_Storm",upper,8)
    for k in range(7):
        a=k*math.tau/7
        x=55.08+.57*math.cos(a)
        z=3.31+.57*math.sin(a)
        spar("Seven-point original emblem",(55.08,17.11,3.31),(x,17.11,z),.057,.07,"Brass",upper)
    for side in (-1,1):
        x=55.08+side*1.96
        lathe("Stone votive plinth",(x,16.69,-.03),[(0,.32),(.15,.32),(.53,.22),(.59,.29)],"Gneiss_Warm",upper,8)
        for i in range(3):
            xx=x+(i-1)*.13
            lathe("Chapel votive candle",(xx,16.67,.55),[(0,.040),(.19+(i%2)*.07,.032)],"Salt_Grain",upper,7)
            lathe("Chapel votive flame",(xx,16.67,.76+(i%2)*.07),[(0,.010),(.045,.023),(.074,0)],"Lantern_Glow",upper,7)
    for i in range(6):
        box("Shallow chapel entry stair",(55.08,16.38+i*.17,-.045+i*.065),(2.73,.23,.14+i*.11),
            stone[i%3],upper,.032)
    for x,y in ((-19.9,-.06),(-15.8,6.16),(21.1,11.58),(37.6,12.62),(47.5,15.45),(57.5,15.12),(64.2,17.8),(69.7,12.5)):
        for row in range(2):
            for i in range(6):
                box("Low garden wall",(x+(i-2)*.46,y,.13+row*.21),(.444,.40,.208),rng.choice(stone),soil,.042)
        for k in range(7):
            ax=x+(k-2.75)*.32
            lon=y+.25+rng.uniform(0,.42)
            ht=rng.uniform(.19,.59)
            spar("Salt-resistant garden stem",(ax,lon,-.22),(ax,lon,ht),.023,.019,"Leaf_Deep",soil)
            lathe("Leaf crown",(ax,lon,ht-.23),[(0,.031),(.11,.22),(.27,.135),(.33,0)],
                  ("Leaf_Deep","Leaf_Fern","Leaf_Tips")[k%3],soil,7)
    for k,(x,y) in enumerate([(-21.1,5.5),(24.8,13.6),(36.9,6.0),(45.1,16.0),(52.1,5.1),(60.3,18.4),(65.1,21.2),(69.95,11.6),(72.4,19.1),(73.4,14.5)]):
        h=2.8+rng.random()*1.6
        spar("Coastal pollard trunk",(x,y,-.34),(x-.17,y+.12,h),.29,.24,"Oak",soil)
        for j in range(7):
            a=j*2.399
            r=.42+rng.random()*.99
            xx,yy=x+math.cos(a)*r,y+math.sin(a)*r
            z=h+rng.uniform(-.45,.38)
            spar("Forked living branch",(x-.14,y,h*.64),(xx,yy,z),.115,.096,"Oak_Worn",soil)
            clusters = {key:([],[]) for key in ("Leaf_Deep","Leaf_Fern","Leaf_Tips")}
            for n in range(163):
                a=rng.uniform(0,math.tau)
                r=math.sqrt(rng.random())*(.86+.12*math.sin(n))
                cx=xx+math.cos(a)*r
                cy=yy+math.sin(a)*r*.91
                cz=z+rng.uniform(-.30,.42)*(1-r*.53)
                axis=rng.uniform(0,math.tau)
                dx,dy=math.cos(axis),math.sin(axis)
                length=rng.uniform(.105,.25)
                width=length*.60
                color=("Leaf_Deep","Leaf_Fern","Leaf_Tips")[(k+j+n//18)%3]
                pts, faces=clusters[color]
                idx=len(pts)
                pts.extend(((cx-dx*length,cy-dy*length,cz),
                     (cx-dy*width,cy+dx*width,cz+.038),(cx+dx*length,cy+dy*length,cz-.03),
                     (cx+dy*width,cy-dx*width,cz+.025),(cx,cy,cz+.074)))
                faces.extend(tuple(idx+i for i in face) for face in ((0,1,4),(1,2,4),(2,3,4),(3,0,4)))
            for color,(pts,faces) in clusters.items():
                mesh("Leaf clusters",pts,faces,color,soil)
    for x0,y0,x1,y1 in [(43.0,16.0,45.0,15.25),(47.8,16.0,50.1,16.4)]:
        line("Residential clothes line",[(x0+(x1-x0)*i/21,y0+(y1-y0)*i/21,2.16-.18*math.sin(i*math.pi/21))
                                        for i in range(22)],.020,"Rope_Hemp",upper)
        for i in (3,8,14):
            t=i/21
            xx,yy = x0+(x1-x0)*t,y0+(y1-y0)*t
            z=2.16-.18*math.sin(t*math.pi)
            solid("Drying linen",[(xx,yy,z),(xx+.26,yy-.06,z),(xx+.28,yy-.01,z-.49),
                                  (xx+.02,yy+.07,z-.44)],(0,.021,0),
                  "Cloth_Linen" if i!=8 else "Banner_Red",upper,.009)
    gull=use("SM_CalGull")
    solid("Pale sea bird",
          ((-.29,0,0),(-.12,.26,.055),(.18,.18,.08),(.36,0,.021),(.10,-.116,-.01),(-.19,-.10,0)),
          (0,0,-.035),"Salt_Grain",gull,.028)
    for side in (-1,1):
        solid("Dark wing tips",
              ((-.12,side*.13,.043),(.10,side*.21,.087),(.018,side*.83,.16),(-.24,side*.66,.105)),
              (0,0,-.023),"Gneiss_Cold",gull,.016)
    print(f"CAL_PHASE3_BUILDINGS {len(specs)+1}")
