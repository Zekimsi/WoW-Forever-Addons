# WoW Forever Addons

Each addon has its own folder. Copy only the folder containing its matching .toc file into the Forever client's Interface/AddOns directory.

## SummonScout 1.0.1

[Download the installation ZIP](https://github.com/Zekimsi/WoW-Forever-Addons/raw/refs/heads/main/downloads/SummonScout-1.0.1.zip) · [Illustrated guide and FAQ](docs/SummonScout.md) · [Quick reference](SummonScout/README.txt)

Open with `/sscout` or the minimap button. Choose a destination, click **Find warlocks**, submit the prepared **/who** command in chat and review the list before sending. Use **Read Who list** only after the results refresh. **Stop** cancels the queue.

## The Wolf of Thrall Street 2.2.5

[Download the installation ZIP](https://github.com/Zekimsi/WoW-Forever-Addons/raw/refs/heads/main/downloads/WolfOfThrallStreet-2.2.5.zip) · [Guide and upgrade instructions](docs/WolfOfThrallStreet.md)

Compare listings on the Buy tab before spending gold. Purchases and reposts are manual.

### Features

- **Price-limited buy queue.** Review matching auctions, confirm each buyout with **Queue Prompts**, or fill a commodity quantity for Blizzard’s Buy button.
- **Quantity and price filters.** Set minimum and maximum stock counts or gold prices, or leave either end open.
- **Discount search.** Set a minimum percentage below the AHledger median and sort the biggest discounts first.
- **Flip Outlook.** Sort by estimated resale potential or show just one rating, such as Favorable or No margin.
- **Automatic page loading.** Sort by Available, Median / % off, or Flip Outlook to load the remaining results without scrolling.
- **Seven-day price chart.** Hover over an item to check recent prices and estimated margin when data is available.
- **Adjustable auction window.** Drag the window, widen the results, change the scale, or switch crowded tabs to a dropdown.

### Screenshots

**Queue Prompts** opens Blizzard’s confirmation for each eligible auction. Here, a 2g limit includes boots listed at 1g 72s. Check the price before accepting.

![Nightshade Boots buyout confirmation and the queue review for a two-gold limit](docs/WolfQueuePrompts.png)

**Fill Quantity** selects 253 potions at 30 copper each or less, totaling 66s 13c. The highlighted rows stop before the 44c tier. Click Buy only after checking the total.

![Five qualifying price tiers and 253 Minor Rejuvenation Potions selected in the Buy window](docs/WolfFillQuantity.png)

*Each example pairs the review bar with the resulting in-game screen.*

![Auction results sorted by Flip Outlook with the rating menu open and width set to 135%](docs/WolfMenu.png)

| Favorable listings only | Seven-day listing history and estimated margin |
| --- | --- |
| [![Filtered results showing only Favorable items](docs/WolfFiltered.png)](docs/WolfFiltered.png) | [![Hover panel showing Auctionator listing lows and estimated return after the auction cut](docs/WolfHistory.png)](docs/WolfHistory.png) |


## Feedback

[Report a bug](https://github.com/Zekimsi/WoW-Forever-Addons/issues/new?template=bug.yml) · [Request a feature](https://github.com/Zekimsi/WoW-Forever-Addons/issues/new?template=feature.yml) · [Join Discussions](https://github.com/Zekimsi/WoW-Forever-Addons/discussions)

Search existing issues first. Include the addon version and game build with bugs. Remove character names and private chat from screenshots and logs.

## Patch reviews

The baseline is Forever 1.60.1.71542, interface 16001. The weekly GitHub Actions check compares the build published by [WoW Forever DB](https://wowfdb.com/zones/mount-hyjal/) with the reviewed baseline. A new build or an unavailable source fails the check for review. This third-party indicator may lag the game. Notifications depend on GitHub Actions settings.

1. Run `/dump GetBuildInfo()` in the live client. Check the version, build and interface number against the baseline and the addon's .toc.
2. Review UI and API changes. Run `lua5.1 tests/summonscout.lua` from the repository root. The simulated tests cannot establish in-game compatibility.
3. Test login, minimap, destination search, manual Who submission, group changes, cooldowns and cancellation in game with consenting players. Verify that protected calls remain absent.
4. Update affected files and the baseline after review. For changed addons, increment the version, rebuild the installation ZIP with its addon folder at the root, and run the checks before release.

For additional addons, add a sibling folder, its test and its download link. Keep character settings and logs out of Git.
