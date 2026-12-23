-- Width changes only the browse layout. Leave fixed-size sell and addon views alone.
local function widthControl(ah, browse)
    local list = browse.ItemList
    -- The portrait frame draws a separate title layer over browse children.
    local slider = CreateFrame("Slider", nil, ah)
    slider:SetFrameStrata("DIALOG")
    slider:SetFrameLevel(ah:GetFrameLevel() + 12)
    slider:SetSize(110, 18)
    slider:SetPoint("TOPLEFT", ah, "TOPLEFT", 116, -5)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(100, 175)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    track:SetColorTexture(.48,.37,.18,1)
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:GetThumbTexture():SetSize(22,22)
    local label = slider:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetPoint("RIGHT",slider,"LEFT",-5,0)
    label:SetText("Width")
    local value = slider:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    value:SetPoint("LEFT",slider,"RIGHT",5,0)
    slider:SetScript("OnValueChanged",function(_,v) value:SetText(math.floor(v+.5).."%") end)
    local base = ah:GetWidth()
    local function layout()
        local builder = list.tableBuilder
        local width = list.ScrollBox:GetWidth()
        if not builder or not browse:IsVisible() or width < 1 or #builder:GetColumns()==0 then return end
        if math.abs(builder:GetTableWidth()-width)<.1 then return end
        builder:SetTableWidth(width)
        builder:Arrange()
        list:DirtyScrollFrame()
    end
    local function apply()
        slider:Show()
        local percent = math.min(175,math.max(100,tonumber(ForeverAvailableSortWidth) or 135))
        slider:SetValue(percent)
        value:SetText(percent.."%")
        local limit = UIParent:GetWidth()*UIParent:GetEffectiveScale()/ah:GetEffectiveScale()-24
        local width = math.max(base,math.min(limit,base*percent/100))
        ah:SetWidth(width)
        value:SetText(math.floor(width/base*100+.5).."%")
        C_Timer.After(0,layout)
    end
    slider:SetScript("OnMouseUp",function(self,key)
        ForeverAvailableSortWidth = key=="RightButton" and 100 or self:GetValue()
        apply()
    end)
    list.ScrollBox:HookScript("OnSizeChanged",function() C_Timer.After(0,layout) end)
    hooksecurefunc(ah,"SetScale",function() if browse:IsVisible() then apply() end end)
    browse:HookScript("OnShow",apply)
    browse:HookScript("OnHide",function() slider:Hide() ah:SetWidth(base) end)
    if browse:IsVisible() then apply() else slider:Hide() end
end

local DAY = 86400
local function positive(n) return type(n)=="number" and n>0 and n or nil end
local function money(n)
    if not n then return "--" end
    n = math.floor(n+.5)
    if n>=10000 then return string.format("%.2fg",n/10000) end
    if n>=100 then return string.format("%.2fs",n/100) end
    return n.."c"
end

-- Keep each chart on a single accounting source to avoid double-counting
-- the same mail with different timestamps. Store no player or buyer names.
local sales, stamp, lastCSV, lastSeq
local function indexSales(now)
    local db = AHledgerDB or {}
    local csv = (TradeSkillMasterDB or {})["r@"..GetRealmName().."@internalData@csvSales"]
    local today = date("%Y%m%d",now)
    if stamp==today and lastCSV==csv and lastSeq==db.ledgerSeq then return end
    sales,stamp,lastCSV,lastSeq = {ahl={},tsm={}},today,csv,db.ledgerSeq
    local function add(source,key,t,qty,net)
        if not key or not positive(t) or t<now-8*DAY or t>now or not positive(qty) or not positive(net) then return end
        local day = date("%Y%m%d",t)
        local items = sales[source]
        items[key] = items[key] or {}
        local bucket = items[key][day] or {0,0}
        bucket[1],bucket[2] = bucket[1]+net,bucket[2]+qty
        items[key][day] = bucket
    end
    for _,e in ipairs(db.ledger or {}) do
        if e.k=="sale" then add("ahl",e.id or e.name,e.t,e.q,(e.p or 0)-(e.cut or 0)) end
    end
    if type(csv)=="string" and csv:find("^itemString,stackSize,quantity,price,otherPlayer,player,time,source") then
        for line in csv:gmatch("[^\r\n]+") do
            local id,q,p,t = line:match("^i:(%d+)[^,]*,%d+,(%d+),(%d+),[^,]*,[^,]*,(%d+),Auction$")
            if id then add("tsm",tonumber(id),tonumber(t),tonumber(q),tonumber(q)*tonumber(p)) end
        end
    end
