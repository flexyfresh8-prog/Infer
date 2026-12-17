-- ONE FRAME | Positional sound events. The project ships no audio, so the defaults below point at
-- Roblox's built-in client sounds (rbxasset://sounds/*). They are cosmetic placeholders chosen by
-- name from memory: a missing file is silent, never an error. To use real assets, replace the
-- `Bank` ids (asset ids like "rbxassetid://123") - nothing else needs to change.
-- A fixed pool of Sound objects is reused; at most MAX sounds play at once.
local Sound={}
local MAX=10
local Bank={
	SlashLight={id="rbxasset://sounds/swordslash.wav",vol=.45,pitch=1.25,jit=.08},
	SlashMid={id="rbxasset://sounds/swordslash.wav",vol=.55,pitch=1.0,jit=.06},
	SlashHeavy={id="rbxasset://sounds/swordlunge.wav",vol=.7,pitch=.78,jit=.05},
	SlashFinisher={id="rbxasset://sounds/swordlunge.wav",vol=.85,pitch=.62,jit=.03},
	Hit={id="rbxasset://sounds/snap.mp3",vol=.7,pitch=.85,jit=.1},
	HitHeavy={id="rbxasset://sounds/bass.wav",vol=.8,pitch=1.1,jit=.05},
	Block={id="rbxasset://sounds/snap.mp3",vol=.6,pitch=1.6,jit=.06},
	Parry={id="rbxasset://sounds/electronicpingshort.wav",vol=.6,pitch=1.7,jit=.02},
	GuardBreak={id="rbxasset://sounds/bass.wav",vol=.9,pitch=.7,jit=.02},
	Death={id="rbxasset://sounds/uuhhh.mp3",vol=.5,pitch=.7,jit=.0},
	Jump={id="rbxasset://sounds/action_jump.mp3",vol=.25,pitch=.9,jit=.05},
	Land={id="rbxasset://sounds/action_jump_land.mp3",vol=.4,pitch=.8,jit=.05},
	Dash={id="rbxasset://sounds/swordslash.wav",vol=.3,pitch=.6,jit=.05},
	Break={id="rbxasset://sounds/bass.wav",vol=.7,pitch=1.4,jit=.1},
	Takeoff={id="rbxasset://sounds/action_jump.mp3",vol=.4,pitch=.7,jit=.04},
	FlightLand={id="rbxasset://sounds/action_jump_land.mp3",vol=.55,pitch=.65,jit=.04},
	Hover={id="rbxasset://sounds/electronicpingshort.wav",vol=.15,pitch=.5,jit=.02},
	Boost={id="rbxasset://sounds/swordlunge.wav",vol=.35,pitch=1.3,jit=.05},
}
Sound.Bank=Bank
local pool,folder,rand={},nil,nil
function Sound.start(parent)
	if folder then return end
	rand=Random.new(55)
	folder=Instance.new("Folder") folder.Name="OF_Sound" folder.Parent=parent
	for i=1,MAX do
		local p=Instance.new("Part") p.Anchored=true p.CanCollide=false p.CanQuery=false p.CanTouch=false p.Transparency=1 p.Size=Vector3.one*.2 p.Parent=folder
		local s=Instance.new("Sound") s.RollOffMaxDistance=140 s.RollOffMinDistance=12 s.RollOffMode=Enum.RollOffMode.InverseTapered s.Parent=p
		pool[i]={part=p,sound=s}
	end
end
function Sound.play(name,pos,volScale,pitchScale)
	local b=Bank[name]
	if not b or not folder then return end
	local slot
	for _,o in pool do if not o.sound.IsPlaying then slot=o break end end
	if not slot then return end -- all voices busy: drop, never queue
	slot.part.Position=pos
	local s=slot.sound
	s.SoundId=b.id s.Volume=b.vol*(volScale or 1)
	s.PlaybackSpeed=b.pitch*(pitchScale or 1)*(1+rand:NextNumber(-b.jit,b.jit))
	s:Play()
end
function Sound.stop()
	if folder then folder:Destroy() folder=nil end
	table.clear(pool)
end
return Sound
