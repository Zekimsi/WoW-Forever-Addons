local _,S=...
local function norm(s) return s:lower():gsub("[^%w]","") end
function S.match(query)
 local q=norm(query)
 local groups={{},{},{},{}}
 for _,p in ipairs(S.places) do
  local z,a=norm(p.zone),norm(p.area)
  local g
  if q=="" then g=4
  elseif a==q or (a=="" and z==q) then g=1
  elseif a:sub(1,#q)==q or (a=="" and z:sub(1,#q)==q) then g=2
  elseif a:find(q,1,true) or (a..z):find(q,1,true) and not z:find(q,1,true) then g=3
  elseif (z..a):find(q,1,true) then g=4 end
  if g then table.insert(groups[g],p) end
 end
 local list={}
 for _,group in ipairs(groups) do for _,p in ipairs(group) do list[#list+1]=p end end
 return list
end
local function place(o,x,y,w,h)
 o:SetPoint("TOPLEFT",x,-y)
 if w then o:SetSize(w,h) end
 return o
end
local function label(parent,x,y,w,h,s,font)
 local l=place(parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight"),x,y,w,h)
 l:SetJustifyH("LEFT");l:SetText(s)
 return l
end
local function bg(p,r,g,b)
 local t=p:CreateTexture(nil,"BACKGROUND")
 t:SetAllPoints();t:SetColorTexture(r,g,b,1)
end
local function button(p,x,y,w,txt,fn)
 local b=place(CreateFrame("Button",nil,p,"UIPanelButtonTemplate"),x,y,w,25)
 b:SetText(txt);b:SetScript("OnClick",fn)
 return b
end
local function edit(p,x,y,w,limit)
 local e=place(CreateFrame("EditBox",nil,p,"InputBoxTemplate"),x,y,w,27)
 e:SetAutoFocus(false);e:SetMaxLetters(limit)
 e:SetScript("OnEscapePressed",e.ClearFocus)
 e:SetScript("OnEnterPressed",e.ClearFocus)
 return e
end
local function tooltip(p,msg)
 GameTooltip:SetOwner(p,"ANCHOR_RIGHT");GameTooltip:SetText(msg);GameTooltip:Show()
end
function S.init()
 local db=S.db
 local w=CreateFrame("Frame","SummonScoutWindow",UIParent)
 w:SetSize(554,515);w:SetPoint("CENTER");w:SetFrameStrata("DIALOG")
 w:SetMovable(true);w:EnableMouse(true);w:SetClampedToScreen(true)
 w:RegisterForDrag("LeftButton");w:SetScript("OnDragStart",w.StartMoving);w:SetScript("OnDragStop",w.StopMovingOrSizing)
 bg(w,.052,.083,.12);w:Hide()
 table.insert(UISpecialFrames,"SummonScoutWindow")
 label(w,21,10,400,28,"SummonScout","GameFontNormalLarge")
 local close=CreateFrame("Button",nil,w,"UIPanelCloseButton")
 close:SetPoint("TOPRIGHT",-3,-3);close:SetScript("OnClick",function() w:Hide() end)
 label(w,22,43,510,19,"Destination   •   Type a zone or subzone, then press Enter","GameFontNormal")
 local search=edit(w,27,66,460,100)
 local zone=edit(w,27,122,223,90)
 local area=edit(w,275,122,253,100)
 label(w,22,101,233,18,"Zone searched by /who","GameFontNormal")
 label(w,270,101,263,18,"Subzone or landmark in whisper","GameFontNormal")
 label(w,22,151,510,26,"Search covers the whole zone. Confirm the exact spot with the warlock.")
 label(w,22,184,398,19,"Whisper   •   {location} fills in both fields","GameFontNormal")
 local msg=edit(w,27,207,501,255)
 local preview=label(w,23,236,508,47,"")
 preview:SetTextColor(.54,.86,1)
 local showCommand
 local function update()
  if showCommand then showCommand() end
  preview:SetText(S.msg())
 end
 local function current()
  search:SetText(db.area=="" and db.zone or db.area.."  /  "..db.zone)
  search:SetCursorPosition(0)
 end
 local drop=place(CreateFrame("Frame",nil,w),20,94,514,222)
 drop:SetFrameLevel(w:GetFrameLevel()+20);bg(drop,.085,.14,.19);drop:EnableMouse(true);drop:EnableMouseWheel(true);drop:Hide()
 local rows,list,index,offset={}, {},1,0
 local count=label(drop,12,193,388,22,"")
 local function paint()
  for i,b in ipairs(rows) do
   local p=list[offset+i]
   b:SetShown(p~=nil)
   if p then
    b.txt:SetText(p.area=="" and p.zone or p.area.."   /   "..p.zone)
    if offset+i==index then b:LockHighlight() else b:UnlockHighlight() end
   end
  end
  count:SetText(#list==0 and "No match. Edit the zone and landmark below." or index.." / "..#list.."     Mouse wheel or arrow keys to browse")
 end
 local function move(n)
  index=math.max(1,math.min(#list,index+n))
  offset=math.max(0,math.min(offset,index-1))
  if index>offset+7 then offset=index-7 end
  paint()
 end
 local function choose(i)
  local p=list[i]
  if not p then return end
  S.stop()
  db.zone,db.area=p.zone,p.area
  zone:SetText(db.zone);area:SetText(db.area)
  current();search:ClearFocus();drop:Hide();update()
 end
 local function filter(q)
  list=S.match(q);index=1;offset=0;drop:Show();paint()
 end
 for i=1,7 do
  local b=place(CreateFrame("Button",nil,drop),6,4+(i-1)*27,502,26)
  b.txt=label(b,8,0,485,26,"")
  b:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight")
  b:SetScript("OnClick",function() choose(offset+i) end)
  rows[i]=b
 end
 drop:SetScript("OnMouseWheel",function(_,delta) move(-delta*3) end)
 button(drop,402,193,49,"Prev",function() move(-7) end)
 button(drop,456,193,49,"Next",function() move(7) end)
 search:SetScript("OnEditFocusGained",function(e) e:HighlightText();filter("") end)
 search:SetScript("OnTextChanged",function(e,user) if user then filter(e:GetText()) end end)
 search:SetScript("OnEnterPressed",function() choose(index) end)
 if search:HasScript("OnArrowPressed") then search:SetScript("OnArrowPressed",function(_,key) if key=="UP" then move(-1) elseif key=="DOWN" then move(1) end end) end
 local function dismiss() drop:Hide();search:ClearFocus();current() end
 search:SetScript("OnEscapePressed",dismiss)
 button(w,493,67,40,"v",function() if drop:IsShown() then dismiss() else search:SetFocus();search:HighlightText();filter("") end end)
 for _,e in ipairs({zone,area,msg}) do e:SetScript("OnEditFocusGained",dismiss) end
 zone:SetScript("OnTextChanged",function(e,u) if u then S.stop();db.zone=e:GetText();current();update() end end)
 area:SetScript("OnTextChanged",function(e,u) if u then S.stop();db.area=e:GetText();current();update() end end)
 msg:SetScript("OnTextChanged",function(e,u) if u then S.stop();db.template=e:GetText();update() end end)
 button(w,456,180,76,"Reset",function() S.stop();db.template=S.default;msg:SetText(db.template);update() end)
 local function check(y,k,t)
  local c=place(CreateFrame("CheckButton",nil,w,"UICheckButtonTemplate"),17,y,27,27)
  c:SetChecked(db[k]);label(w,48,y,487,27,t)
  c:SetScript("OnClick",function(self)
   db[k]=not not self:GetChecked()
   if k=="skip" then S.stop() end
  end)
 end
 check(288,"skip","Skip warlocks recently contacted by SummonScout")
 button(w,452,289,79,db.minutes.." min",function(self)
  S.stop();db.minutes=db.minutes==10 and 5 or 10;self:SetText(db.minutes.." min")
 end)
 check(318,"auto","While grouped, thank other respondents once within 15 minutes")
 label(w,22,347,505,21,"Requests are spaced 6 seconds apart. Closing stops the queue.")
 local command=edit(w,27,374,501,150)
 showCommand=function()
  local z=db.zone:match("^%s*(.-)%s*$")
  command:SetText('/who z-"'..z..'" c-"Warlock"')
  command:SetCursorPosition(0)
 end
 command:SetScript("OnEditFocusGained",function(e) dismiss();showCommand();e:HighlightText() end)
 command:SetScript("OnEditFocusLost",showCommand)
 local status=label(w,22,409,510,38,"")
 status:SetTextColor(1,.82,.4)
 local waiting=false
 local find=button(w,21,457,159,"Find warlocks",function() dismiss();zone:ClearFocus();area:ClearFocus();msg:ClearFocus();command:ClearFocus();if waiting then S.importWho() else S.search() end end)
 local send=button(w,194,457,164,"Send requests",S.send)
 local stop=button(w,372,457,159,"Stop",S.stop)
 local names
 send:SetScript("OnEnter",function(self) if names then tooltip(self,names) end end)
 send:SetScript("OnLeave",function() GameTooltip:Hide() end)
 function S.status(s,phase,players)
  status:SetText(s)
  waiting=phase=="search"
  showCommand()
  find:SetText(waiting and "Read Who list" or "Find warlocks")
  find:SetEnabled(phase=="idle" or waiting);send:SetEnabled(phase=="ready");stop:SetEnabled(phase~="idle")
  names=players and table.concat(players,", ") or nil
  send:SetText(players and "Send to "..#players or "Send requests")
 end
 zone:SetText(db.zone);area:SetText(db.area);msg:SetText(db.template)
 current();update();S.status("Ready. Search first, then review before sending.","idle")
 w:SetScript("OnHide",function() dismiss();S.stop() end)
 local function toggle() w:SetShown(not w:IsShown()) end
 SLASH_SUMMONSCOUT1="/sscout";SLASH_SUMMONSCOUT2="/summonscout"
 SlashCmdList.SUMMONSCOUT=function(arg) if arg=="stop" then S.stop() else toggle() end end
 local m=CreateFrame("Button","SummonScoutMini",Minimap)
 m:SetSize(32,32);m:SetFrameLevel(Minimap:GetFrameLevel()+10)
 m:SetNormalTexture("Interface/Icons/Spell_Shadow_Twilight")
 m:GetNormalTexture():SetTexCoord(.07,.93,.07,.93)
 m:SetHighlightTexture("Interface/Buttons/ButtonHilight-Square")
 local function position()
  local r=Minimap:GetWidth()/2+3
  m:ClearAllPoints();m:SetPoint("CENTER",Minimap,"CENTER",r*math.cos(db.angle*math.pi/180),r*math.sin(db.angle*math.pi/180))
 end
 position();m:RegisterForDrag("LeftButton")
 m:SetScript("OnDragStart",function(self)
  self:SetScript("OnUpdate",function()
   local x,y=GetCursorPosition();local cx,cy=Minimap:GetCenter();local s=Minimap:GetEffectiveScale()
   db.angle=math.deg(math.atan2(y/s-cy,x/s-cx));position()
  end)
 end)
 m:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
 m:SetScript("OnClick",toggle)
 m:SetScript("OnEnter",function(self) tooltip(self,"SummonScout  •  Click to open, drag to move") end)
 m:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
