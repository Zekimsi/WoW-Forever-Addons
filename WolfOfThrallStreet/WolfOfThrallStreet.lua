local events = CreateFrame("Frame")

local function install(browse)
    local list = browse.ItemList
    local label = AuctionHouseUtil.GetHeaderNameFromSortOrder(Enum.AuctionHouseSortOrder.Quantity)
    local direction, quantityHeader, sortMode
    local flip = CreateFrame("Button", nil, list, "AuctionHouseTableHeaderStringTemplate")
    flip:SetText("Flip Outlook")
    flip:SetWidth(98)
    flip:Hide()
    local deal = CreateFrame("Button", nil, list, "AuctionHouseTableHeaderStringTemplate")
    deal:SetText("Median / % off")
    deal:SetWidth(146)
    deal:Hide()
    local button = CreateFrame("Button", nil, list)
    button:Hide()
    button:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2")

    local function medianFor(row)
        local id = row.itemKey and row.itemKey.itemID
        local lookup = AHledgerAPI and AHledgerAPI.GetMedian
        if not id or not lookup or not row.minPrice or row.minPrice <= 0 or
            (row.totalQuantity or 0) <= 0 then return end
        local median = lookup(id)
        if median and median > 0 then return median end
    end

    -- Sort the same records used for display, tooltips and row selection.
    -- Preserve the existing order among equal quantities.
    local function sortRows()
        local rows = browse.browseResults
        if not direction or not rows or #rows < 2 then return end
        local rank, scores = {}, {}
        local now = sortMode == "flip" and time()
        for i, row in ipairs(rows) do
            rank[row] = i
            if sortMode == "flip" then
                local score = WolfOfThrallStreetFlipCellMixin.Score(row,now)
                if score.rank then scores[row] = score end
            elseif sortMode == "discount" then
                local median = medianFor(row)
                if median then scores[row] = -row.minPrice / median end
            else
                scores[row] = row.totalQuantity or 0
            end
        end
        table.sort(rows, function(a, b)
            local x, y = scores[a], scores[b]
            if x == y then return rank[a] < rank[b] end
            if x == nil or y == nil then return y == nil end
            if sortMode == "flip" then
                if x.rank ~= y.rank then return direction*x.rank < direction*y.rank end
                if x.supply ~= y.supply then return direction*x.supply > direction*y.supply end
                if x.roi ~= y.roi then return direction*x.roi < direction*y.roi end
                return rank[a] < rank[b]
            end
            return direction * x < direction * y
        end)
    end

    local function updateArrows()
        flip.Arrow:Hide()
        deal.Arrow:Hide()
        if not quantityHeader then return end
        if direction then
            for _, column in ipairs(list.tableBuilder:GetColumns()) do
                local header = column:GetHeaderFrame()
                if header and header.Arrow then header.Arrow:Hide() end
            end
            local states = AuctionHouseSortOrderState
            local active = sortMode=="flip" and flip or sortMode=="discount" and deal or quantityHeader
            active:SetArrowState(direction == 1 and states.PrimarySorted or states.PrimaryReversed)
        else
            quantityHeader.Arrow:Hide()
        end
    end

    -- Blizzard pools headers and reuses them when the category changes.
    -- Move one click target without changing any pooled button scripts.
    local function bindHeader()
        button:Hide()
        deal:Hide()
        flip:Hide()
        quantityHeader = nil
        if not list.tableBuilder then return end
        local builder = list.tableBuilder
        local cols = builder:GetColumns()
        if #cols > 1 and cols[1]:GetHeaderFrame() then
            WolfOfThrallStreetFlipCellMixin.Attach(builder)
            local priceHeader = cols[1]:GetHeaderFrame()
            flip:SetParent(priceHeader)
            flip:ClearAllPoints()
            flip:SetPoint("TOPRIGHT",priceHeader,"TOPRIGHT",0,0)
            flip:SetPoint("BOTTOMRIGHT",priceHeader,"BOTTOMRIGHT",0,0)
            flip:Show()
        end
        for _, column in ipairs(list.tableBuilder:GetColumns()) do
            local header = column:GetHeaderFrame()
            if header and header.owner == browse and header.sortOrder == Enum.AuctionHouseSortOrder.Name
                and AHledgerAPI and AHledgerAPI.GetMedian then
                deal:SetParent(header)
                deal:ClearAllPoints()
                deal:SetPoint("TOPRIGHT", header, "TOPRIGHT", 0, 0)
                deal:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
                deal:Show()
            end
            if header and header.owner == browse and header:GetText() == label and not header.sortOrder then
                quantityHeader = header
                button:SetParent(header)
                button:ClearAllPoints()
                button:SetAllPoints(header)
                button:Show()
                updateArrows()
                return
            end
        end
    end

    -- Wait for each results event before requesting another page. Also
    -- account for requests made by Blizzard's scroll handler or other addons.
    local ticker, pendingSince, retries
    local function stopLoading()
        if ticker then ticker:Cancel() end
        ticker, pendingSince, retries = nil, nil, 0
    end
    hooksecurefunc(C_AuctionHouse, "RequestMoreBrowseResults", function()
        pendingSince = GetTime()
    end)

    local function loadNext()
        if C_AuctionHouse.HasFullBrowseResults() then
            stopLoading()
            return
        end
        if not list:IsVisible() or not C_AuctionHouse.IsThrottledMessageSystemReady() then return end
        if pendingSince then
            if GetTime() - pendingSince < 15 then return end
            if retries >= 2 then
                stopLoading()
                print("The Wolf of Thrall Street: Loading stalled. Click Available to retry.")
                return
            end
            retries = retries + 1
        end
        C_AuctionHouse.RequestMoreBrowseResults()
    end

    local function startLoading()
        if browse.searchStarted and not ticker and not C_AuctionHouse.HasFullBrowseResults() then
            retries = 0
            ticker = C_Timer.NewTicker(0.35, loadNext)
        end
    end

    -- Filter the display provider only. Blizzard still appends pages to
    -- the complete browseResults array and counts all rows for pagination.
    local minimum, maximum, goldMin, goldMax, discount, matches, outlook
    local function filtering()
        return minimum or maximum or goldMin or goldMax or discount or outlook
    end
    local function discountMatches(row)
        if not discount then return true end
        local median = medianFor(row)
        if not median or row.minPrice > median then return false end
        -- Match AHledger's whole-percent display, including its rounding at ties.
        local pct = (median - row.minPrice) / median * 100
        return tonumber(string.format("%.0f", pct)) >= discount
    end
    -- Compare the displayed minimum price in integer copper.
    local function readGold(field)
        local text = field:GetText():gsub(",", ".")
        if text == "" then return nil end
        local whole, fraction = text:match("^(%d*)%.?(%d*)$")
        if not whole or text == "." or #fraction > 4 then return -1 end
        return (tonumber(whole) or 0) * 10000 + tonumber((fraction .. "0000"):sub(1, 4))
    end
    local function priceMatches(row)
        if not goldMin and not goldMax then return true end
        local price = row.minPrice
        return row.totalQuantity > 0 and price and
            (not goldMin or (goldMin >= 0 and price >= goldMin)) and
            (not goldMax or price <= goldMax)
    end
    local originalEntry, originalCount = list.getEntry, list.getNumEntries
    local function filteredCount()
        matches = {}
        local now = outlook and time()
        for i = 1, originalCount() do
            local row = originalEntry(i)
            local q = row and row.totalQuantity
            if q and (not minimum or q >= minimum) and (not maximum or q <= maximum)
                and priceMatches(row) and discountMatches(row)
                and (not outlook or (WolfOfThrallStreetFlipCellMixin.Score(row,now).grade or "Unknown") == outlook) then
                matches[#matches + 1] = row
            end
        end
        return #matches
    end
    local function filteredEntry(i) return matches[i] end

    local function makeField(labelText, offset, isGold)
        local field = CreateFrame("EditBox", nil, browse, "InputBoxTemplate")
        field:SetSize(isGold and 48 or 38, 18)
        field:SetPoint("TOPLEFT", list, "BOTTOMLEFT", offset, -3)
        field:SetAutoFocus(false)
        field:SetNumeric(not isGold)
        field:SetMaxLetters(isGold and 12 or 9)
        local caption = field:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        caption:SetPoint("RIGHT", field, "LEFT", -9, 0)
        caption:SetText(labelText)
        return field
    end
    local low = makeField("Available", 65)
    local high = makeField("-", 122)
    local priceLow = makeField("Gold", 200, true)
    local priceHigh = makeField("-", 264, true)
    local under = makeField("% off", 364)
    under:SetWidth(31)
    under:SetMaxLetters(3)
    under:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Minimum percent below AHledger median")
        GameTooltip:AddLine("Uses AHledger's rounded percentage. 100 includes listings rounded to 100% under. Leave blank for all prices.", 1, 1, 1, true)
        if AHledgerAPI and AHledgerAPI.GetMedian then
            GameTooltip:AddLine(AHledgerAPI.CREDIT or "Prices from AHledger (ahledger.com)")
        else
            GameTooltip:AddLine("Enable AHledger to use this filter.", 1, 0.3, 0.3)
        end
        GameTooltip:Show()
    end)
    under:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local fields = {low, high, priceLow, priceHigh, under}
    local clear = CreateFrame("Button", nil, browse, "UIPanelButtonTemplate")
    clear:SetSize(46, 18)
    clear:SetPoint("LEFT", under, "RIGHT", 5, 0)
    clear:SetText("Clear")
    clear:Hide()
    local clearing
    local cancelQueue = WolfOfThrallStreetBuyQueue and WolfOfThrallStreetBuyQueue(browse,startLoading)
    local function updateRange(force)
        if clearing then return end
        local lo, hi = tonumber(low:GetText()), tonumber(high:GetText())
        local from, to = readGold(priceLow), readGold(priceHigh)
        local off = tonumber(under:GetText())
        if force ~= true and minimum == lo and maximum == hi and goldMin == from and goldMax == to and discount == off then return end
        if cancelQueue then cancelQueue() end
        discount = off
        local badDiscount = off and (off > 100 or not (AHledgerAPI and AHledgerAPI.GetMedian))
        under:SetTextColor(1, badDiscount and 0.25 or 1, badDiscount and 0.25 or 1)
        minimum, maximum = lo, hi
        goldMin, goldMax = from, to
        local invalid = lo and hi and lo > hi
        local badMax = to == -1 or (from and to and from > to)
        priceLow:SetTextColor(1, from == -1 and 0.25 or 1, from == -1 and 0.25 or 1)
        priceHigh:SetTextColor(1, badMax and 0.25 or 1, badMax and 0.25 or 1)
        high:SetTextColor(1, invalid and 0.25 or 1, invalid and 0.25 or 1)
        clear:SetShown(filtering() ~= nil)
        if filtering() then
            filteredCount()
            list:SetDataProvider(list.searchStartedFunc, filteredEntry, filteredCount, list.hasFullResultsFunc)
            if not invalid and not badMax and from ~= -1 and not badDiscount then startLoading() end
        else
            list:SetDataProvider(list.searchStartedFunc, originalEntry, originalCount, list.hasFullResultsFunc)
            matches = nil
            if not direction then stopLoading() end
        end
        list:Reset()
    end
    -- Keep the selector off the footer so the price boxes fit at minimum width.
    local selector = CreateFrame("Button",nil,AuctionHouseFrame,"UIPanelButtonTemplate")
    selector:SetFrameStrata("DIALOG")
    selector:SetShown(browse:IsVisible())
    browse:HookScript("OnShow",function() selector:Show() end)
    selector:SetSize(148,20)
    selector:SetPoint("TOPRIGHT",AuctionHouseFrame,"TOPRIGHT",-44,-4)
    selector:SetFrameLevel(AuctionHouseFrame:GetFrameLevel()+14)
    selector:SetText("All outlooks")
    local arrow = selector:CreateTexture(nil,"OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(16,16)
    arrow:SetPoint("RIGHT",-3,0)
    local menu = CreateFrame("Frame",nil,selector)
    menu:SetFrameStrata("DIALOG")
    menu:SetPoint("TOP",selector,"BOTTOM",0,-1)
    menu:SetSize(148,138)
    menu:Hide()
    local function choose(value)
        menu:Hide()
        outlook = value
        selector:SetText(value and ("Flip: "..value) or "All outlooks")
        updateRange(true)
    end
    for index,name in ipairs({"All outlooks","Favorable","Uncertain","Low","No margin","Unknown"}) do
        local option = CreateFrame("Button",nil,menu,"UIPanelButtonTemplate")
        option:SetSize(148,23)
        option:SetPoint("TOP",menu,"TOP",0,-23*(index-1))
        option:SetText(name)
        option:SetScript("OnClick",function() choose(index > 1 and name or nil) end)
    end
    selector:SetScript("OnClick",function() menu:SetShown(not menu:IsShown()) end)
    menu:SetScript("OnShow",function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnHide",function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnEvent",function(self)
        if not self:IsMouseOver() and not selector:IsMouseOver() then self:Hide() end
    end)
    browse:HookScript("OnHide",function() menu:Hide() selector:Hide() end)
    local function clearRange()
        clearing = true
        for _, field in ipairs(fields) do
            field:SetText("")
            field:ClearFocus()
        end
        clearing = false
        choose(nil)
    end
    clear:SetScript("OnClick", clearRange)
    for index, field in ipairs(fields) do
        field:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        field:SetScript("OnEscapePressed", clearRange)
        field:SetScript("OnTextChanged", updateRange)
        field:SetScript("OnTabPressed", function(self)
            local other = fields[index % #fields + 1]
            other:SetFocus()
            other:HighlightText()
        end)
    end

    -- Apply on release so the track stays under the cursor during a drag.
    local slider = CreateFrame("Slider", nil, browse)
    slider:SetSize(76, 18)
    slider:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", -42, -3)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(60, 150)
    slider:SetValueStep(5)
    slider:SetObeyStepOnDrag(true)
    slider:EnableMouse(true)
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    track:SetColorTexture(0.48, 0.37, 0.18, 1)
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:GetThumbTexture():SetSize(24, 24)
    local title = slider:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("RIGHT", slider, "LEFT", -6, 0)
    title:SetText("Scale")
    local percent = slider:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    percent:SetPoint("LEFT", slider, "RIGHT", 5, 0)
    slider:SetScript("OnValueChanged", function(_, value)
        percent:SetText(math.floor(value + 0.5) .. "%")
    end)
    local ah = AuctionHouseFrame
    local dragging, placing, queued
    ah:SetMovable(true)
    ah:SetClampedToScreen(true)
    ah:SetClampRectInsets(-8, 8, 0, -32)
    local function screenSize()
        local ratio = UIParent:GetEffectiveScale() / ah:GetEffectiveScale()
        return UIParent:GetWidth() * ratio, UIParent:GetHeight() * ratio
    end
    -- Store the window center as a fraction of the screen in each axis.
    local function restorePosition()
        local pos = ForeverAvailableSortPosition
        if not pos or dragging or placing or not ah:IsShown() then return end
        local width, height = screenSize()
        placing = true
        ah:ClearAllPoints()
        ah:SetPoint("CENTER", UIParent, "BOTTOMLEFT", pos.x * width, pos.y * height)
        placing = false
    end
    -- Blizzard may reposition double-wide panels after OnShow.
    local function queueRestore()
        if placing or dragging or queued or not ForeverAvailableSortPosition then return end
        queued = true
        C_Timer.After(0, function()
            queued = false
            restorePosition()
        end)
    end
    hooksecurefunc(ah, "SetPoint", queueRestore)
    local grip = CreateFrame("Frame", nil, ah)
    grip:SetPoint("TOPLEFT", ah, "TOPLEFT", 70, -3)
    grip:SetPoint("TOPRIGHT", ah, "TOPRIGHT", -40, -3)
    grip:SetHeight(22)
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function()
        dragging = true
        ah:StartMoving()
    end)
    local function finishDrag()
        if not dragging then return end
        ah:StopMovingOrSizing()
        ah:SetUserPlaced(false)
        local x, y = ah:GetCenter()
        if x and y then
            local width, height = screenSize()
            ForeverAvailableSortPosition = { x = x / width, y = y / height }
        end
        dragging = false
        restorePosition()
    end
    grip:SetScript("OnDragStop", finishDrag)
    grip:SetScript("OnHide", finishDrag)
    SLASH_WOLFOFTHRALLSTREETPOSITION1 = "/ahreset"
    SlashCmdList.WOLFOFTHRALLSTREETPOSITION = function()
        finishDrag()
        ForeverAvailableSortPosition = { x = 0.5, y = 0.5 }
        restorePosition()
    end

    local function applyScale(value)
        value = math.max(60, math.min(150, math.floor(value / 5 + 0.5) * 5))
        ForeverAvailableSortScale = value
        slider:SetValue(value)
        percent:SetText(value .. "%")
        AuctionHouseFrame:SetScale(value / 100)
        restorePosition()
    end
    slider:SetScript("OnMouseUp", function(self, mouse)
        applyScale(mouse == "RightButton" and 100 or self:GetValue())
    end)
    SLASH_WOLFOFTHRALLSTREETSCALE1 = "/ahscale"
    SlashCmdList.WOLFOFTHRALLSTREETSCALE = function(msg) applyScale(tonumber(msg) or 100) end
    local function restoreScale()
        applyScale(tonumber(ForeverAvailableSortScale) or 100)
    end
    AuctionHouseFrame:HookScript("OnShow", restoreScale)
    if AuctionHouseFrame:IsShown() then restoreScale() end
    local function selectSort(mode)
        direction = sortMode == mode and direction == -1 and 1 or -1
        sortMode = mode
        sortRows()
        updateArrows()
        list:Reset()
        startLoading()
    end
    button:SetScript("OnClick", function() selectSort("quantity") end)
    deal:SetScript("OnClick", function() selectSort("discount") end)
    flip:SetScript("OnClick", function() selectSort("flip") end)
    flip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Flip Outlook")
        GameTooltip:AddLine("Ranks by outlook, then fewer days of supply and higher return after fees. Unknowns stay last.",1,1,1,true)
        GameTooltip:AddLine("Estimate only. Hover an item for the assumptions.",1,.82,.3,true)
        GameTooltip:Show()
    end)
    flip:SetScript("OnLeave",function() GameTooltip:Hide() end)
    deal:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(sortMode=="discount" and direction == -1 and "Smallest discount first" or "Largest discount first")
        GameTooltip:AddLine("Loads all pages. Items without a median sort last.", 1, 1, 1, true)
        GameTooltip:AddLine(AHledgerAPI.CREDIT or "Prices from AHledger (ahledger.com)")
        GameTooltip:Show()
    end)
    deal:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(sortMode=="quantity" and direction == -1 and "Fewest first" or "Most first")
        GameTooltip:AddLine("Loads all pages of this search and sorts by quantity.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    hooksecurefunc(list, "UpdateTableBuilderLayout", bindHeader)
    hooksecurefunc(browse, "UpdateHeaders", updateArrows)
    hooksecurefunc(browse, "UpdateBrowseResults", function(_, added)
        pendingSince, retries = nil, 0
        if ticker and C_AuctionHouse.HasFullBrowseResults() then stopLoading() end
        if filtering() and not added then startLoading() end
        if direction or filtering() then
            if direction then sortRows() end
            list:DirtyScrollFrame()
        end
    end)
    local function clearSort()
        stopLoading()
        if direction then
            direction = nil
            browse:UpdateHeaders()
        end
    end
    hooksecurefunc(browse, "SetSortOrder", clearSort)
    AuctionHouseFrame:RegisterCallback(AuctionHouseFrameMixin.Event.BrowseSearchStarted, clearSort, events)
    events:SetScript("OnEvent", function(_, event)
        if event == "AUCTION_HOUSE_BROWSE_FAILURE" then
            stopLoading()
        else
            clearSort()
            clearRange()
        end
    end)
    events:RegisterEvent("AUCTION_HOUSE_BROWSE_FAILURE")
    events:RegisterEvent("AUCTION_HOUSE_CLOSED")
    bindHeader()
end

local function tryInstall()
    local browse = AuctionHouseFrame and AuctionHouseFrame.BrowseResultsFrame
    if browse and browse.ItemList then
        events:UnregisterAllEvents()
        install(browse)
    end
end
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:SetScript("OnEvent", tryInstall)
tryInstall()
