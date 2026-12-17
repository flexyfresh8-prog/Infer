-- ONE FRAME | Dark-style slash identities. Pure data: colours are {r,g,b} so this table is testable headless.
-- Layers (all follow the REAL blade via Trails; nothing is spawned at a guessed position):
--   core   razor-thin bone-silver / blood-glint cutting edge
--   aura   darker crimson/abyssal veil wrapping the arc (restrained light emission)
--   smoke  wide obsidian-ink wake (zero emission, heavy opacity, long decay)
--   echo   haunting bruise-violet/arterial after-ribbon that outlives the cut
-- from/to are fractions of the blade (0 = base, 1 = tip; >1 extends past the tip).
local S={}
local function layer(from,to,life,width,c0,c1,tr0,emit,tex)
	return {from=from,to=to,life=life,width=width,c0=c0,c1=c1,t0=tr0,emit=emit,tex=tex}
end
local PALE,VIOLET,VB,CRIM,CRIMB,VOID,INK,BLACK,GOLD=
	{218,210,236},{72,28,128},{122,62,206},{98,10,24},{182,24,46},{24,10,38},{12,7,18},{4,3,7},{176,132,64}
S.Profiles={
	FastHorizontal={
		core=layer(.68,1.02,.10,.82,PALE,VB,.04,.85),
		aura=layer(.24,1.16,.17,1.15,VIOLET,VOID,.34,.35),
		smoke=layer(-.04,1.28,.28,1.45,INK,BLACK,.48,.0,"smoke"),
		echo=layer(.46,1.04,.42,.95,VOID,BLACK,.56,.18),
		sparks=24,wisps=6,smokeRate=26,
		impact={flash=.42,ring=1.6,shards=8,dark=7,color=CRIMB},kick=.35,sound="SlashLight"},
	ComboMulti={
		core=layer(.64,1.02,.11,.88,PALE,CRIMB,.02,.92),
		aura=layer(.18,1.18,.19,1.35,CRIM,VOID,.30,.42),
		smoke=layer(-.06,1.32,.32,1.65,INK,BLACK,.44,0,"smoke"),
		echo=layer(.38,1.08,.50,1.15,CRIM,BLACK,.48,.22),
		sparks=30,wisps=8,smokeRate=34,
		impact={flash=.50,ring=1.9,shards=10,dark=9,color=CRIMB},kick=.42,sound="SlashLight"},
	Diagonal={
		core=layer(.60,1.03,.13,.96,PALE,VB,.02,.95),
		aura=layer(.12,1.22,.22,1.6,VIOLET,CRIM,.28,.45),
		smoke=layer(-.08,1.38,.36,1.95,INK,BLACK,.40,0,"smoke"),
		echo=layer(.32,1.10,.56,1.35,VIOLET,BLACK,.46,.24),
		sparks=34,wisps=10,smokeRate=40,
		impact={flash=.58,ring=2.2,shards=12,dark=10,color=VB},kick=.5,sound="SlashMid"},
	HeavyVertical={
		core=layer(.52,1.05,.19,1.45,PALE,CRIMB,.0,.98),
		aura=layer(.06,1.30,.30,2.6,CRIM,VOID,.22,.50),
		smoke=layer(-.16,1.50,.52,3.1,BLACK,BLACK,.34,0,"smoke"),
		echo=layer(.26,1.14,.74,2.1,CRIM,BLACK,.40,.28),
		sparks=48,wisps=14,smokeRate=62,
		impact={flash=.82,ring=3.4,shards=16,dark=16,color=CRIMB,ground=true},kick=.9,sound="SlashHeavy"},
	Charged={
		core=layer(.46,1.06,.23,1.72,PALE,GOLD,.0,1),
		aura=layer(.02,1.36,.36,3.2,VB,CRIM,.20,.58),
		smoke=layer(-.20,1.58,.60,3.6,VOID,BLACK,.32,0,"smoke"),
		echo=layer(.22,1.18,.86,2.5,VIOLET,BLACK,.36,.32),
		sparks=66,wisps=18,smokeRate=78,
		impact={flash=1.0,ring=4.2,shards=22,dark=22,color=VB,ground=true},kick=1.1,sound="SlashHeavy"},
	Finisher={
		core=layer(.42,1.08,.25,1.95,PALE,CRIMB,.0,1),
		aura=layer(-.04,1.42,.40,3.5,CRIMB,VOID,.18,.62),
		smoke=layer(-.24,1.66,.68,4.1,BLACK,BLACK,.28,0,"smoke"),
		echo=layer(.18,1.24,.96,2.9,CRIM,BLACK,.34,.35),
		sparks=82,wisps=24,smokeRate=92,
		impact={flash=1.15,ring=4.8,shards=28,dark=26,color=CRIMB,ground=true},kick=1.35,sound="SlashFinisher"},
	Aerial={
		core=layer(.62,1.02,.12,.86,PALE,VB,.03,.90),
		aura=layer(.18,1.18,.21,1.35,VIOLET,VOID,.34,.38),
		smoke=layer(-.04,1.26,.32,1.55,INK,BLACK,.48,0,"smoke"),
		echo=layer(.42,1.06,.48,1.1,VIOLET,BLACK,.52,.20),
		sparks=28,wisps=12,smokeRate=28,
		impact={flash=.48,ring=1.9,shards=9,dark=8,color=VB},kick=.4,sound="SlashLight"},
	Thrust={
		core=layer(.80,1.14,.09,.48,PALE,VB,.0,.95),
		aura=layer(.48,1.28,.15,.85,VIOLET,VOID,.38,.36),
		smoke=layer(.18,1.40,.25,1.05,INK,BLACK,.52,0,"smoke"),
		echo=layer(.58,1.18,.36,.72,VOID,BLACK,.56,.16),
		sparks=22,wisps=5,smokeRate=20,
		impact={flash=.40,ring=1.35,shards=9,dark=6,color=PALE},kick=.38,sound="SlashLight"},
	Plunge={
		core=layer(.50,1.06,.16,1.55,PALE,VB,.0,.98),
		aura=layer(.04,1.32,.28,2.7,VB,CRIM,.20,.55),
		smoke=layer(-.18,1.52,.50,3.2,BLACK,BLACK,.32,0,"smoke"),
		echo=layer(.24,1.16,.78,2.2,VIOLET,BLACK,.38,.30),
		sparks=52,wisps=16,smokeRate=66,
		impact={flash=.9,ring=3.8,shards=18,dark=18,color=VB,ground=true},kick=1.0,sound="SlashHeavy"},

}
-- Ground impact is an event, not a blade ribbon. radius in studs.
S.Ground={
	Light={radius=3.4,cracks=6,dust=14,debris=6,dark=8},
	Heavy={radius=6.0,cracks=10,dust=24,debris=12,dark=14},
}
S.Order={"FastHorizontal","ComboMulti","Diagonal","HeavyVertical","Charged","Finisher","Aerial","Thrust","Plunge"}
return S
