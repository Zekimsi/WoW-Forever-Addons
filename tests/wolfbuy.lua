local frames={}
local function noop() end
local methods={SetScript=function(self,k,v) self[k]=v end,SetText=function(self,t) self.text=t end,
 GetText=function(self) return self.text end,CreateFontString=function() return CreateFrame() end,
 Enable=function(self) self.enabled=true end,Disable=function(self) self.enabled=false end}
function CreateFrame()
 local f=setmetatable({},{__index=function(_,k) return methods[k] or noop end})
 frames[#frames+1]=f
 return f
end
local clock=0
function GetTime() return clock end
function GetMoney() return 100000 end
function GetMoneyString(n) return tostring(n) end
AuctionHouseFrame={RegisterCallback=noop}
AuctionHouseFrameMixin={Event={BrowseSearchStarted=1}}
AuctionHouseUtil={}
local a,b={itemID=1},{itemID=2}
local rows={{itemKey=a,minPrice=20},{itemKey=b,minPrice=500},{itemKey={itemID=3},minPrice=501}}
local items={}
for i,p in ipairs({0,20,500,501,400}) do items[i]={itemKey=a,auctionID=i,buyoutAmount=p,quantity=1,containsOwnerItem=i==2} end
local bulk={{quantity=3,unitPrice=500},{quantity=2,unitPrice=150},{quantity=6,unitPrice=501}}
local calls,queries,cancel=0,0,0
local function yes() return true end
local complete=false
C_AuctionHouse={
 HasFullBrowseResults=function() return complete end,HasFullCommoditySearchResults=yes,HasFullItemSearchResults=yes,
 GetItemKeyInfo=function(k) return {itemName="Test",isCommodity=k==b} end,
 GetNumItemSearchResults=function() return #items end,GetItemSearchResultInfo=function(k,i) return items[i] end,
 GetNumCommoditySearchResults=function() return #bulk end,GetCommoditySearchResultInfo=function(k,i) return bulk[i] end,
 IsThrottledMessageSystemReady=yes,SendSearchQuery=function() queries=queries+1 end,
 PlaceBid=function() error("protected PlaceBid") end,
 StartCommoditiesPurchase=function() error("protected") end,
 ConfirmCommoditiesPurchase=function() error("protected") end}
local opened
function AuctionHouseFrame:SelectBrowseResult(row) opened=row end
dofile("WolfOfThrallStreet/BuyQueue.lua")
local browse={searchStarted=true,HookScript=noop,ItemList={getNumEntries=function() return #rows end,getEntry=function(i) return rows[i] end}}
local invalidate=WolfOfThrallStreetBuyQueue(browse,noop)
local panel,caption,box,scan,buy,skip,stop,status=unpack(frames)
local function tick() clock=clock+1 panel:OnUpdate() end
local function event(...) panel:OnEvent(...) end
box:SetText("0") scan:OnClick() tick() assert(queries==0 and scan.enabled)
box:SetText("5 silver") scan:OnClick() tick() assert(queries==0)
complete=true tick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",b) assert(not buy.enabled)
event("ITEM_SEARCH_RESULTS_UPDATED",a) tick() assert(calls==0 and buy.enabled)
buy:OnClick() assert(opened==rows[1] and scan.enabled)
local function restart()
 box:SetText("5s") scan:OnClick() tick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",a) tick()
end
restart() items[5].buyoutAmount=600 buy:OnClick() assert(calls==0 and scan.enabled)
restart() skip:OnClick() tick() event("COMMODITY_SEARCH_RESULTS_UPDATED",2) tick()
bulk[1].unitPrice=501 buy:OnClick() assert(not buy.enabled and scan.enabled) bulk[1].unitPrice=500
restart() invalidate() buy:OnClick() assert(calls==0)
restart() buy:OnClick() clock=clock+30 tick() assert(scan.enabled and calls==0)
function hooksecurefunc(frame,name,fn) frame[name]=fn end
local chosen
local item={HookScript=noop,IsVisible=yes,itemKey=a,ItemList={
 SetSelectedEntryByCondition=function(_,match,scroll)
  assert(scroll)
  for _,r in ipairs(items) do if match(r) then chosen=r return end end
 end,
 GetSelectedEntry=function() return chosen end}}
local comm={HookScript=noop,IsVisible=yes}
AuctionHouseFrame.ItemBuyFrame=item
AuctionHouseFrame.CommoditiesBuyFrame=comm
C_AuctionHouse.MakeItemKey=function(id) assert(id==2) return b end
frames={}
WolfOfThrallStreetBuyQueue(browse,noop)
panel,caption,box,scan,buy,skip,stop,status=unpack(frames,9,16)
item:SetItemKey(a)
items[5].buyoutAmount=400
box:SetText("5")
scan:OnClick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",a) tick()
assert(status.text:find("2 matching units") and status.text:find("900") and calls==0)
items[6]={auctionID=6,itemKey=a,quantity=1,buyoutAmount=1}
buy:OnClick() assert(chosen.auctionID==5 and stop.enabled and buy.enabled)
event("AUCTION_HOUSE_PURCHASE_COMPLETED",42) tick()
tick() assert(chosen.auctionID==5)
event("AUCTION_HOUSE_PURCHASE_COMPLETED",5) tick()
assert(chosen.auctionID==3 and chosen.buyoutAmount==500)
assert(calls==0 and status.text:find("Selected"))
stop:OnClick()
items={}
for i,price in ipairs({100,500,500,500,601}) do
 items[i]={auctionID=637097835+i,itemKey=a,buyoutAmount=price,quantity=1}
end
box:SetText("6") scan:OnClick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",a) tick()
assert(status.text:find("4 matching units") and status.text:find("1600"))
buy:OnClick()
for i=1,4 do
 assert(chosen.auctionID==637097835+i)
 event("AUCTION_HOUSE_PURCHASE_COMPLETED",chosen.auctionID) tick()
end
assert(scan.enabled and status.text:find("Bought 4") and status.text:find("1600"))
local popup,shown=nil,0
function StaticPopup_FindVisible(which) if which=="BUYOUT_AUCTION" then return popup end end
function StaticPopup_Hide(which) assert(which=="BUYOUT_AUCTION") popup=nil end
function AuctionHouseFrame:StartItemBuyout(id,cost)
 assert(not popup and id==chosen.auctionID and cost==chosen.buyoutAmount)
 shown=shown+1
 popup={data={auctionID=id,buyout=cost}}
end
local function prompts()
 scan:OnClick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",a) tick() skip:OnClick()
end
prompts()
for i=1,4 do
 assert(shown==i and popup.data.auctionID==items[i].auctionID)
 tick() assert(shown==i)
 popup=nil
 event("AUCTION_HOUSE_PURCHASE_COMPLETED",chosen.auctionID) tick()
end
assert(scan.enabled and not popup and shown==4)
prompts() popup=nil tick() tick() assert(shown==5 and scan.enabled)
prompts() stop:OnClick() assert(not popup and scan.enabled)
-- Canceling a popup generates no success event. A subsequent item change
-- during the deferred selection must also leave the next row untouched.
scan:OnClick() tick() event("ITEM_SEARCH_RESULTS_UPDATED",a) tick() buy:OnClick()
local original=chosen
tick() assert(chosen==original and chosen==items[1])
event("AUCTION_HOUSE_PURCHASE_COMPLETED",chosen.auctionID)
item:SetItemKey(b) tick() assert(chosen==original)
buy:OnClick() assert(calls==0 and not buy.enabled)
panel,caption,box,scan,buy,skip,stop,status=unpack(frames,17,24)
local selectedQty
comm.BuyDisplay={GetItemID=function() return 2 end,GetQuantitySelected=function() return selectedQty end}
AuctionHouseFrameMixin.Event.CommoditiesQuantitySelectionChanged="select"
function AuctionHouseFrame:TriggerEvent(e,q) assert(e=="select") selectedQty=q end
AuctionHouseUtil.AggregateSearchResultsByQuantity=function(id,q) assert(id==2) return q,1800 end
comm:SetItemIDAndPrice(2,150)
box:SetText("5")
scan:OnClick() tick() event("COMMODITY_SEARCH_RESULTS_UPDATED",2) tick()
assert(status.text:find("5 matching units") and status.text:find("1800"))
buy:OnClick() assert(selectedQty==5 and calls==0 and scan.enabled and status.text:find("Selected 5"))
selectedQty=nil
bulk={{quantity=562,unitPrice=24},{quantity=10,unitPrice=301}}
AuctionHouseUtil.AggregateSearchResultsByQuantity=function(id,q) assert(q==562) return q,13488 end
box:SetText("3") scan:OnClick() tick() event("COMMODITY_SEARCH_RESULTS_UPDATED",2) tick()
buy:OnClick() assert(selectedQty==562 and scan.enabled and calls==0)
print("Browse, item detail and commodity detail tests passed")
