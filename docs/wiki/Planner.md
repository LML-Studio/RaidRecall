# Run a raid week in Forever

Each Monday-to-Sunday week has four ten-player Barrow Deeps teams, two twenty-player Hyjal Summit teams and one forty-player Onyxia team. Managers can add players manually. Install across the guild for [in-game signups and shared openings](../Guild.md).

## Install, update or roll back

1. Close the game. For an update, keep a backup of the previous **RaidRecall** folder and its per-character settings outside the AddOns directory.
2. Copy the [runtime folder](../../RaidRecall) into `_forever_/Interface/AddOns/`. Check for `AddOns/RaidRecall/RaidRecall.toc` directly inside it. A GitHub source archive has an outer repository folder. Only install the inner folder containing the manifest.
3. Start Forever, enable **Raid Recall**, log in and enter `/raidrecall`. Members see **Raid board**. Check the day and server time. The guild master assigns management access under **Raid board → Permissions**. Once authorized, select your team and **Manage team**. Unguilded planners can start in **Raid week**.

To roll back, close WoW, move just the new add-on folder outside AddOns and restore your previous copy if one exists. Keep per-character settings. This alpha keeps save format 1 from the first alpha. It cannot import the offline browser study. If a different save version is detected, return to a compatible build and keep a backup.

## Build a lineup

**Standards** groups teams by raid. **Ledger** puts them in time order. Select a team to open **Roster**. In any team view, choose a different team in the strip to keep working on the same task. Use the arrows beside the date range to change the week. Select **This week** to return.

To bring in existing sign-ups, choose **Paste list**. Use one full name per line, optionally followed by the role, class and specialization. Separate columns with commas or tabs. Omit the header. Here is a fictional example.

```text
Eris Vale, Tank, Warrior, Protection
Sela Ash, Healer, Shaman, Restoration
Tarin Grey, Ranged DPS
Aela Stone
```

Use English roles **Tank**, **Healer**, **DPS**, **Ranged DPS** or **Melee DPS**. Keep spelling consistent for classes and specializations. Split lists into at most 120 rows and fewer than 12,000 bytes per batch. Select **Preview list**. Review each page for skipped rows, same-day conflicts, seat numbers and bench assignments. **Edit list** returns to the input. **Add players** accepts the valid entries. Extra or incompatible sign-ups can go to the bench.

**Read group** offers a separate preview of characters the game can identify in your current group outside combat. Check missing names and roles. A preview cannot infer specializations or confirm attendance.

Drag a name onto another seat, or open the player and choose **Move / swap**. Use **Undo move** while the latest exchange is still eligible. A move closes the affected search. Undo restores its draft if the date, seats and players have stayed unchanged. Rearranging the plan leaves the live group unchanged.

## Fill an open seat

1. Choose a current or future date. In **Roster**, click an empty seat. Leave the name blank. Pick a role and optionally type the class and specialization. Choose **Save & recruit**.
2. Under **Recruitment**, verify team, date and seat. Edit the public announcement. A draft belongs to one opening. **Detach** pins that search in a smaller window. The large window hides. **Planner** restores the pinned week, team and seat. You can also reopen the main window independently with `/raidrecall`. When several drafts exist, the week view identifies the search it will resume.
3. **Review announcement** shows the draft and previous preparation. Choose one joined channel where recruitment is permitted, then **Open in chat**. Recheck the destination after changing zones. If channel or chat access is uncertain, use **Copy text** and select the recipient manually. Keep the message to one line and 240 bytes or fewer. Avoid commands, links and formatting.
4. Press **Enter in game chat** only when ready to post. A preparation time tells you when you opened or copied a draft. Check actual chat before repeating it. A zone change, reload or reconnect never posts an announcement.

To resume after a normal logout, sign back in on the same character. Check the selected week, then open the same team and seat. At the start of a new server week, unguilded planners and managers of all seven teams return to **Raid week**. Other members return to **Raid board**. Use the planner's week arrows for earlier records. Past dates are closed to recruitment.

### Bring back a guest

