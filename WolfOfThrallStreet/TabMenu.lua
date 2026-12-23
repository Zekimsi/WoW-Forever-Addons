-- Keep the real tabs in their original layout for addons that anchor to
-- them or replace their click handlers (notably TradeSkillMaster).
local listener = CreateFrame("Frame")
local function install(ah)
    local selector = CreateFrame("Button", nil, ah, "UIPanelButtonTemplate")
    selector:SetSize(202, 26)
    selector:SetPoint("TOPLEFT", ah, "BOTTOMLEFT", 16, -1)
    local arrow = selector:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(20, 20)
    arrow:SetPoint("RIGHT", -4, 0)

    local menu = CreateFrame("Frame", nil, selector)
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true)
    menu:SetPoint("BOTTOMLEFT", selector, "TOPLEFT", 0, 2)
    local bg = menu:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.06, 0.045, 0.03, 0.98)
    menu:Hide()

    local rows, saved = {}, {}
    local hooked, pending
    local refresh
    local function schedule()
        if pending then return end
        pending = true
        C_Timer.After(0, function()
            pending = false
            refresh()
        end)
    end
    local function choose(row)
        menu:Hide()
        local tab = row.tab
        if tab and tab:IsShown() then tab:Click("LeftButton") end
        schedule()
    end
    local function restoreTabs()
        for tab, state in pairs(saved) do
            tab:SetAlpha(state.alpha)
            tab:EnableMouse(state.mouse)
            saved[tab] = nil
        end
    end
    refresh = function()
        if ForeverAvailableSortShowTabs then
            menu:Hide()
            selector:Hide()
            restoreTabs()
            return
        end
        local lib = LibStub and LibStub("LibAHTab-1-0", true)
        if lib and lib ~= hooked then
            hooked = lib
            hooksecurefunc(lib, "CreateTab", schedule)
            hooksecurefunc(lib, "SetSelected", schedule)
        end
        local count, current = 0, nil
        local function add(tab, active)
            if not tab:IsShown() then return end
            if not saved[tab] then
                saved[tab] = { alpha = tab:GetAlpha(), mouse = tab:IsMouseEnabled() }
            end
            tab:SetAlpha(0)
            tab:EnableMouse(false)
            count = count + 1
            local row = rows[count]
            if not row then
                row = CreateFrame("Button", nil, menu, "UIPanelButtonTemplate")
                row:SetSize(198, 24)
                row:SetScript("OnClick", choose)
                rows[count] = row
            end
            local name = tab:GetText()
            if not name or name == "" then name = tab.tabHeader or ("Tab " .. count) end
            if active then current = name end
            row.tab = tab
            row:SetText(name)
            row:SetEnabled(tab:IsEnabled() and not active)
            row:Show()
        end
        local selected = PanelTemplates_GetSelectedTab(ah)
        local state = lib and lib.internalState
        local extra = state and state.Tabs or {}
        local addonActive
        for _, tab in ipairs(extra) do
            if tab.frameRef and tab.frameRef:IsShown() then addonActive = tab end
        end
        for i, tab in ipairs(ah.Tabs) do add(tab, not addonActive and i == selected) end
        for _, tab in ipairs(extra) do add(tab, tab == addonActive) end
        for i = count + 1, #rows do rows[i]:Hide() end
        menu:SetSize(206, count * 25 + 7)
        for i = 1, count do
            local row = rows[i]
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -4 - (i - 1) * 25)
        end
        selector:SetText(current or "Auction House")
        selector:SetShown(count > 0)
    end
    selector:SetScript("OnClick", function()
        refresh()
        menu:SetShown(not menu:IsShown())
    end)
    menu:SetScript("OnShow", function(self) self:RegisterEvent("GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnHide", function(self) self:UnregisterEvent("GLOBAL_MOUSE_DOWN") end)
    menu:SetScript("OnEvent", function(self)
        if not self:IsMouseOver() and not selector:IsMouseOver() then self:Hide() end
    end)
    ah:HookScript("OnHide", function() menu:Hide() end)
    ah:HookScript("OnShow", schedule)
    hooksecurefunc(ah, "SetDisplayMode", schedule)
    SLASH_WOLFOFTHRALLSTREETTABS1 = "/ahtabs"
    SlashCmdList.WOLFOFTHRALLSTREETTABS = function()
        ForeverAvailableSortShowTabs = not ForeverAvailableSortShowTabs
        refresh()
    end
    schedule()
end

local function tryInstall()
    if AuctionHouseFrame and AuctionHouseFrame.Tabs then
        listener:UnregisterAllEvents()
        install(AuctionHouseFrame)
    end
end
listener:RegisterEvent("ADDON_LOADED")
listener:RegisterEvent("AUCTION_HOUSE_SHOW")
listener:SetScript("OnEvent", tryInstall)
tryInstall()
