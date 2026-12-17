-- Fake Instance tree + require over the generated _bundle.luau (stock Luau has no file IO).
local bundle=require("./_bundle")
local Loader={}
local cache={}
local tree={}
local function node(path,parent)
	return setmetatable({__path=path,__parent=parent},{__index=function(t,k)
		if k=="Parent" then return rawget(t,"__parent") end
		local sub=path.."/"..k
		if (type(bundle[sub])=="function") or bundle[sub.."/init"] then local c=node(sub,t) rawset(t,k,c) return c end
		for key in bundle do if key:sub(1,#sub+1)==sub.."/" then local c=node(sub,t) rawset(t,k,c) return c end end
		return nil
	end})
end
function Loader.root(path) return node(path,nil) end
local function req(n)
	local p=n.__path
	if cache[p]~=nil then return cache[p] end
	local fn=bundle[p]
	assert(fn,"module not found: "..p)
	local res=fn(n,req)
	cache[p]=res
	return res
end
Loader.require=req
Loader.shim=bundle.__shim
return Loader