Switch **Guild member** to **Guest PUG** on a player's roster entry before check-in. Confirmed participation adds a visit. You can also use **Trusted PUGs** → **Record visit** for someone who already played. Verify the full name, date and role. Open the guest and choose **Mark trusted**. This shortlist is private to your character. Removing a guest clears their visits and trust flag while preserving roster and contact records.

Review matching former guests under **Recruitment**, or choose **Add candidate** for a new name. Check the last contact across teams, then choose **Whisper** to review a draft. Record their reply yourself. The add-on stores public drafts and contact details such as date, team, action and status. It does not log private conversations.

| Action | What changes |
| --- | --- |
| **Assign seat** | The person fills the planned vacancy. A 39/40 plan with 37 arrivals becomes 40/40 with 37 arrivals. |
| **Live invite** or **Review invite** → **Invite now** | Attempts a real invitation to your current group if the game permits it. Verify the current group and check whether the invitation arrived before retrying. |
| **+** beside the player's name | Checks that player in. The example now has 38 arrivals. |

## Check attendance and rotate the bench

**Next check-in** opens the next assigned player without a recorded arrival. **Present**, **Late**, **Partial** and **Left early** count as participation. The arrival count can therefore differ from the number currently online. **Unknown** clears a check-in. Confirming **Absent** reopens the assigned seat. To correct a mistake, return to that week, open **History** and choose **Correct**. Check the proposed change before restoring a player.

A full team can still have five reserves. Open **Bench** and select a reserve. Review the proposed swap on the right or use **Pick a seat** to choose yourself. Five damage dealers cannot automatically cover a healer opening. For a full lineup, the suggestion looks for an unchecked player of the same role. Review class and specialization before confirming.

Choose **Rotation** for an available player you asked to sit out. The next suggestion favors eligible reserves whose last relevant result on this team was a rotation, starting with the oldest outstanding date. A later played run ends that priority. **Volunteered** and simple moves grant no credit. The history keeps up to 32 records per player.

## Prepare another week

1. Open **Upcoming** while viewing the week you want to reuse. **Save all lineups** adds new starters and reserves to their respective standing pools. **Edit player pool** changes one team's regulars, reserves, day and server time. Use **Add** before **Save pool**. Each pool holds up to 80 names.
2. Choose a future week with the four shortcuts. **Prepare teams** copies missing lists. **Prepare this team** works on one team. Already prepared lists and existing lineups remain intact. New lists start with no replies or check-ins.
3. Use **Adjust this date** for a single exception or **Add from pool** for names added later. Removing and re-adding the same name on that date restores its reply. Set the time before outreach or check-in, when it can still change.
4. Choose a player and **Prepare whisper** for a single availability question. Check the recipient and send in chat yourself. Mark **Asked** after sending. **Mark asked** records people already contacted elsewhere. The selection starts empty. Review shared players individually.
5. Record **Available** or **Declined**. Use **Undo status** to return one person to the review list. Contact history remains. **Place available** previews compatible placements. Confirming adds regulars to eligible seats and reserves to the bench. This does not invite or check in players.

**Calendar** opens the game's own calendar when available. It does not create events or synchronize responses. The [guild board](../Guild.md) handles signups separately from the calendar, Discord and manual availability lists.

## Controls and recovery

- Toggle the planner with `/raidrecall` or assign **Toggle Raid Recall** under **Key Bindings**. If the add-on options category is available, it also opens the planner.
- Drag the horn or title to move either window. The planner also has a grip along its lower edge. Scroll over the title, use **− / +** or drag the lower right corner to resize. **Settings → Reset windows** restores automatic size and placement.
- Choose **Reduce motion**, **Mute sounds** or **Opaque windows** in **Settings**. The default language is English. **Auto** follows supported client locales. Some text remains English and glyph availability depends on the client font.
- If a detached search is closed or outdated, revisit **Recruitment** and detach a current vacancy. If a name appears on another team, check both dates before assigning it again.
- For a reproducible problem, [open an issue](https://github.com/LML-Studio/RaidRecall/issues) with the add-on version, client build and steps using fictional names. Keep saves, real rosters and chat private.

[Field guide](Home.md) · [Native checks](../Verification.md) · [Concept walkthrough](Concept.md)
