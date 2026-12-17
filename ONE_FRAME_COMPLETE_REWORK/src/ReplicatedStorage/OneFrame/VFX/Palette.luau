-- ONE FRAME | Shared dark-magic visual language. Every effect pulls from here.
-- Obsidian black, abyssal ink, arterial crimson, midnight indigo, cold bone-silver, tarnished gold.
local RGB=Color3.fromRGB
local P={
	Black=RGB(4,3,7), Ink=RGB(12,7,18), Void=RGB(24,10,38),
	Violet=RGB(72,28,128), VioletBright=RGB(122,62,206),
	Crimson=RGB(98,10,24), CrimsonBright=RGB(182,24,46),
	Blue=RGB(16,22,58), BlueBright=RGB(52,76,152),
	Pale=RGB(218,210,236), Gold=RGB(176,132,64),
	Ash=RGB(36,30,44),
	Leaf=RGB(156,78,102), LeafDark=RGB(68,26,40),
}
P.Texture={
	Sparkle="rbxasset://textures/particles/sparkles_main.dds",
	Smoke="rbxasset://textures/particles/smoke_main.dds",
	Fire="rbxasset://textures/particles/fire_main.dds",
}
local NS,NK,CS,CK=NumberSequence.new,NumberSequenceKeypoint.new,ColorSequence.new,ColorSequenceKeypoint.new
P.NS,P.NK,P.CS,P.CK=NS,NK,CS,CK
function P.ramp(...)
	local c={...}
	local k={}
	for i,col in c do k[i]=CK((i-1)/math.max(1,#c-1),col) end
	return CS(k)
end
-- Fade helper: opaque-ish start, fully transparent end.
function P.fade(start,hold)
	return NS({NK(0,start),NK(hold or .5,math.min(1,start+(1-start)*.35)),NK(1,1)})
end
-- Dark-ink fade: holds weight longer before shredding into transparency.
function P.darkFade(start,hold)
	return NS({NK(0,start),NK(hold or .58,math.min(1,start+(1-start)*.22)),NK(.86,math.min(1,start+(1-start)*.68)),NK(1,1)})
end
function P.grow(a,b,c)
	return NS({NK(0,a),NK(.35,b),NK(1,c or 0)})
end
return P