end

local function history(id,now)
    indexSales(now)
    local dates,days = {},{}
    local noon = date("*t",now)
    noon.hour,noon.min,noon.sec = 12,0,0
    local anchor = time(noon)
    for i=1,7 do
        local t = anchor-(7-i)*DAY
        dates[i],days[i] = date("%Y%m%d",t),date("%m/%d",t)
    end
    local name = C_Item.GetItemInfo(id)
    for _,source in ipairs({"ahl","tsm"}) do
        local values,units = {},0
        local ids = sales[source][id] or {}
        local names = source=="ahl" and sales.ahl[name] or {}
        for i,key in ipairs(dates) do
            local a,b = ids[key],names[key]
            local q = (a and a[2] or 0)+(b and b[2] or 0)
            if q>0 then
                values[i] = ((a and a[1] or 0)+(b and b[1] or 0))/q
                units = units+q
            end
        end
        if units>0 then
            return days,values,"Your sales  /  net per unit  /  "..(source=="ahl" and "AHledger" or "TSM"),
                units.." units  |  Daily average by record date, after fees"
        end
    end
    local values = {}
    local db = Auctionator and Auctionator.Database
    local epoch = Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
    if db and db.GetPriceHistory and epoch then
        local ok,entries = pcall(db.GetPriceHistory,db,tostring(id))
        if ok and type(entries)=="table" then
            local today = math.floor((now-epoch)/DAY)
            for _,entry in ipairs(entries) do
                local i = 7 + entry.rawDay - today
                if i>=1 and i<=7 then values[i]=positive(entry.minSeen) end
            end
        end
    end
    if next(values) then
        return days,values,"Auctionator  /  lowest daily listings","No recorded personal sales. Listings are not sales."
    end
    return days,values,"Seven days  /  no history","No personal sales or daily listings recorded."
end

local function tsm(key,id)
    if not (TSM_API and TSM_API.GetCustomPriceValue) then return end
    local ok,v = pcall(TSM_API.GetCustomPriceValue,key,"i:"..id)
    if ok then return positive(v) end
end

local ranks = {Favorable=4,Uncertain=3,Low=2,["No margin"]=1}
local cache=setmetatable({}, {__mode="k"})
local function outlook(row,now,compact)
    local id = row.itemKey.itemID
    local data = AHledgerAPI and AHledgerAPI.GetPrice and AHledgerAPI.GetPrice(id) or {}
    local seven,current = positive(data.median7d),positive(data.median)
    local target = seven and current and math.min(seven,current) or seven or current
    local source = seven and target==seven and "7d median" or "median"
    local ledger = target ~= nil
    if not target then
        target = tsm("DBMarket",id)
        source = "TSM market"
    end
    local daily = data.soldPerDay
    local regional = daily==nil
    if regional then
        local scaled = tsm("DBRegionSoldPerDay * 1000",id)
        daily = scaled and scaled/1000
    end
    local qty = row.totalQuantity or 0
    local price = positive(row.minPrice)
    local margin = target and price and qty>0 and (math.floor(target*.95)-price)
    local cover = daily and daily>0 and qty/daily
    local stale = ledger and (data.snapshot or not data.updated or now-data.updated>2*DAY)
    local grade,color = "Unknown","bbbbbb"
    if margin and margin<=0 then grade,color="No margin","ff8175"
    elseif margin and not stale and daily and qty>0 then
        if daily<=0 or cover>7 or margin/price<.1 then grade,color="Low","ff9575"
        elseif not regional and ledger and daily>=1 and cover<=2 and margin/price>=.25 then grade,color="Favorable","65e6a6"
        else grade,color="Uncertain","ffd37c" end
    end
    local label="|cff"..color..grade.."|r"
    if compact then
        return {grade=grade,label=label,rank=ranks[grade],supply=cover or math.huge,
            roi=margin and margin/price or 0,price=row.minPrice,qty=qty,id=id,expires=now+60}
    end
    local detail = "Buy "..money(price).."   /   "..source.." "..money(target)
    if seven and current then
        detail = "Buy "..money(price).."   /   7d "..money(seven).."   /   Median "..money(current)
    end
    local gain = margin and ("After 5% cut: "..(margin>=0 and "+" or "-")..money(math.abs(margin)).." per unit, before relists") or "No reliable resale comparison"
    local pace = daily and string.format("~%.2f/day (%s)",daily,regional and "TSM region" or "AHledger") or "Sales pace unknown"
    if cover then pace=pace..string.format("   /   %.1f days of supply",cover) end
    local note = "Heuristic only. Item variants and competition vary."
    if stale then note=data.snapshot and "Bundled AHledger snapshot. Check current prices." or "AHledger data old or undated. Check current prices."
    elseif regional and daily then note="Regional demand may differ from your realm."
    elseif not daily then note="No demand data. A discount alone cannot predict a sale." end
    return "|cff"..color..grade.."|r",detail,gain,pace,note,target
