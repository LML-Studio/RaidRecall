# Run guild signups

**WoW Forever · 0.1.0-alpha.3** · [Install or roll back](wiki/Planner.md#install-update-or-roll-back) · [Client trial checklist](Verification.md)

Install across the guild for in-game replies. You can still add people who use a signup sheet or play without Raid Recall. The controls below describe this source build. Two-client behavior in Forever still needs verification.

## Join a published team

1. Open `/raidrecall` and select **Raid board**. Choose the server week and team. The board covers this week and four more. An unpublished team has no shared counts.
2. Select a listed opening to fill in its role, class and specialization, or choose **Sign up**. Verify that you can actually play the role. Choose **Core**, **Bench** or **Either**. For open text, use the leader's spelling.
3. Select **Send signup**. Read the reply beside **My signup** on the board. Open that button to edit or withdraw. The application goes to the publishing character. It does not invite you to a live group.
4. If your plans change, use **Withdraw** and confirm. The leader reviews the seat manually. Contact them directly for a late change.

| Status | What to do |
| --- | --- |
| Queued | Your character saved the request. Both sides need to be online for delivery. **Retry sync** can reconcile when the leader returns. |
| Received | The leader's copy acknowledged the request. Wait for placement. |
| Core or Bench | A leader accepted the request. Attendance and the game invitation are separate. |
| Withdrawn or Declined | The leader's client recorded the outcome. If already assigned, ask the leader to review the roster. |

## Give someone access

The guild master opens **Raid board → team → Permissions**. Select the actual officer ranks for this guild. Search for a full name to delegate a team to an individual. **Save permissions** changes only this team. **All seven teams** asks again before replacing every team's rules. Delivery to other clients happens separately for each team.

A rank grant checks its index and title. Review grants after a rank change or character rename. To revoke access, remove both direct and inherited grants. The guild master always has access. Rank wording alone grants nothing. A member with just one assignment gets the planning tools on that team and the member view elsewhere. A confirmed unguilded character has a personal planner. In a guild, **Raid week → Ledger** requires access to all seven teams. A delegated leader uses **Raid board → team → Manage team**.

If access is still being checked, wait for the guild roster. When guild master and players are online together, try **Retry sync**. With no new policy available, a client relies on its last received rules and current roster. An offline client can miss a revocation. Use trusted delegates, verify the change on a second client and keep sensitive information out of public needs. Local Lua and saved settings are editable by the player. These controls coordinate cooperating clients and confer no game privileges.

[![Example rank and character assignments for Hyjal A](gallery/guild-permissions.png)](gallery/guild-permissions.png)

## Open and manage applications

1. Check the date in **Upcoming**. Choose **Manage team** from the board. Set a need on a blank seat with the role, class and specialization. Enter people without the add-on in **Roster** or [paste the signup sheet](wiki/Planner.md#build-a-lineup).
2. Return to **Raid board → Publish**. Check the date, counts and dungeon referral option. Publish only the intended team.
3. The publishing character reviews **Signups**. A matching vacancy is required for a core placement. A bench decision respects the player's preference. Open **Manual entry** for participants who contacted you separately.
4. **Update board** shares changes after you edit a plan. Keeping the publisher, date and time preserves applications. A different publisher, a rescheduled start or closing and reopening starts a new list. Coordinate a handover first. **Unpublish** closes that team's announcement.
5. A local roster, a published snapshot and the actual raid group can differ. Leave **Invite now** for the moment you intend to send a live game invitation.

## Check versions without repeated prompts

From a managed team select **Check versions**. Opening this panel, switching between **Guild** and **Live raid**, searching and paging read the local results. **Refresh** requests a check. The most recent positive version and its time stay visible after logout or silence. **No reply** means no answer arrived during the check. It cannot establish removal. Combat, disconnection, permissions, throttling and incompatible builds can also prevent a reply.

[![The offline player retains version 2.0 and the silent online player retains 1.5](gallery/guild-versions.png)](gallery/guild-versions.png)

- Each character shares a ten-minute minimum between guild, raid and returning-player checks. The reply limit is also ten minutes across requests from different leaders. Only a query accepted by the game starts a one-minute wait for that player's answer. Silence never triggers a retry. A queued check uses the ten-minute allowance even if the game later refuses transmission. The last confirmed version stays visible in that case.
- A known guild member coming back online may prompt a targeted version check. Returns are grouped for five seconds. Up to five known returnees receive private add-on queries, outside combat. The first roster snapshot, a reload and an idle window do not start a recurring sweep. Select **Settings → Check returning players → Off** to use manual checks only.
- **Guild reminder** opens one editable message to the whole guild. Review the destination and press Enter yourself. Silent players are never individually messaged by this feature.

## Refer a dungeon teammate

The publisher enables **Dungeon referrals** for that posting and the member enables the option in **Settings**. Both start off. A matching class and assigned role for this or next week's raid can produce a private suggestion after a supported completion event. A defeated boss alone cannot confirm completion. If needed, choose **Raid board → Dungeon referrals** after the run and confirm that you finished.

Review the name, interest and specialization yourself. **Prepare whisper** opens a draft for the selected player when chat permits. Press Enter to send or cancel. A recent party is held briefly in memory for up to ten minutes. Automatic prompts have a fifteen-minute cooldown. No dungeon record is added to the trusted guest list.

## What travels

| Scope | Data |
| --- | --- |
| Equipped guild members | Guild-master assignments, including designated names, scheduled teams, publisher, counts, role needs and referral flag |
| Applicant and publisher | Character identity supplied by the game, role, class, specialization, preference, receipt and decision |
| Version checks | Check identifier and responding version. The separate live raid check also accommodates equipped guests. |
| Local character | Private plans, manual attendance, recurring pools, contact history, guest list, most recent version evidence and pending requests. Recent raid version history is capped at 200 entries per guild. |

Raid Recall uses the [in-game add-on message channel](https://warcraft.wiki.gg/wiki/API%3AC_ChatInfo.SendAddonMessage). It relies on game-supplied sender identity and a complete local roster. At login or on reconnection, equipped clients can reconcile snapshots and retry pending applications automatically. Regular chat messages still require explicit review and sending. It never shares a serialized private planner or requires a web account. It cannot guarantee delivery while both clients are offline, and there is no shared multi-editor roster database. Keep one publishing character per team. A queued message can still fail in transit.

For a technical map see [Contributing](../CONTRIBUTING.md). The [client trial](Verification.md) covers missing messages, stale versions, private notes and permissions.
