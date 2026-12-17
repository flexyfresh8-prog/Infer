-- Minimal Roblox type shim so the pure simulation modules can run in the stock Luau CLI.
-- Not a Roblox emulator: only what Simulation/Motion/Routes/Reactions/Protocol touch with world=nil.
local V3={}
V3.__index=function(t,k)
	if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end
	if k=="Unit" then local m=math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) return V3.new(t.X/m,t.Y/m,t.Z/m) end
	return V3[k]
end
function V3.new(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V3) end
function V3.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
function V3.Cross(a,b) return V3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end
function V3.Lerp(a,b,t) return a+(b-a)*t end
function V3.Max(a,b) return V3.new(math.max(a.X,b.X),math.max(a.Y,b.Y),math.max(a.Z,b.Z)) end
function V3.Min(a,b) return V3.new(math.min(a.X,b.X),math.min(a.Y,b.Y),math.min(a.Z,b.Z)) end
V3.__add=function(a,b) return V3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V3.__sub=function(a,b) return V3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
V3.__unm=function(a) return V3.new(-a.X,-a.Y,-a.Z) end
V3.__mul=function(a,b)
	if type(a)=="number" then return V3.new(b.X*a,b.Y*a,b.Z*a) end
	if type(b)=="number" then return V3.new(a.X*b,a.Y*b,a.Z*b) end
	return V3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z)
end
V3.__div=function(a,b) return V3.new(a.X/b,a.Y/b,a.Z/b) end
V3.__eq=function(a,b) return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
V3.zero=V3.new(0,0,0) V3.xAxis=V3.new(1,0,0) V3.yAxis=V3.new(0,1,0) V3.zAxis=V3.new(0,0,1) V3.one=V3.new(1,1,1)
local Vector3=V3
local rawtypeof=typeof
local function typeof(v) local m=getmetatable(v) if m==V3 then return "Vector3" end return rawtypeof(v) end

-- CFrame: position + row-major rotation r[1..9]
local CF={}
CF.__index=function(t,k)
	local r=t.r
	if k=="Position" then return V3.new(t.x,t.y,t.z) end
	if k=="RightVector" then return V3.new(r[1],r[4],r[7]) end
	if k=="UpVector" then return V3.new(r[2],r[5],r[8]) end
	if k=="LookVector" then return V3.new(-r[3],-r[6],-r[9]) end
	if k=="Rotation" then return setmetatable({x=0,y=0,z=0,r=r},CF) end
	return CF[k]
end
local function mk(x,y,z,r) return setmetatable({x=x,y=y,z=z,r=r},CF) end
local I={1,0,0,0,1,0,0,0,1}
function CF.new(x,y,z) if type(x)=="table" then return mk(x.X,x.Y,x.Z,I) end return mk(x or 0,y or 0,z or 0,I) end
local function rx(a) local c,s=math.cos(a),math.sin(a) return {1,0,0,0,c,-s,0,s,c} end
local function ry(a) local c,s=math.cos(a),math.sin(a) return {c,0,s,0,1,0,-s,0,c} end
local function rz(a) local c,s=math.cos(a),math.sin(a) return {c,-s,0,s,c,0,0,0,1} end
local function mm(a,b)
	local o={}
	for i=0,2 do for j=0,2 do
		o[i*3+j+1]=a[i*3+1]*b[j+1]+a[i*3+2]*b[j+4]+a[i*3+3]*b[j+7]
	end end
	return o
end
function CF.Angles(x,y,z) return mk(0,0,0,mm(mm(rx(x),ry(y)),rz(z))) end
CF.__mul=function(a,b)
	if getmetatable(b)==CF then
		local p=a.r
		return mk(a.x+p[1]*b.x+p[2]*b.y+p[3]*b.z,a.y+p[4]*b.x+p[5]*b.y+p[6]*b.z,a.z+p[7]*b.x+p[8]*b.y+p[9]*b.z,mm(a.r,b.r))
	end
	local p=a.r
	return V3.new(a.x+p[1]*b.X+p[2]*b.Y+p[3]*b.Z,a.y+p[4]*b.X+p[5]*b.Y+p[6]*b.Z,a.z+p[7]*b.X+p[8]*b.Y+p[9]*b.Z)
end
CF.identity=mk(0,0,0,I)
local CFrame=CF
local Enum={Material={Air="Air"}}
local RaycastParams={new=function() return {} end}

return true
