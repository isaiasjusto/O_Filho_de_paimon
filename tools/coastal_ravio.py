"""Assemble the original four-view Rávio art into distance-driven walk frames."""
from pathlib import Path
import bpy
import numpy as np

root = Path(__file__).resolve().parents[1] / 'art_lab'
image = bpy.data.images.load(str(root / 'source' / 'ravio-direction-concept.png'))
width, height = image.size
pixels = np.empty(width * height * 4, dtype=np.float32)
image.pixels.foreach_get(pixels)
source = pixels.reshape(height, width, 4)[::-1]
sheet = np.zeros((4 * 64, 7 * 48, 4), dtype=np.float32)

for row, (x, y) in enumerate([(0, 0), (width//2, 0), (0, height//2), (width//2, height//2)]):
    panel = source[y:y+height//2, x:x+width//2].copy()
    panel[...,3] = panel[...,3] > .59
    py, px = np.nonzero(panel[...,3])
    panel = panel[py.min():py.max()+1, px.min():px.max()+1]
    h, w = panel.shape[:2]
    scaled_w = round(w*55/h)
    small = panel[np.ix_((np.arange(55)*h/55).astype(int), (np.arange(scaled_w)*w/scaled_w).astype(int))]
    # Motion uses separate upper-body and boot poses. The lowest contact stays fixed.
    middle = scaled_w//2
    left = (48-scaled_w)//2
    lateral = -1 if row == 2 else 1 if row == 3 else 0
    for col, (bob, left_lift, right_lift, span) in enumerate([(0,0,0,0),(0,0,2,2),
            (-1,0,4,0),(0,0,1,-2),(0,2,0,-2),(-1,4,0,0),(0,1,0,2)]):
        frame = sheet[row*64:(row+1)*64, col*48:(col+1)*48]
        frame[5+bob:45+bob, left:left+scaled_w] = small[:40]
        for start, end, lift, shift in [(0,middle,left_lift,-span),(middle,scaled_w,right_lift,span)]:
            piece = small[40:, start:end]
            dest = left+start+shift*(1 if lateral else 0)
            target = frame[45-lift:60-lift, dest:dest+end-start]
            np.copyto(target, piece, where=piece[...,3:] > 0)

result = bpy.data.images.new('Rávio — walk', 7*48, 4*64, alpha=True)
result.pixels.foreach_set(sheet[::-1].copy().ravel())
result.filepath_raw = str(root / 'assets' / 'ravio_coast.png')
result.file_format = 'PNG'
result.save()
