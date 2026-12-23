-- Review listings and select them. Only Blizzard handles purchases.
local AH = C_AuctionHouse
local function parse(text)
    if text:match("^%s*%d+%s*$") then text=text.."s" end
    local n, unit = text:lower():match("^%s*(%d+)%s*(%a+)%s*$")
    local scale = ({g=10000,gold=10000,s=100,silver=100,c=1,copper=1})[unit]
    if n and scale and tonumber(n)>0 and tonumber(n)*scale<=100000000000 then
        return tonumber(n)*scale
    end
end

local function same(a,b)
    return a and b and a.itemID==b.itemID and (a.itemLevel or 0)==(b.itemLevel or 0)
        and (a.itemSuffix or 0)==(b.itemSuffix or 0)
        and (a.battlePetSpeciesID or 0)==(b.battlePetSpeciesID or 0)
end

local function plan(job)
    local key, limit = job.key, job.limit
    local count = job.bulk and AH.GetNumCommoditySearchResults(key.itemID) or AH.GetNumItemSearchResults(key)
    local eligible={}
    local best, units, cost = nil,0,0
    for i=1,count do
        if job.bulk then
            local r=AH.GetCommoditySearchResultInfo(key.itemID,i)
            if not r or not r.unitPrice or not r.quantity then return nil,"Missing price data" end
            if r.unitPrice>0 and r.unitPrice<=limit then
                if r.containsOwnerItem or r.containsAccountItem or (r.owners and r.owners[1]=="player") then
                    return nil,"Own listing in batch"
                end
                units=units+r.quantity
                cost=cost+r.unitPrice*r.quantity
            end
        else
            local r=AH.GetItemSearchResultInfo(key,i)
            if not r then return nil,"Missing auction data" end
            local price, q, id=r.buyoutAmount,r.quantity or 1,r.auctionID
            if id and not job.done[id] and same(key,r.itemKey) and price and price>0 and q>0
                and price<=limit*q and not r.containsOwnerItem and not r.containsAccountItem
                and not eligible[id] and (not job.snapshot or (job.snapshot[id]
                    and job.snapshot[id].cost==price and job.snapshot[id].q==q)) then
                local entry={id=id,q=q,cost=price,link=r.itemLink}
                eligible[id]=entry
                units=units+q
                cost=cost+price
                if not best or price*best.q<best.cost*q or (price*best.q==best.cost*q and id<best.id) then
                    best=entry
                end
            end
        end
    end
    if job.bulk and units>0 then return {q=units,cost=cost,units=units,total=cost} end
    if best then
        best.units,best.total=units,cost
        if job.detail and not job.snapshot then job.snapshot=eligible end
    end
    return best
end

