[19]={(function()
local T={
["Caustic Volley"]={{1,"Poison"},1.05},
["Driven by Resentment"]={{3,"Poison"},-.64},
["Sanguine Spite"]={{4,"Poison"},-.64,2},
["Tainted Caltrops"]={{"Poison","Stun"},.62},
}
local N,V,U="Dawnbringer","Poisoned Trap","https://raw.githubusercontent.com/kiltev/public-tts-scripts/main/assets/trapper-poison-"
local function B()return getObjectFromGUID("components.terrain")end
local function G(n)for _,o in ipairs(B().getData().ContainedObjects)do if o.Nickname==n then for _,s in pairs(o.States or{})do o=s end o.States=nil return o end end end
local function C(o)return o.type=="Card"and T[o.getName():gsub("%s*%(%d+%)$","")..""]end
function trapClick(o,_,r)if r then local t,k,d=C(o),{},G(V)
for i,x in ipairs(t[1])do k[i]=type(x)=="number"and{name="Damage",value=x}or{name=x,value=1}end
d.LuaScriptState=JSON.encode({type="trap",conditions=k})
local n=t[3]or 1 for i=1,n do spawnObjectData({data=d,position=o.getPosition()+Vector(i*2-n-1,1,0),rotation={0,180,0}})end end end
function onObjectSpawn(o)local t=C(o)if t then
Wait.condition(function()if o~=nil then o.clearButtons()o.createButton({click_function="trapClick",function_owner=self,tooltip="Right click to create trap!",color={1,1,1,.01},position={0,.05,t[2]},width=650,height=200})end end,function()return o==nil or not(o.spawning or o.loading_custom)end)end end
Wait.time(function()for _,o in ipairs(getObjects())do onObjectSpawn(o)end
Global.call("api_component_registerOverlay",{{name=V,image=U.."2.png"}})
local i=Global.call("api_class_getClass",{N})i.spawn=i.spawn or{}table.insert(i.spawn,{name=V,type="trap",conditions={{name="Poison",value=1}}})Global.call("api_class_registerClass",{N,i})
if not G(V)then local d=G("Negative Trap")d.Nickname=V d.Tags={}d.Locked=true d.CustomAssetbundle.AssetbundleURL=U.."3.unity3d"
spawnObjectData({data=d,position={0,-4,0},callback_function=function(o)Wait.condition(function()o.addTag("Terrain")o.setLock(false)B().putObject(o)end,function()return not(o.spawning or o.loading_custom)end)end})end end,.5)
end)()},
