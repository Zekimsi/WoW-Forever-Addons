# The Wolf of Thrall Street

Open **Buy** and search for an item or category. Try Available 1 to 5, Gold 1 to 5 and 50 in the discount box. The bounds include both endpoints. Leave a field blank to remove its limit.

Click **Available**, **Median / % off** or **Flip Outlook** to load remaining pages and sort them. Click again to reverse. Loading respects the auction house throttle. Purchases and reposts are manual.

## Features

- **Price-limited buy queue.** Review matching auctions, confirm each buyout with **Queue Prompts**, or fill a commodity quantity for Blizzard’s Buy button.
- **Quantity and price filters.** Set minimum and maximum stock counts or gold prices, or leave either end open.
- **Discount search.** Set a minimum percentage below the AHledger median and sort the biggest discounts first.
- **Flip Outlook.** Sort by estimated resale potential or show just one rating, such as Favorable or No margin.
- **Automatic page loading.** Sort by Available, Median / % off, or Flip Outlook to load the remaining results without scrolling.
- **Seven-day price chart.** Hover over an item to check recent prices and estimated margin when data is available.
- **Adjustable auction window.** Drag the window, widen the results, change the scale, or switch crowded tabs to a dropdown.

## Buy queue in 2.2.5

1. Open an item on the **Buy** tab. Enter a maximum price per unit. **5** or **5s** means five silver, **25c** means 25 copper and **2g** means two gold. The limit includes the exact price. It is not a total spending budget.
2. Click **Review** to check the matching quantity and total. For a broader search, use **Scan** on the results page, then **Open item** and review that item.
3. For individual auctions, choose **Queue Prompts** to open Blizzard’s confirmation for each matching auction. Check each price and click **Accept**. **Cancel** or **Stop** ends the queue. Alternatively, choose **Select Next** and use Blizzard’s **Buyout** button. The next qualifying row is selected after a successful purchase.
4. For commodities, choose **Fill Quantity**. Verify the current quantity and total in Blizzard’s window before clicking **Buy**. If prices change, review again.

## Screenshots

**Queue Prompts** opens Blizzard’s confirmation for each eligible auction. Here, a 2g limit includes boots listed at 1g 72s. Check the price before accepting.

![Nightshade Boots buyout confirmation and the queue review for a two-gold limit](WolfQueuePrompts.png)

**Fill Quantity** selects 253 potions at 30 copper each or less, totaling 66s 13c. The highlighted rows stop before the 44c tier. Click Buy only after checking the total.

![Five qualifying price tiers and 253 Minor Rejuvenation Potions selected in the Buy window](WolfFillQuantity.png)

*Each example pairs the review bar with the resulting in-game screen.*

![Auction results sorted by Flip Outlook with the rating menu open and width set to 135%](WolfMenu.png)

| Favorable listings only | Seven-day listing history and estimated margin |
| --- | --- |
| [![Filtered results showing only Favorable items](WolfFiltered.png)](WolfFiltered.png) | [![Hover panel showing Auctionator listing lows and estimated return after the auction cut](WolfHistory.png)](WolfHistory.png) |

## What changed in 2.1.1

The Width slider and Flip Outlook dropdown are visible again on the Buy tab. Both hide when you switch away from Browse Auctions.

## Filters

Use **All outlooks** in the upper-right corner to select **Favorable**, **Uncertain**, **Low**, **No margin** or **Unknown**. Select **All outlooks** again to keep your other filters, or use **Clear** to reset everything.

The discount filter matches AHledger's whole-number display. For example, a listing at 1 copper against a 1 gold median is 99.99% below the median. It displays as **100% under** and now passes a minimum of 100. The listing still costs 1 copper.

## Reading the results

- [AHledger](https://ahledger.com) supplies the median and estimated daily sales. Its browse column option controls the visible median and percentage. Discount filtering excludes items without a known median.
- Flip Outlook uses the lower of the current and seven-day medians when both exist. It assumes a 5% auction cut and excludes relisting costs. TSM market value and regional sales pace can fill gaps. Check item variants, competing listings and local demand before buying.
- Favorable requires a return of at least 25%, at least one estimated sale per day and at most two days of supply using recent local data. Unknowns sort last. These ratings are estimates.
- Hover a result for seven days of personal net sale prices by record date. AHledger takes priority over TSM auction records. If neither has sales, the chart can show Auctionator listing lows instead. Blank days have no observations.

## Controls

Drag the title bar to move the window. Width changes the browse view. Scale changes the entire window. Right-click either slider to reset it.

| Command | Action |
| --- | --- |
| /ahreset | Center the window |
| /ahscale 100 | Reset scale |
| /ahtabs | Switch between the dropdown and original tabs |
| /ahhistory | Toggle the hover panel |

## Installing

Exit WoW and extract the addon folder into _forever_/Interface/AddOns. Restart the client. Disable the older ForeverAvailableSort addon before enabling this version. To transfer settings while the client is closed, copy the old account SavedVariables file ForeverAvailableSort.lua to WolfOfThrallStreet.lua in the same directory if the new file does not exist yet. Keep the old file as a backup.

Run the simulated checks from the repository root with `lua5.1 tests/wolfofthrallstreet.lua`. Verify layout, paging, hover details and addon tab compatibility in game.