local function install(browse,loadPages,detail)
    local selected
    local list=browse.ItemList
    local panel=CreateFrame("Frame",nil,browse,"BackdropTemplate")
    panel:SetSize(548,56)
    panel:SetPoint("TOPRIGHT",AuctionHouseFrame,"BOTTOMRIGHT",-4,-2)
    panel:SetFrameStrata("DIALOG")
    panel:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8"})
    panel:SetBackdropColor(.04,.03,.02,.97)
    local function label(x,y)
        local f=panel:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
        f:SetPoint("TOPLEFT",x,y)
        return f
    end
    label(9,-10):SetText("Max (s)")
    local box=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    box:SetSize(88,20)
    box:SetPoint("TOPLEFT",panel,"TOPLEFT",73,-6)
    box:SetAutoFocus(false)
    box:SetMaxLetters(16)
    box:SetScript("OnEscapePressed",box.ClearFocus)
    box:SetScript("OnEnterPressed",box.ClearFocus)
    local function button(x,w,text)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetSize(w,22)
        b:SetPoint("TOPLEFT",x,-5)
        b:SetText(text)
        return b
    end
    local scan, buy, skip, stop=button(171,75,detail and "Review" or "Scan"),button(250,146,"Select Next"),button(400,77,"Skip item"),button(481,61,"Stop")
    if detail=="item" then
        buy:SetWidth(100)
        skip:ClearAllPoints()
        skip:SetPoint("TOPLEFT",354,-5)
        skip:SetWidth(119)
        skip:SetText("Queue Prompts")
    elseif detail then skip:Hide() buy:SetWidth(223) end
    local status=label(9,-34)
    status:SetWidth(530)
    status:SetJustifyH("LEFT")
    local job
    local function reset(msg)
        local previous=job
        job=nil
        if previous and previous.promptID then
            local popup=StaticPopup_FindVisible("BUYOUT_AUCTION")
            if popup and popup.data and popup.data.auctionID==previous.promptID then
                StaticPopup_Hide("BUYOUT_AUCTION")
            end
        end
        buy:Disable()
        buy:SetText("Select Next")
        scan:Enable()
        skip:Disable()
        stop:Disable()
        box:Enable()
        status:SetText(msg or (detail and "This item only. Enter silver per unit (5 = 5s), or use 50c or 2g. Review shows the total." or "Enter silver per unit (5 = 5s), or use 50c or 2g. Scan checks filtered results."))
    end
    local function stage(name,msg)
        job.stage=name
        job.since=GetTime()
        buy:Disable()
        skip:Disable()
        stop:Enable()
        if msg then status:SetText(msg) end
    end
    local function advance()
        job.index=job.index+1
        local key=job.keys[job.index]
        if not key then
            if detail then
                reset(job.units==0 and "No eligible buyouts at or below your limit." or
                    ("Bought %d units for %s. Review again for new listings."):format(job.units,GetMoneyString(job.spent)))
                return
            end
            reset(("Finished. Bought %d units for %s. Skipped %d item types."):format(job.units,GetMoneyString(job.spent),job.skipped))
            return
        end
        job.key=key
        job.offer=nil
        stage("search",("Checking item %d of %d..."):format(job.index,#job.keys))
    end
    local function snapshot()
        local seen={}
        for i=1,list.getNumEntries() do
            local r=list.getEntry(i)
            if r and r.minPrice and r.minPrice>0 and r.minPrice<=job.limit and r.itemKey then
                local k=r.itemKey
                local id=table.concat({k.itemID,k.itemLevel or 0,k.itemSuffix or 0,k.battlePetSpeciesID or 0},":")
                if not seen[id] then
                    seen[id]=true
                    job.rows[k]=r
                    table.insert(job.keys,k)
                end
            end
        end
        if #job.keys==0 then reset("No matching buyouts at or below this limit.") else advance() end
    end
    local function showOffer()
        local o=job.offer
        local name=o.link or job.name
        stage("ready")
        if detail then
            status:SetText(("%d matching units   Total %s   Limit %s each"):format(o.units,GetMoneyString(o.total),GetMoneyString(job.limit)))
        else
            status:SetText(("%d/%d  %s x%d   Total %s"):format(job.index,#job.keys,name,o.q,GetMoneyString(o.cost)))
        end
        buy:SetText(not detail and "Open item" or job.bulk and "Fill Quantity" or "Select Next")
        buy:Enable()
        skip:Enable()
    end
    local function selectOffer()
        local key,o=job.key,job.offer
        if detail~="item" or not browse:IsVisible() or not same(selected,key) then reset() return end
        -- Use the same row-selection method as Blizzard's item refresh.
        -- Leave the button available if the user cancels a buyout.
        if not same(browse.itemKey,key) or not AH.HasFullItemSearchResults(key) then
            reset("Reopen the item and review again.") return
        end
        local function matches(row)
            return row and row.auctionID==o.id and row.buyoutAmount==o.cost
                and (row.quantity or 1)==o.q and same(row.itemKey,key)
                and not row.containsOwnerItem and not row.containsAccountItem
        end
        list:SetSelectedEntryByCondition(matches,true)
        if not matches(list:GetSelectedEntry()) then
            reset("Selection changed. Review again.") return
        end
        job.selectedID=o.id
        if job.prompts then
            -- Only open Blizzard's dialog. Its Accept button remains user-controlled.
            if StaticPopup_FindVisible("BUYOUT_AUCTION") or StaticPopup_FindVisible("PURCHASE_AUCTION_UNIQUE")
                or not AuctionHouseFrame.StartItemBuyout or o.cost>GetMoney()
                or (AuctionHouseUtil.IsAuctionIDUniqueShadowlandsCrafted and AuctionHouseUtil.IsAuctionIDUniqueShadowlandsCrafted(o.id)) then
                reset("Queue stopped. Review this listing manually.") return
            end
            AuctionHouseFrame:StartItemBuyout(o.id,o.cost)
            job.promptID=o.id
            buy:Disable()
            skip:Disable()
            status:SetText("Check Blizzard's price. Accept to continue or Cancel to stop.")
            return
        end
        status:SetText(("Selected x%d for %s. Verify the price, then click Buyout and confirm."):format(o.q,GetMoneyString(o.cost)))
    end
    local function results()
        local full
        if job.bulk then full=AH.HasFullCommoditySearchResults(job.key.itemID)
        else full=AH.HasFullItemSearchResults(job.key) end
        if not full then stage("more") return end
        local offer,err=plan(job)
        if err then reset(err..". Queue stopped.") return end
        if not offer then advance() return end
        job.offer=offer
        showOffer()
        if job.autoSelect then
            job.autoSelect=nil
            selectOffer()
        end
    end
    scan:SetScript("OnClick",function()
        if job then return end
        box:ClearFocus()
        local limit=parse(box:GetText())
        if not limit then reset("Use a positive whole number with g, s or c. Example: 5s") return end
        if detail and (not selected or not browse:IsVisible()) then reset("Reopen the item first.") return end
        if not detail and not browse.searchStarted then reset("Run an auction search first.") return end
        job={keys={},rows={},limit=limit,index=0,done={},spent=0,units=0,skipped=0}
        scan:Disable()
        box:Disable()
        if detail then
            job.detail=true
            job.keys[1]=selected
            advance()
            return
        end
        stage("pages","Loading all browse results...")
        loadPages()
    end)
    panel:SetScript("OnUpdate",function()
        if not job then return end
        local s=job.stage
        if s=="ready" then
            if job.promptID then
                local popup=StaticPopup_FindVisible("BUYOUT_AUCTION")
                if not popup or not popup.data or popup.data.auctionID~=job.promptID then
                    reset("Prompt closed. Review again to restart.")
                end
            end
            return
        end
        if GetTime()-job.since>(s=="pages" and 120 or 20) then
            reset("Search expired. Scan again.")
            return
        end
        if s=="settling" then
            -- Let Blizzard finish refreshing its selection after a successful buyout.
            if GetTime()-job.since<0.25 then return end
            local current=list:GetSelectedEntry()
            if current and current.auctionID~=job.offer.id then
                reset("Selection changed. Review again.") return
            end
            job.autoSelect=true
            results()
        elseif s=="pages" then
            if AH.HasFullBrowseResults() then snapshot() end
        elseif (s=="search" or s=="more") and AH.IsThrottledMessageSystemReady() then
            local k=job.key
            local info=AH.GetItemKeyInfo(k)
            if not info or not info.itemName then reset("Item data unavailable. Scan again.") return end
            job.bulk=info.isCommodity
            if detail and (not not job.bulk)~=(detail=="bulk") then reset("Reopen the item first.") return end
            job.name=info.itemName
            stage("waiting")
            if s=="search" then
                local bar=AuctionHouseFrame.SearchBar
                if not job.bulk and bar and bar.GetLevelFilterRange then
                    local lo,hi=bar:GetLevelFilterRange()
                    AH.SendSearchQuery(k,{},false,lo,hi)
                else
                    AH.SendSearchQuery(k,{},false)
                end
            elseif job.bulk then AH.RequestMoreCommoditySearchResults(k.itemID)
            else AH.RequestMoreItemSearchResults(k) end
        end
    end)
    buy:SetScript("OnClick",function()
        if not job or job.stage~="ready" then return end
        if GetTime()-job.since<0.35 then return end
        local o=job.offer
        if detail and (not browse:IsVisible() or not same(selected,job.key)) then reset() return end
        local current=plan(job)
        if not current or current.id~=o.id or current.cost~=o.cost or current.q~=o.q then
            reset("Listings changed. Scan again.") return
        end
        local key=job.key
        if not detail then
            local row=job.rows[key]
            reset()
            AuctionHouseFrame:SelectBrowseResult(row)
            return
        end
        if job.bulk then
            local display=browse.BuyDisplay
            if not display or display:GetItemID()~=key.itemID or not AH.HasFullCommoditySearchResults(key.itemID) then
                reset("Reopen this item and review again.") return
            end
            local qty,total=AuctionHouseUtil.AggregateSearchResultsByQuantity(key.itemID,o.q)
            if qty~=o.q or total~=o.cost then reset("Prices changed. Review again.") return end
            reset()
            AuctionHouseFrame:TriggerEvent(AuctionHouseFrameMixin.Event.CommoditiesQuantitySelectionChanged,qty)
            if display:GetQuantitySelected()==qty then
                status:SetText(("Selected %d for %s. Check the price and click Blizzard's Buy."):format(qty,GetMoneyString(total)))
            else
                status:SetText(("Enter %d in Quantity manually. Verify the total before buying."):format(qty))
            end
            return
        end
        selectOffer()
    end)
    skip:SetScript("OnClick",function()
        if not job or job.stage~="ready" then return end
        if detail=="item" then
            if GetTime()-job.since<0.35 or job.promptID then return end
            job.prompts=true
            selectOffer()
            return
        end
        job.skipped=job.skipped+1
        advance()
    end)
    stop:SetScript("OnClick",function() reset("Queue stopped.") end)
    local function invalidate()
        if job then reset("Search changed. Scan again.") end
    end
    if detail then
        local function selectItem(key)
            selected=key
            reset()
        end
        if detail=="bulk" then
            hooksecurefunc(browse,"SetItemIDAndPrice",function(_,id)
                selectItem(id and AH.MakeItemKey(id))
            end)
        else
            hooksecurefunc(browse,"SetItemKey",function(_,key) selectItem(key) end)
        end
    end
    browse:HookScript("OnHide",invalidate)
    AuctionHouseFrame:RegisterCallback(AuctionHouseFrameMixin.Event.BrowseSearchStarted,invalidate,panel)
    for _,e in ipairs({"ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED",
        "COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED",
        "AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR",
        "AUCTION_HOUSE_CLOSED","AUCTION_HOUSE_BROWSE_FAILURE"}) do panel:RegisterEvent(e) end
    panel:SetScript("OnEvent",function(_,e,id)
        if not job then return end
        local s=job.stage
        if e=="AUCTION_HOUSE_CLOSED" or e=="AUCTION_HOUSE_SHOW_ERROR" or e=="AUCTION_HOUSE_BROWSE_FAILURE" then
            reset("Queue stopped. Check auction status before restarting.")
        elseif s=="waiting" then
            if (job.bulk and (e=="COMMODITY_SEARCH_RESULTS_UPDATED" or e=="COMMODITY_SEARCH_RESULTS_ADDED") and id==job.key.itemID)
                or (not job.bulk and (e=="ITEM_SEARCH_RESULTS_UPDATED" or e=="ITEM_SEARCH_RESULTS_ADDED") and same(id,job.key)) then
                results()
            end
        elseif s=="ready" and e=="AUCTION_HOUSE_PURCHASE_COMPLETED" and id and id==job.selectedID then
            job.promptID=nil
            job.selectedID=nil
            job.spent=job.spent+job.offer.cost
            job.units=job.units+job.offer.q
            job.done[id]=true
            stage("settling","Selecting the next eligible auction...")
        end
    end)
    reset()
    return invalidate
end
function WolfOfThrallStreetBuyQueue(browse,loadPages)
    local cancel=install(browse,loadPages)
    local ah=AuctionHouseFrame
    if ah.ItemBuyFrame then install(ah.ItemBuyFrame,nil,"item") end
    if ah.CommoditiesBuyFrame then install(ah.CommoditiesBuyFrame,nil,"bulk") end
    return cancel
end