end

WolfOfThrallStreetFlipCellMixin = {}
function WolfOfThrallStreetFlipCellMixin.Score(row,now)
    if not row or not row.itemKey or not row.itemKey.itemID then return {label="--"} end
    local s=cache[row]
    if not s or s.expires<=now or s.id~=row.itemKey.itemID or s.price~=row.minPrice or s.qty~=row.totalQuantity then
        s=outlook(row,now,true)
        cache[row]=s
    end
    return s
end
-- Use the space between the Price and Name cells without injecting a
-- custom cell template or layout function into Blizzard's table builder.
local labels=setmetatable({}, {__mode="k"})
local function draw(_,line)
    local price=line.cells and line.cells[1]
    if not price or not line.rowData then return end
    local text=labels[line]
    if not text then
        text=line:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        labels[line]=text
        text:SetWidth(88)
        text:SetJustifyH("LEFT")
    end
    text:ClearAllPoints()
    text:SetPoint("LEFT",price,"RIGHT",19,0)
    text:SetText(WolfOfThrallStreetFlipCellMixin.Score(line.rowData,time()).label)
    text:Show()
end
local function remove(_,line)
    local text=labels[line]
    if text then text:Hide() text:ClearAllPoints() end
end
local function redraw(builder)
    for _,line in ipairs(builder.rows) do draw(builder,line) end
end
local attached=setmetatable({}, {__mode="k"})
function WolfOfThrallStreetFlipCellMixin.Attach(builder)
    if not attached[builder] then
        attached[builder]=true
        hooksecurefunc(builder,"AddRow",draw)
        hooksecurefunc(builder,"RemoveRow",remove)
        hooksecurefunc(builder,"Arrange",redraw)
        hooksecurefunc(builder,"Reset",function(tb)
            for _,line in ipairs(tb.rows) do remove(tb,line) end
        end)
    end
    local price=builder:GetColumns()[1]
    if price:GetFixedWidth()~=236 then
        price:SetFixedConstraints(236,price:GetPadding())
        price:SetCellPadding(0,112)
        builder:Arrange()
    end
end

