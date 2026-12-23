-- Run with Lua 5.1 from the repository root.
local path = "WolfOfThrallStreet/"
for _, file in ipairs({"TabMenu.lua", "WolfOfThrallStreet.lua", "Insights.lua"}) do
    assert(loadfile(path .. file))
end
function CreateFrame()
    return {RegisterEvent=function() end, SetScript=function() end}
end
local now = 1000000
AHledgerAPI = {GetPrice=function(id)
    if id == 2 then return nil end
    return {median=10000, median7d=9000, soldPerDay=5, updated=now, snapshot=id==3}
end}
dofile(path .. "Insights.lua")
local score = WolfOfThrallStreetFlipCellMixin.Score
local row = {itemKey={itemID=1}, totalQuantity=2, minPrice=4000}
local best = score(row, now)
assert(best.rank==4 and best.supply==0.4)
assert(best.roi==(8550-4000)/4000)
row.totalQuantity=50
assert(score(row,now).rank==2)
row.minPrice=8600
assert(score(row,now).rank==1)
row.minPrice=4000
row.itemKey.itemID=2
assert(not score(row,now).rank)
row.itemKey.itemID=3
assert(not score(row,now).rank)
print("The Wolf of Thrall Street outlook tests passed")
