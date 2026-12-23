# WoW Forever Addons

Each addon has its own folder. Copy only the folder containing its matching .toc file into the Forever client's Interface/AddOns directory.

## SummonScout 1.0.1

[Download the installation ZIP](https://github.com/Zekimsi/WoW-Forever-Addons/raw/refs/heads/main/downloads/SummonScout-1.0.1.zip) · [Illustrated guide and FAQ](docs/SummonScout.md) · [Quick reference](SummonScout/README.txt)

Open with `/sscout` or the minimap button. Choose a destination, click **Find warlocks**, submit the prepared **/who** command in chat and review the list before sending. Use **Read Who list** only after the results refresh. **Stop** cancels the queue.

## The Wolf of Thrall Street 2.1.0

[Download the installation ZIP](https://github.com/Zekimsi/WoW-Forever-Addons/raw/refs/heads/main/downloads/WolfOfThrallStreet-2.1.0.zip) · [Guide and upgrade instructions](docs/WolfOfThrallStreet.md)

Filter auction listings by Flip Outlook, quantity, price and rounded discount from AHledger's median. Click **Flip Outlook** to rank results, then hover an item to review sales history and estimated margins. All purchases are manual.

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
