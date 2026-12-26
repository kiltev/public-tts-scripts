[19]={(function()
local N="CLASS NAME"
local T={
["Example Card"]={{3},{2,"Poison","Immobilize"}},
}
local U,D="https://raw.githubusercontent.com/kiltev/public-tts-scripts/main/assets/trapper-poison-2.","Negative Trap"
local V="Poisoned "..D
local function B()return getObjectFromGUID("components.terrain")end
local function G(n)for _,o in ipairs(B().getData().ContainedObjects)do if o.Nickname==n then for _,s in pairs(o.States or{})do o=s end o.States=nil return o end end end
local function S(c,t)local k,v,p={},D,c
for i,x in ipairs(t)do if x=="Poison"then v=V end if x~=0 then k[#k+1]=i==1 and{name="Damage",value=x}or{name=x,value=1}end end
for _,o in ipairs(getObjectsWithTag("Character"))do if o.getName()==N then p=o end end
local d=G(v)d.LuaScriptState=JSON.encode({type="trap",conditions=k})d.Rigidbody={UseGravity=false}d.Tags={"Terrain","Soft-Lock"}
spawnObjectData({data=d,position=p.getPosition()+Vector(0,3,0),rotation={0,180,0}})end
function onObjectSpawn(o)local c=T[o.getName():gsub("%s*%(%d+%)$","")..""]if c and o.type=="Card"then
Wait.condition(function()if o~=nil then for _,t in ipairs(c)do o.addContextMenuItem("Trap: "..table.concat(t,", "),function()S(o,t)end)end end end,function()return o==nil or not(o.spawning or o.loading_custom)end)end end
Wait.time(function()for _,o in ipairs(getObjects())do onObjectSpawn(o)end
Global.call("api_component_registerOverlay",{{name=V,image=U.."png"}})
local i=Global.call("api_class_getClass",{N})i.spawn=i.spawn or{}table.insert(i.spawn,{name=D,type="trap"})table.insert(i.spawn,{name=V,type="trap",conditions={{name="Poison",value=1}}})Global.call("api_class_registerClass",{N,i})
if not G(V)then local d=G(D)d.Nickname=V d.Tags={}d.Locked=true d.CustomAssetbundle.AssetbundleURL=U.."unity3d"
spawnObjectData({data=d,position={0,-4,0},callback_function=function(o)Wait.condition(function()o.addTag("Terrain")o.setLock(false)B().putObject(o)end,function()return not(o.spawning or o.loading_custom)end)end})end end,.5)
end)()},
