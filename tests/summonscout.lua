local frames,edits,buttons={}, {},{}
local function noop() end
local obj={SetScript=function(s,k,v)s.scripts[k]=v end, GetFrameLevel=function()return 5 end,
 GetWidth=function() return 140 end,GetText=function(s)return s.value end,SetText=function(s,v)s.value=v end,
 HasScript=function()return true end, SetShown=function(s,v)s.visible=v end,IsShown=function(s)return s.visible end}
function CreateFrame(t,name)
 local f=setmetatable({scripts={}},{__index=function(_,k)if k=="visible" then return false end return obj[k] or noop end})
 if name then _G[name]=f end
 table.insert(frames,f)
 if t=="EditBox" then table.insert(edits,f) elseif t=="Button" then table.insert(buttons,f) end
 return f
end
function obj:CreateTexture()return CreateFrame("Texture")end
obj.CreateFontString=obj.CreateTexture;obj.GetNormalTexture=obj.CreateTexture
Minimap=CreateFrame("Frame");UISpecialFrames={};SlashCmdList={}
local now,group=12345,{}
function time()return now end
function IsInRaid()return false end
function IsInGroup()return #group>0 end
function GetNumGroupMembers() return #group>0 and #group+1 or 0 end
function GetNormalizedRealmName()return "Realm" end
function UnitFullName(u)if u=="player" then return "Me" end return group[tonumber(u:sub(6))] end
local timers={}
C_Timer={After=function(sec,f)timers[sec]=f end}
local who,results,sent=nil,{},{}
C_FriendList={SetWhoToUi=noop,SendWho=function()error("BLOCKED")end,GetNumWhoResults=function()return #results end,GetWhoInfo=function(i)return results[i] end}
C_ChatInfo={SendChatMessage=function(s,t,_,n)assert(t=="WHISPER");table.insert(sent,{n,s})end}
local S={}
for _,file in ipairs({"Places","Core","Window"})do assert(loadfile("SummonScout/"..file..".lua"))("SummonScout",S)end
local function event(...)frames[2].scripts.OnEvent(frames[2],...)end
event("ADDON_LOADED","SummonScout")
print("Loaded",#S.places)
SummonScoutMini.scripts.OnClick();assert(SummonScoutWindow.visible)
assert(S.match("mount hyjal")[1].area=="")
assert(S.match("hetaeras")[1].zone=="Azshara")
assert(S.match("summit of et")[1].zone=="Mount Hyjal")
assert(S.match("mount hyjal tainted")[1].area=="Tainted Foothills")
for _,p in ipairs(S.places) do assert(p.zone~="") end
local function selectPlace(q)
 local e=edits[1];e:SetText(q);e.scripts.OnTextChanged(e,true);e.scripts.OnEnterPressed()
end
selectPlace("tainted foo");assert(S.db.area=="Tainted Foothills")
selectPlace("summit of et");assert(S.msg()=="Hey, any chance I can get a summon to Summit of Eternity, Mount Hyjal for 5g?")
for i,n in ipairs({"One","Two","One-Realm","Me","WrongClass","WrongZone","Three"}) do
 results[i]={fullName=n,classStr=i==5 and "Mage" or "Warlock",area=i==6 and "Felwood" or "Mount Hyjal"}
end
function ChatFrame_OpenChat(s) who=s end
S.db.zone="Stranglethorn Vale"
S.search();assert(who=='/who z-"Stranglethorn Vale" c-"Warlock"')
S.send();assert(#sent==0);S.stop()
S.db.zone="Mount Hyjal"
local function run() S.search();assert(who=='/who z-"Mount Hyjal" c-"Warlock"');event("WHO_LIST_UPDATE");S.send() end
run();assert(#sent==1);timers[6]();assert(#sent==2)
group={"One"};event("GROUP_ROSTER_UPDATE");timers[6]();assert(#sent==2)
local function incoming(name)event("CHAT_MSG_WHISPER","ok",name)end
incoming("One-Realm");incoming("Stranger");assert(#sent==2)
incoming("Two");incoming("Two");assert(#sent==3 and sent[3][1]=="Two")
run();assert(#sent==4 and sent[4][1]=="Three");run();assert(#sent==4)
now=now+301;run();assert(#sent==4)
S.db.minutes=5;run();assert(#sent==5);S.stop();timers[6]();assert(#sent==5)
S.db.auto=false;incoming("Two");assert(#sent==5)
S.db.auto=true;now=now+901;incoming("Two");assert(#sent==5)
S.db.skip=false;run();assert(#sent==6);S.stop()
S.search();timers[60]();event("WHO_LIST_UPDATE");S.send();assert(#sent==6)
S.search();event("WHO_LIST_UPDATE");timers[60]();S.send();assert(#sent==6)
S.db.template=string.rep("x",256);run();assert(#sent==6)
print("Simulated UI, filters, queue, cooldowns, reply, timeout, expiry, length checks passed")
function IsInInstance()return false end
function GetRealZoneText()return "Mount Hyjal" end
function GetSubZoneText()return "New Test Landmark" end
event("ZONE_CHANGED");event("ZONE_CHANGED_NEW_AREA")
assert(#S.db.learned==1 and S.match("newtestland")[1].zone=="Mount Hyjal")
print("Learning and duplicate suppression passed")

ChatFrame_OpenChat=nil
S.stop();S.db.zone='Stranglethorn Vale';S.db.template=S.default
results={{fullName='Correct',area='Stranglethorn Vale',classStr='Warlock'},{fullName='No',area='Mount Hyjal',classStr='Warlock'}}
S.search();assert(edits[5]:GetText()=='/who z-"Stranglethorn Vale" c-"Warlock"')
S.importWho();assert(#sent==6);S.send();assert(#sent==7 and sent[7][1]=='Correct')
print('Stranglethorn Vale prefill, manual import and review passed')
