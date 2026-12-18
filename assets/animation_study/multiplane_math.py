"""Perspective plane mapping and linear-light alpha compositing."""
import math
import numpy as np
from PIL import Image

W,H,PAD,F = 640,360,128,500
def camera(t): return (-.85+1.7*t/4, .06*math.sin(t*1.4), .35*t/4)
def inverse_map(depth,cam):
    x,y,z=cam
    if depth<=z: raise ValueError('Plane must be in front of the camera')
    scale=(depth-z)/depth
    return (scale,0,PAD+W/2-W/2*scale+F*x/depth,
            0,scale,PAD+H/2-H/2*scale+F*y/depth)
def project(im,depth,cam):
    return im.transform((W,H),Image.Transform.AFFINE,inverse_map(depth,cam),Image.Resampling.BICUBIC)
LUT=np.array([v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4 for v in np.arange(256)/255],dtype=np.float32)
def composite(bottom,top):
    a=np.asarray(bottom.convert('RGB')); b=np.asarray(top.convert('RGBA'))
    alpha=b[...,3:4].astype(np.float32)/255
    linear=LUT[a]*(1-alpha)+LUT[b[...,:3]]*alpha
    srgb=np.where(linear<=.0031308,12.92*linear,1.055*np.maximum(linear,0)**(1/2.4)-.055)
    return Image.fromarray(np.rint(np.clip(srgb,0,1)*255).astype('uint8'),'RGB')
