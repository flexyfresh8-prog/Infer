#!/usr/bin/env python3
"""Plot the world layout (top-down) from Layout.luau data. Usage:
   luau tests/headless/dump_layout.luau > /tmp/layout.json && python3 tools/plot_layout.py /tmp/layout.json docs/world_layout_validation.png
This is a DATA plot for layout validation. It is NOT a render of the game."""
import json,sys,numpy as np,matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
d=json.load(open(sys.argv[1]));out=sys.argv[2]
h=np.array(d['height'])
fig,ax=plt.subplots(figsize=(9,9))
ax.imshow(h,origin='lower',extent=[-256,256,-256,256],cmap='bone',vmin=-4,vmax=120)
def sc(k,**kw):
    a=np.array(d[k])
    if len(a): ax.scatter(a[:,0],a[:,1],**kw)
sc('bamboo',s=5,c='green',label='bamboo');sc('sakura',s=14,c='pink',label='sakura');sc('houses',s=40,c='orange',marker='s',label='houses')
sc('pillars',s=10,c='gray',label='pillars');sc('torii',s=60,c='red',marker='^',label='torii');sc('lanterns',s=6,c='gold',label='lanterns');sc('dummies',s=30,c='cyan',marker='x',label='dummies');sc('anom',s=90,c='violet',marker='*',label='anomalies')
r=np.array(d['river']);ax.plot(r[:,0],r[:,1],c='royalblue',lw=5,alpha=.7,label='river')
for rd in d['roads']:
    rd=np.array(rd);ax.plot(rd[:,0],rd[:,1],c='tan',lw=2)
ax.add_patch(plt.Rectangle((-50,-140),100,162,fill=False,ec='lime',lw=2));ax.text(-45,-135,'existing lab',color='lime')
ax.set_title('LAYOUT VALIDATION MAP (top-down data plot, NOT a game render)');ax.legend(loc='lower right',fontsize=7)
plt.savefig(out,dpi=110,bbox_inches='tight')