local function hover(browse)
    local list = browse.ItemList
    local panel = CreateFrame("Frame",nil,UIParent)
    panel:Hide()
    panel:SetFrameStrata("TOOLTIP")
    panel:SetClampedToScreen(true)
    panel:SetSize(396,289)
    local function rectangle(r,g,b,a)
        local tex=panel:CreateTexture(nil,"BACKGROUND")
        tex:SetColorTexture(r,g,b,a or 1)
        return tex
    end
    rectangle(.035,.05,.075,.98):SetAllPoints()
    local function textAt(x,y,width,font)
        local label=panel:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT",x,-y)
        label:SetWidth(width)
        label:SetJustifyH("LEFT")
        return label
    end
    local heading=textAt(13,10,369,"GameFontNormal")
    local caption=textAt(13,30,370)
    local baseline=rectangle(.26,.34,.42)
    baseline:SetPoint("TOPLEFT",13,-126)
    baseline:SetSize(370,1)
    local bars={}
    for i=1,7 do
        local x=13+(i-1)*53
        local bar=rectangle(.28,.73,.85)
        bar:SetPoint("BOTTOMLEFT",panel,"TOPLEFT",x+11,-126)
        bar:SetWidth(28)
        local day=textAt(x,131,50)
        day:SetJustifyH("CENTER")
        local amount=textAt(x,0,52)
        amount:SetJustifyH("CENTER")
        bars[i]={bar,day,amount}
    end
    local grade=textAt(13,154,370,"GameFontNormal")
    local detail,gain,pace,note,credit=textAt(13,176,370),textAt(13,195,370),textAt(13,214,370),textAt(13,235,370),textAt(13,265,370)
    credit:SetTextColor(.58,.66,.76)
    local active,record
    local function hide()
        active,record=nil,nil
        panel:Hide()
    end
    local function show(_,line,row)
        hide()
        if not row or not row.itemKey or not row.itemKey.itemID or ForeverAvailableHideHistory then return end
        local now=time()
        local days,values,title,subtitle=history(row.itemKey.itemID,now)
        heading:SetText(title)
        caption:SetText(subtitle)
        local peak=1
        for _,v in pairs(values) do peak=math.max(peak,v) end
        for i,parts in ipairs(bars) do
            local bar,day,amount=parts[1],parts[2],parts[3]
            local v=values[i]
            local height=v and math.max(2,math.floor(62*v/peak)) or 0
            bar:SetHeight(math.max(1,height))
            bar:SetShown(v~=nil)
            day:SetText(days[i])
            amount:ClearAllPoints()
            amount:SetPoint("BOTTOM",bar,"TOP",0,3)
            amount:SetText(money(v))
        end
        local rating,d,g,p,n,target=outlook(row,now)
        grade:SetText("Flip outlook   "..rating..(target and "   /   If sold at "..money(target) or ""))
        detail:SetText(d)
        gain:SetText(g)
        pace:SetText(p)
        note:SetText(n)
        credit:SetText(AHledgerAPI and AHledgerAPI.CREDIT or "TSM market data when available")
        active,record=line,row
        panel:ClearAllPoints()
        local x,y=GetCursorPosition()
        local scale=UIParent:GetEffectiveScale()
        x,y=x/scale,y/scale
        local left=x>UIParent:GetWidth()/2
        if GameTooltip:IsShown() and GameTooltip:GetCenter() then
            local center=GameTooltip:GetCenter()*GameTooltip:GetEffectiveScale()/scale
            left=center>x
        end
        if left and x<420 then left=false elseif not left and x+420>UIParent:GetWidth() then left=true end
        panel:SetPoint(left and "RIGHT" or "LEFT",UIParent,"BOTTOMLEFT",x+(left and -22 or 22),y)
        panel:Show()
    end
    hooksecurefunc(list,"OnEnterListLine",show)
    hooksecurefunc(list,"OnLeaveListLine",function(_,line) if line==active then hide() end end)
    panel:SetScript("OnUpdate",function()
        if not active or not active:IsVisible() or active.rowData~=record or not active:IsMouseOver() then hide() end
    end)
    browse:HookScript("OnHide",hide)
    SLASH_WOLFOFTHRALLSTREETHISTORY1="/ahhistory"
    SlashCmdList.WOLFOFTHRALLSTREETHISTORY=function()
        ForeverAvailableHideHistory=not ForeverAvailableHideHistory
        hide()
        print("AH hover history "..(ForeverAvailableHideHistory and "off" or "on"))
    end
end

local events=CreateFrame("Frame")
local function init()
    local ah=AuctionHouseFrame
    local browse=ah and ah.BrowseResultsFrame
    if not browse or not browse.ItemList then return end
    events:UnregisterAllEvents()
    widthControl(ah,browse)
    hover(browse)
end
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:SetScript("OnEvent",init)
init()
