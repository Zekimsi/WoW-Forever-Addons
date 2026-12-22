# SummonScout 1.0.1 — player guide and FAQ

**World of Warcraft Forever · English client**  
[Download the ZIP](https://github.com/Zekimsi/WoW-Forever-Addons/raw/refs/heads/main/downloads/SummonScout-1.0.1.zip) · [First request](#your-first-request) · [Settings](#settings) · [FAQ](#faq) · [Troubleshooting](#troubleshooting)

Use SummonScout when you need a warlock to summon you. The recipient needs no addon. You choose a destination, submit a zone search in chat and decide whether to send requests. **Send to 3 will contact all three eligible players.** For one person, use a manual whisper instead.

## Installation

- **CurseForge app** — Once the release is listed, select your WoW Forever installation, search for **SummonScout** under Get More Addons and install it. If you cannot find it, use the ZIP above.
- **Manual** — Exit the game. Extract the ZIP and copy the inner `SummonScout` folder into the Forever installation's `Interface/AddOns` folder. Check for `Interface/AddOns/SummonScout/SummonScout.toc`. An extra folder such as `SummonScout-1.0.1` between AddOns and SummonScout prevents discovery.
- **Start** — Launch the Forever client, enable SummonScout in the character selection AddOns list and log in. Click the minimap icon or type `/sscout`. Drag the icon to move it. Disable older HyjalSummon or SummitSummon macros if you no longer use them.

## Your first request

The four illustrations below use **SummonScout's Lua code running in a test harness** with simulated controls and fictional players. The in-game appearance can differ. No real players were contacted.

### 1. Choose where you want to arrive

Type `Summit of E` and press Enter or click **Summit of Eternity / Mount Hyjal**. Use the mouse wheel or Prev and Next to browse. Esc dismisses the list. For a missing destination, edit the two fields directly.

- **Zone searched by /who** should contain `Mount Hyjal`.
- **Subzone or landmark in whisper** can say `Summit of Eternity flight path`. This tells the warlock exactly where to meet.

<img src="destination.png" width="540" alt="Test window with Summit of Eternity selected in the destination list">

### 2. Preview the price and run the search

Edit the whisper before searching. For example, enter `Hi! Could you summon me to {location} for 10g?`. With the flight path entered above, the preview reads “Hi! Could you summon me to Summit of Eternity flight path, Mount Hyjal for 10g?”

Click **Find warlocks**. Press **Enter in Blizzard chat** to submit the prepared command. If chat does not open, copy the command above the buttons, open chat, paste it and press Enter.

```text
/who z-"Mount Hyjal" c-"Warlock"
```

<img src="search.png" width="540" alt="Test window showing the generated Mount Hyjal Who command and Read Who list button">

### 3. Verify names before sending

Wait for the game's Who list to refresh. If the button still says **Read Who list**, confirm the new zone and class in the game first, then click it. Reading early can reuse stale results. Hover over **Send to N** to see the names. If the list is too large or any name looks wrong, click **Stop** and whisper a single player manually.

<img src="review.png" width="540" alt="Test window showing three eligible results and Send to 3">

### 4. Stop when someone offers

Click Send once. The first request starts immediately, followed by one every six seconds. Press **Stop**, close the window or type `/sscout stop` to cancel remaining requests. Already sent whispers cannot be recalled. **A reply alone does not stop the queue.** Joining a group stops a queue started solo.

<img src="stop.png" width="540" alt="Test window with two of three fictional players contacted and Stop highlighted">

Confirm the exact location and tip with the player. Accept the invitation and summon yourself. SummonScout does not pay gold or accept invitations.

## Settings

| Control | How it works |
|---|---|
| `/sscout` or `/summonscout` | Toggle the window. Closing cancels pending requests. |
| `/sscout stop` | Cancel a pending search or requests without closing the window. |
| `{location}` | Landmark followed by zone. With a blank landmark, only the zone appears. |
| `{zone}` and `{area}` | Insert the zone or the landmark separately. A blank area falls back to the zone. |
| Reset | Restore the original 5g whisper template. It leaves history and other settings intact. |
| Skip recent contacts | On by default. Click **10 min** to change to 5 minutes or back. Applies across destinations on that character. |
| Grouped thank-you | On by default. Uncheck the second box to disable it, including after you close the window. |

## FAQ

**Does the warlock have to install SummonScout?**  
No. They receive an ordinary whisper. They may be busy or unable to help. Respect declines and avoid repeated requests.

**Can I find only warlocks at a specific flight path?**  
The search covers the whole zone. The landmark appears in your message. Confirm the player is actually at the flight path before accepting. For a dungeon entrance, use the surrounding outdoor zone and put the entrance in the landmark field.

**Can I try the addon without whispering anyone?**  
Yes. Search and hover over the Send button, then press Stop. For a completely quiet test, disable the grouped thank-you first if you have recently sent requests.

**What if I am already grouped?**  
Current party and raid members are skipped. A queue started while grouped continues until finished or stopped. Stop it manually once you have a volunteer.

**Who gets the automatic thank-you?**  
While you are grouped, the first regular whisper from someone outside your group whom SummonScout contacted within 15 minutes can trigger one reply per request. It says “Thanks for getting back to me! I was able to find someone. Have a good one!” This can include unrelated messages and can happen with the window closed. Disable the checkbox if you are still looking while grouped.

**What information is saved?**  
The destination, template, options, minimap position, learned outdoor locations and recent contact records are stored per character. Contact records include names, time and reply status. The addon does not store chat transcripts. Records older than 24 hours are cleared on addon load. Manual whispers and other addons do not populate this history.

**Why did someone get skipped even though they never replied?**  
The cooldown tracks attempts, independent of delivery or response. You and your group members are excluded too. A finished count indicates attempts, not confirmed delivery.

**Can it find every player in a zone?**  
Only matching warlocks returned by the game are eligible. Server limits, throttling and the spelling of the zone can affect results. The English catalog includes 1,080 entries and learns outdoor names as you travel.

## Troubleshooting

| Symptom | What to do |
|---|---|
| No minimap icon | Try `/sscout`. If the command is unknown, verify the installation path, client and enabled addon list, then restart WoW. |
| Search does nothing | Press Enter in the game chat box. If necessary, paste the generated command manually. Avoid simultaneous Who searches. |
| Read Who list stays visible | Wait for fresh results in the Blizzard Who tab. Then click **Read Who list**. If still empty, check the zone and cooldown. |
| Search timed out or results expired | The search waits 60 seconds. A ready list has a separate 60-second lifetime. Run a fresh search. |
| Send is disabled after an edit | Changing the destination, message or recent-contact settings can cancel a pending search or queue. Search again after editing. |
| Message rejected | Use only the three supported placeholders, remove stray braces and shorten the expanded preview to 255 bytes or fewer. Special characters may take several bytes. |
| Protected SendWho error | Version 1.0.1 removed the direct call. Check for an older copy, reinstall 1.0.1 or newer and restart. If it persists, include the complete error in a bug report. |
| An update broke the addon | Run `/dump GetBuildInfo()`, note the addon version and describe which button failed. Remove player names and private chat before sharing logs. |

[Report a bug](https://github.com/Zekimsi/WoW-Forever-Addons/issues/new?template=bug.yml) · [Suggest a feature](https://github.com/Zekimsi/WoW-Forever-Addons/issues/new?template=feature.yml) · [Ask the community](https://github.com/Zekimsi/WoW-Forever-Addons/discussions)
