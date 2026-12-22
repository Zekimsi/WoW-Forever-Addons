SummonScout 1.0.1 | WoW Forever 1.60.1 | English client | Interface 16001

INSTALL
Extract the SummonScout folder into the Forever client's Interface/AddOns
directory. The path must end in AddOns/SummonScout/SummonScout.toc.
Restart the client. This addon runs independently of HyjalSummon and
SummitSummon. You can disable those if you no longer use them.

USE
Click the minimap icon (drag to reposition) or type /sscout.
Type part of a zone or landmark, then click a result or press Enter to
accept the highlighted match. The mouse wheel and Prev/Next browse results.
Esc in the search field dismisses the list. Edit either destination field
directly for a missing place. For a flight point you can type
"Summit of Eternity flight path" in the landmark field.

{location} expands to "landmark, zone" or just the zone. {zone} and {area}
also work. Reset restores the 5g template. Preview before sending.
Click Find warlocks. Press Enter in Blizzard chat to submit the prepared
/who command. If chat did not open, copy the command from the field above
the buttons, open chat, paste and press Enter. The addon listens for the
results. If the button still says Read Who list, verify that the Blizzard
Who tab shows the new results before using that button. This fallback reads
the current list, which can otherwise be stale. Nothing is sent until you
click Send. Searches cover the whole zone. The server cannot confirm
subzones or willingness to summon. Use the outdoor zone around a dungeon
entrance to find players outside. Results may be capped or throttled.
Avoid another /who search while waiting. The Blizzard Who panel can open.
Hover over Send for the list of names. Results expire in 60 seconds.
Only click Send once. Requests are 6 seconds apart. Close, Stop or
/sscout stop cancels pending requests. A new group stops a solo queue.
If already grouped when sending, existing group members are skipped.
Attempts do not guarantee delivery. Respect chat limits and player requests.

HISTORY AND REPLIES
The checkbox skips names this addon attempted within 10 minutes by default.
Click the interval button to switch to 5 minutes. Only SummonScout attempts
are tracked. Earlier macros, other addons and manual whispers are separate.
Saved per character at normal logout or UI reload. Records older than
24 hours are removed on login. No whisper transcripts are stored.
While grouped, any incoming regular whisper from a contacted player outside
your group within 15 minutes triggers one thanks per request, even if the
window is closed. This includes unrelated messages. Turn off the second
checkbox to disable that behavior. No invitations are accepted automatically.

SOURCES AND TESTING
English starter catalog derived from zone and area names at
https://wowfdb.com/zones/ (client data 1.60.1.71542), plus selected landmarks.
The addon learns additional outdoor names reported by your client. Names
may differ from Who results. Not every instance supports summons.
Tested using simulated Lua APIs. Live-client UI, chat rules, throttling
and server delivery require in-game verification.
