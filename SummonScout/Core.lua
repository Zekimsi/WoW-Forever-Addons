local addon,S=...
local f=C_FriendList
local events=CreateFrame("Frame")
local db,job
local function key(n)
 local a,b=n:match("^([^-]+)%-?(.*)$")
 if b=="" then b=GetNormalizedRealmName() or GetRealmName() end
 return (a.."-"..b):lower():gsub("%s","")
end
local function member(n)
 local target=key(n)
 local raid=IsInRaid()
 for i=0,GetNumGroupMembers() do
  local u=i==0 and "player" or (raid and "raid" or "party")..i
  local name,realm=UnitFullName(u)
  if name and key(name..(realm and realm~="" and "-"..realm or ""))==target then return true end
 end
 return false
end
function S.msg()
 return (db.template:gsub("{([^}]+)}",function(k)
  if k=="zone" then return db.zone elseif k=="area" then return db.area~="" and db.area or db.zone
  elseif k=="location" then return db.area~="" and db.area..", "..db.zone or db.zone end
 end))
end
local function tell(n,m)
 local send=(C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
 local ok,result=pcall(send,m,"WHISPER",nil,n)
 return ok and result~=false
end
local function eligible(n)
 local last=db.history[key(n)]
 return not member(n) and (not db.skip or not last or time()-last.at>=db.minutes*60)
end
local function done(msg)
 if job and job.phase=="search" then
  events:UnregisterEvent("WHO_LIST_UPDATE")
 end
 job=nil
 S.status(msg,"idle")
end
function S.stop()
 if job then done("Stopped. No more requests queued.") end
end
function S.search()
 if job then return end
 local z=db.zone:match("^%s*(.-)%s*$")
 if z=="" or z:find('"',1,true) or z:find(string.char(92),1,true) then return S.status("Enter a valid /who zone.","idle") end
 local j={zone=z,phase="search",list={},seen={},count=0}
 job=j
 local cmd='/who z-"'..z..'" c-"Warlock"'
 events:RegisterEvent("WHO_LIST_UPDATE")
 S.status("Press Enter in chat. If needed, copy the /who command above.","search")
 C_Timer.After(60,function() if job==j and j.phase=="search" then done("Search timed out. Click Find to retry.") end end)
 -- Only prepare text. The player submits the command through Blizzard chat.
 local open=ChatFrame_OpenChat or (ChatFrameUtil and ChatFrameUtil.OpenChat)
 if open then pcall(open,cmd) end
end
function S.importWho()
 local j=job
 if not j or j.phase~="search" then return end
 events:UnregisterEvent("WHO_LIST_UPDATE")
 j.phase="ready"
 for i=1,f.GetNumWhoResults() do
  local p=f.GetWhoInfo(i)
  if p and p.fullName and (p.filename=="WARLOCK" or p.classStr=="Warlock") and p.area and p.area:lower()==j.zone:lower() then
   local k=key(p.fullName)
   if not j.seen[k] then
    j.seen[k]=true
    if eligible(p.fullName) then table.insert(j.list,p.fullName) end
   end
  end
 end
 if #j.list==0 then return done("No eligible warlocks returned in "..j.zone..".") end
 S.status(#j.list.." eligible in "..j.zone..". Check your message, then send.","ready",j.list)
 C_Timer.After(60,function() if job==j and j.phase=="ready" then done("Results expired. Search again.") end end)
end
function S.send()
 local j=job
 if not j or j.phase~="ready" then return end
 local msg=S.msg()
 if #msg>255 or not msg:find("%S") or msg:find("[{}]") then return S.status("Check message length and placeholders.","ready",j.list) end
 j.phase="sending"
 j.group=IsInGroup()
 local i=0
 local function step()
  if job~=j then return end
  if not j.group and IsInGroup() then return done("Joined a group. Requests stopped.") end
  repeat i=i+1 until not j.list[i] or eligible(j.list[i])
  local n=j.list[i]
  if not n then return done("Finished. Requests attempted: "..j.count) end
  if not tell(n,msg) then return done("Whisper failed. Queue stopped.") end
  db.history[key(n)]={at=time()}
  j.count=j.count+1
  S.status("Requested "..n.."  •  "..i.." / "..#j.list,"sending")
  if i==#j.list then done("Finished. Requests attempted: "..j.count)
  else C_Timer.After(6,step) end
 end
 step()
end
local function reply(n)
 if not db.auto or not n or not IsInGroup() then return end
 local h=db.history[key(n)]
 if not h or h.thanked or time()-h.at>900 or member(n) then return end
 h.thanked=true
 tell(n,"Thanks for getting back to me! I was able to find someone. Have a good one!")
end
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent",function(_,e,a,b)
 if e=="ADDON_LOADED" and a==addon then
  events:UnregisterEvent(e)
  SummonScoutDB=SummonScoutDB or {}
  db=SummonScoutDB
  S.db=db
  S.default="Hey, any chance I can get a summon to {location} for 5g?"
  for k,v in pairs({zone="Mount Hyjal",area="Summit of Eternity",minutes=10,skip=true,auto=true,template=S.default,history={},learned={},angle=215}) do
   if db[k]==nil then db[k]=v end
  end
  for k,v in pairs(db.history) do if time()-v.at>86400 then db.history[k]=nil end end
  S.restorePlaces()
  S.init()
  for _,evt in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA"}) do events:RegisterEvent(evt) end
  events:RegisterEvent("CHAT_MSG_WHISPER")
  events:RegisterEvent("GROUP_ROSTER_UPDATE")
 elseif e=="PLAYER_ENTERING_WORLD" or e:find("^ZONE_CHANGED") then S.learn()
 elseif e=="WHO_LIST_UPDATE" then S.importWho()
 elseif e=="CHAT_MSG_WHISPER" then reply(b)
 elseif e=="GROUP_ROSTER_UPDATE" and job and job.phase=="sending" and not job.group and IsInGroup() then
  done("Joined a group. Requests stopped.")
 end
end)
