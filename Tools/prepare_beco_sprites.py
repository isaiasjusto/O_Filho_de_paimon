"""Normalize foot pivots, then emit Paper2D-compatible image and sprite data."""
from pathlib import Path
import json

import bpy
import numpy as np

ART = Path(__file__).resolve().parents[1] / "Art/Beco/Characters"
CELL = 96
FEET = 89
HEIGHT = 77

def prepare(stem, rows):
    source = bpy.data.images.load(str(ART/(stem+"_Original.png")), check_existing=False)
    w,h = source.size
    values = np.empty(w*h*4, dtype=np.float32)
    source.pixels.foreach_get(values)
    values = values.reshape(h,w,4)[::-1]
    canvas = np.zeros((4*CELL,4*CELL,4), dtype=np.float32)
    frames = {}
    for row,name in enumerate(rows):
        for col in range(4):
            sample = values[row*h//4:(row+1)*h//4,col*w//4:(col+1)*w//4]
            mask = sample[:,:,3] > .42
            ys,xs = np.where(mask)
            if len(xs)<150 or mask.mean()>.71:
                raise RuntimeError(f"{stem} invalid alpha silhouette in {name} frame {col}")
            x0,x1,y0,y1 = xs.min(),xs.max()+1,ys.min(),ys.max()+1
            view = sample[y0:y1,x0:x1]
            nh = HEIGHT
            nw = round((x1-x0)*nh/(y1-y0))
            if nw >= CELL-4:
                raise RuntimeError(f"{stem}: character exceeds cell {name} {col}")
            xidx = np.minimum(np.int32((np.arange(nw)+.5)*view.shape[1]/nw), view.shape[1]-1)
            yidx = np.minimum(np.int32((np.arange(nh)+.5)*view.shape[0]/nh), view.shape[0]-1)
            result = view[np.ix_(yidx,xidx)].copy()
            result[:,:,3] = (result[:,:,3]>.50)
            left = col*CELL+(CELL-nw)//2
            foot = row*CELL+FEET+(-2 if col==2 else 0)
            canvas[foot-nh:foot,left:left+nw] = result
            frames[f"S_{name}_{col}"] = {
                "frame":dict(x=col*CELL,y=row*CELL,w=CELL,h=CELL),
                "rotated":False,"trimmed":False,"pivot":dict(x=.5,y=FEET/CELL)
            }
    out = bpy.data.images.new(stem, 4*CELL,4*CELL,alpha=True)
    out.pixels.foreach_set(np.ascontiguousarray(canvas[::-1]).ravel())
    out.update()
    out.filepath_raw = str(ART/(stem+".png"))
    out.file_format = "PNG"
    out.save()
    (ART/(stem+".paper2dsprites")).write_text(json.dumps({
        "frames":frames,"meta":dict(app="Beco da Cal",version="1.0",
        image=stem+".png",format="RGBA8888",size=dict(w=4*CELL,h=4*CELL),scale="1")
    },indent=2)+"\n", encoding="utf-8")
    print(f"CAL_SPRITES_READY {stem} {len(frames)}")

prepare("Ravio", ("Ravio_South","Ravio_North","Ravio_East","Ravio_West"))
prepare("Moradores", ("Ivo","Lento","Vanda","Nara"))
