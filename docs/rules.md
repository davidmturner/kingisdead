# The King Is Dead: Second Edition — Rules

Canonical rules reference for this project. This file restates every rule in the official rulebook, and adds nothing to them.

- **Source:** *The King Is Dead*, Second Edition, rulebook (12 pages). Osprey Games, 2020. Game design: Peer Sylvester. <https://ospreypublishing.com/media/3yxddtqg/tkid2_rulebook.pdf>
- **Wording:** Rules text is a close restatement of the rulebook. Flavour text is left out. Text in *italics* restates the rulebook's own italic clarifications and examples.
- **Designer clarifications:** The designer has since ruled on some points online. [Appendix D](#appendix-d-designer-clarifications) records those rulings, and they take precedence over the printed text where the two differ. Sections affected are marked **See D#**.
- **Not in the rulebook text:** The rulebook never lists which regions border each other. That is shown only on the board map. [Appendix A](#appendix-a-region-borders-read-from-the-board-map) records the borders as read from the map. It is marked as a reading of the map, not as rulebook text.

Section numbers (§) exist so that engine code comments can cite them.

---

## §1 Overview

The game is about political upheaval in medieval Britain. Three factions compete for the throne: the **Scottish**, the **Welsh** and the **English**.

Over the game, players resolve power struggles in the **eight regions** of the island. These decide which faction prevails and crowns the new monarch. The player who becomes the preferred candidate of the victorious faction wins.

Players play **action cards** to change the balance of power across the board. Each player has only **eight cards for the entire game**, so choosing when to play and when to wait is the key to victory.

Whenever a player takes an action, they **summon a follower to their court**. This raises their influence with one faction. Each follower taken strengthens the player's claim to be that faction's preferred ruler, but weakens that faction's ability to win power struggles.

Once each region has been claimed, the faction with the most regions takes control. The player with the most influence in that faction wins.

## §2 Components

| Component | Count | Detail |
|---|---|---|
| Follower cubes | 54 | 18 Scottish (blue), 18 Welsh (red), 18 English (yellow) |
| Control discs | 24 | 8 Scottish (blue), 8 Welsh (red), 8 English (yellow) |
| Instability discs | 3 | Black |
| Negotiation discs | 4 | White |
| Victory card | 1 | Double-sided: **Invasion** on one side, **Coronation** on the other |
| Region cards | 8 | One per region |
| Action cards | 32 | 4 sets of 8 |
| Cunning action cards | 12 | Marked with ✣ before and after the title. Advanced game only |
| Board | 1 | See §2.1 |
| Cloth bag | 1 | Used in setup |

### §2.1 Board

The board shows:

- **A. Regions of Britain.** There are eight: Moray, Strathclyde, Lancaster, Northumbria, Gwynedd, Warwick, Essex and Devon.
- **B. France.** Where the instability discs start.
- **C. Supply.** Where followers and control discs not in play are kept.
- **D. Numbered spaces.** Spaces 1 to 8 around the edge of the board. A region card is placed next to each.

### §2.2 Victory card

**Invasion side:**
- The winner is the player or team with the highest number of complete sets of followers.
- A set consists of one follower from each faction.
- Tiebreaker: the player who most recently played an action card.

**Coronation side:**
- The faction with the highest number of controlled regions is the most powerful.
- If two factions control the same number of regions, the faction that last won a power struggle is more powerful.
- Three spaces, numbered 1, 2 and 3, rank the factions by power.
- The player with the most followers of the most powerful faction in court wins.
- Tiebreakers: first, the player with the most followers of the second most powerful faction in court. Then the player who first played all their cards.

## §3 Setup

1. **Board.** Place the board in the middle of the table.
2. **Two-player game.** First return two followers of each faction to the box.
3. **Home regions.** Place two Scottish followers in **Moray**, two Welsh followers in **Gwynedd**, and two English followers in **Essex**.
4. **Followers.**
   1. Place all the remaining followers in the cloth bag.
   2. Randomly give each player two followers, placed in front of them. This is their **court**.
   3. Randomly place followers in each region so that there are **four followers per region**. *For Moray, Gwynedd and Essex, this means adding two more followers to the ones already placed there.*
   4. Place all the remaining followers into the **supply**.
   5. Return the cloth bag to the box.
5. **Discs.**
   1. Give each player a negotiation disc.
   2. Place all the control discs in the supply.
   3. Place all the instability discs in France.
6. **Cards.**
   1. Deal each player these eight action cards: Scottish Support, Welsh Support, English Support, Negotiate, Manoeuvre, Outmanoeuvre and two copies of Assemble.
   2. Do not use the cunning action cards.
   3. Shuffle the region cards and deal one **face up** next to each numbered space on the board.
   4. Place the victory card near the board, where it is easily accessible.
7. **Start player.** The player who most recently visited a castle is the start player.

### §3.1 Advanced game setup

If all players are familiar with the game and agree, they can play the advanced game:

1. Remove each player's **Scottish Support**, **Welsh Support** and **English Support** action cards and return them to the box.
2. Shuffle the cunning action cards and secretly deal each player **three** cards.
3. Return any unused cunning action cards to the box without looking at them.

*The rulebook's example four-player setup shows each player with eight cards, one negotiation disc and two followers in court. Each region holds four followers, the three instability discs are in France, and the supply holds the 24 control discs and the remaining followers.*

## §4 How to play

### §4.1 Turns

1. Play begins with the start player and moves **clockwise**.
2. On their turn, a player either **takes an action** or **passes**.
3. Play keeps going around the table, occasionally interrupted by power struggles, until the game ends.
4. **Taking an action:** the player plays a card from their hand and resolves its effect. After taking an action, they always summon a follower to their court (§4.4).
5. **Passing:** the player forfeits their turn for one round. When play comes back to them, they may take an action as normal or pass again.
6. **If all the players pass in sequence, a power struggle must be resolved** (§4.2).

### §4.2 Power struggles

1. **Find the contested region.** This is the region on the face-up region card in the **lowest-numbered** space around the board. *So the first power struggle is in the region next to space 1, the second in the region by space 2, and so on.*
2. **Check which faction has the most followers** in the contested region.
   - **One faction has the most:** place a control disc of that faction in the region. That faction now **controls** the region.
   - **A tie between factions, or no factions present:** the region becomes **unstable**. Place an instability disc in the region.
3. Return **all** the followers in that region to the supply.
4. *If there are three instability discs on the board, the game ends prematurely with a French invasion* (§5.2).
5. Flip the contested region's card **face down**.
6. Play continues as normal, with the **next player** taking their turn.

### §4.3 Taking actions

1. Actions place, move and remove followers across the board. They influence which faction gains control of each region in a power struggle.
2. To take an action, a player plays a card from their hand and resolves its effect. The effect of each card is given in §6 and §7.
3. **Actions do not have to affect the current contested region.**
4. **Controlled regions.** When resolving an action, a player can **never place or move followers into a controlled region**. A controlled region is one with a control disc or an instability disc. *Once a region's power struggle has been resolved, its allegiance is set for the game.*
5. **Discard pile.** After resolving an action, the player places the card face up on a discard pile in front of them, so that only the action just taken is visible. A player may always look at the other cards in their own discard pile, but cannot examine other players' discard piles.
6. **One use per card.** Once a card has been played, it cannot be used again. *So no player can take more than eight actions in a game.*

### §4.4 Summoning followers to court

1. Immediately after taking an action, the player **must** summon a follower to their court. To do so, they choose any follower in any region and place it in front of them.
2. They **can** choose a follower from a region that their action did not involve.
3. They **cannot** choose a follower from the supply. It must come from a region.

*Summoning a follower to court strengthens a player's claim to be a faction's chosen ruler when the game ends. But it can also change the outcome of the power struggle in that region.*

### §4.5 Partial actions

1. When resolving an action, a player must carry out its effect in full if they can.
2. If the effect cannot be resolved in full, they must resolve it as far as possible.
3. A player may still take an action even if they cannot carry out all or any of its effects.
4. They must still summon a follower to court.

## §5 Game end

### §5.1 Trigger

The game ends with either a **French invasion** or the **coronation** of a new ruler. Who wins depends on how the game ends.

- If **all three instability discs are on the board**, the game ends immediately with an **invasion**.
- If **all eight power struggles are resolved without an invasion**, the game ends with a **coronation**.

### §5.2 Invasion

1. **The winner is the player with the highest number of complete sets of followers in court.** A set consists of one follower from each faction (one Scottish, one Welsh and one English).
2. **Tie:** the tied player who most recently played an action card wins.

### §5.3 Coronation

1. Place the victory card, Coronation side up, in front of the players. In the spaces shown on the card, rank the three factions by power.
2. **Faction power:** the faction with the highest number of controlled regions is the most powerful. If two factions control the same number of regions, the faction that most recently won a power struggle is more powerful. *Which power struggle happened last can always be seen from the region cards around the board.*
3. **The winner is the player with the most followers of the most powerful faction in court.**
4. **Tie:** the tied player with the most followers of the **second** most powerful faction in court wins.
5. **Still tied:** the player who **first** played all their action cards wins. **See D1:** the designer has ruled that this means the tied player whose last action card was played earliest.

*Worked example in the rulebook: the Coronation card ranks the Welsh 1st, the Scots 2nd and the English 3rd. The Welsh are the most powerful faction, so the player with the most Welsh followers in court wins. If players were tied for the most Welsh followers, the tied player with the most Scottish followers in court would win.*

## §6 Action cards

Each player starts the basic game with these eight cards: Scottish Support, Welsh Support, English Support, Assemble (×2), Negotiate, Manoeuvre and Outmanoeuvre.

### §6.1 Scottish Support

- Place **two Scottish followers from the supply** into a region that **borders a region controlled by the Scots**.
- If there is **no control or instability disc in Moray**, the player may instead place the followers into a region **bordering Moray**.
- Both followers must go into the **same region**.
- If there are fewer than two Scottish followers in the supply, place as many as possible.

### §6.2 Welsh Support

- Place **two Welsh followers from the supply** into a region that **borders a region controlled by the Welsh**.
- If there is **no control or instability disc in Gwynedd**, the player may instead place the followers into a region **bordering Gwynedd**.
- Both followers must go into the **same region**.
- If there are fewer than two Welsh followers in the supply, place as many as possible.

### §6.3 English Support

- Place **two English followers from the supply** into a region that **borders a region controlled by the English**.
- If there is **no control or instability disc in Essex**, the player may instead place the followers into a region **bordering Essex**.
- Both followers must go into the **same region**.
- If there are fewer than two English followers in the supply, place as many as possible.

### §6.4 Assemble

- Place **a Scottish follower, a Welsh follower and an English follower from the supply** into any region or regions.
- The followers may go into the same region or into different regions.
- If the supply has no followers of a faction, do not place a follower of that faction. Still place followers of the other factions if possible.
- *Each player starts the game with two Assemble cards.*

### §6.5 Negotiate

- **Swap the positions of any two face-up region cards.** Place a negotiation disc on one of the cards swapped.
- Region cards that are face down, or that have a negotiation disc on them, cannot be swapped.
- If there are fewer than two eligible region cards to swap, this action has no effect.

### §6.6 Manoeuvre

- **Swap a follower in any region with a follower in any other region.**
- The two followers may be of the same faction. *This has no effect, but the player must still summon a follower to court.*
- If there is at least one swap the player can make, they must make one. If there is not, this action has no effect.
- **Anti-undo:** a player cannot use Manoeuvre to undo a Manoeuvre action taken by **another player**, **unless** at least one other action has been taken since the original Manoeuvre.

### §6.7 Outmanoeuvre

- **Swap a follower in any region with two followers in a bordering region.**
- The followers may be of the same faction.
- If there is at least one swap the player can make in full, they must make one.
- If there is not, they must swap a follower with a single follower in a bordering region.
- Otherwise, this action has no effect.
- **Anti-undo:** a player cannot use Outmanoeuvre to undo an Outmanoeuvre action taken by **another player**, **unless** at least one other action has been taken since the original Outmanoeuvre.

## §7 Cunning action cards (advanced game only)

### §7.1 Spy

- **Resolve the effect of an action card that is face up on top of another player's discard pile.**
- This action counts as an exact copy of the chosen action. The normal rules for partial actions apply.

### §7.2 Ambush

- **Place two Scottish followers from the supply into a region, then return a follower from that region to the supply.**
- All the effects of the action must be resolved in the same region. **See D11** for choosing the region.
- The follower returned to the supply may be one of the followers just placed.
- If there are fewer than two Scottish followers in the supply, place as many as possible.

### §7.3 March

- **Move two followers from a single region to a single bordering region.**
- Both followers must move to the same region.
- If there is at least one instance where the player can move two followers, they must do so.
- If there is not, they must move one follower if able.
- Otherwise, this card has no effect.

### §7.4 Plot

- **This action cannot be taken during the game.** **See D2, D3 and D12** for how Plot works at the end of the game.
- When deciding the winner of the game, reveal this card. **It counts as a follower of a faction of the player's choice.**
- If the game ends in a coronation and the player is **tied for support among the two most powerful factions**, they win the game. This supersedes the normal tiebreaker (the player who played all their action cards first).

### §7.5 Aid

- **Find the faction with the most followers in the supply. Place two followers of that faction into any region.**
- Both followers must go into the same region.
- If more than one faction has the same number of followers in the supply, choose one of the tied factions and place two followers of that faction.

### §7.6 Influence

- **Swap one English follower in any region with two non-English followers in another region.**
- The non-English followers can be of the same faction or of different factions.
- If there is at least one instance where the player can make the swap in full, they must do so.
- If there is not, they must swap one English follower with one non-English follower.
- Otherwise, this action has no effect.

### §7.7 Dispute

- **Swap a Welsh follower in any region with a non-Welsh follower in another region.**
- If there is at least one instance where the player can make the swap, they must do so.
- If there is not, this action has no effect.

### §7.8 Edict

- **Swap two Scottish followers in any region with two non-Scottish followers in a bordering region.**
- The non-Scottish followers can be of the same faction or of different factions.
- If there is at least one instance where the player can make the swap in full, they must do so.
- If there is not, they must swap one Scottish follower with two non-Scottish followers, or two Scottish followers with one non-Scottish follower.
- If they cannot do this, they must swap a Scottish follower for a non-Scottish follower.
- Otherwise, this action has no effect.

### §7.9 Resist

- **Place two non-Scottish followers from the supply into any region that borders a region controlled by the Scots.**
- If there is **no control or instability disc in Moray**, the player may instead place the followers into a region **bordering Moray**.
- Both followers must go into the same region.
- The non-Scottish followers can be of the same faction or of different factions.

### §7.10 Quell

- **Return a Welsh follower to the supply from any region that borders a region controlled by the Welsh. Then place two followers from the supply into that region.**
- If there is **no control or instability disc in Gwynedd**, the player may instead carry out this action in a region **bordering Gwynedd**.
- Both followers must be placed into the same region that the Welsh follower was taken from.
- The placed followers can be of the same faction or of different factions. One or both may also be Welsh.
- If there are no Welsh followers in an eligible region, just place two followers from the supply into an eligible region.
- Otherwise, this action has no effect.

### §7.11 Suppress

- **Return an English follower to the supply from any region that borders a region controlled by the English. Then return another follower to the supply from that region. Then place a follower from the supply into that region.**
- If there is **no control or instability disc in Essex**, the player may instead carry out this action in a region **bordering Essex**.
- The follower must be placed into the same region that both followers were taken from. The placed follower may also be English.
- If there are no English followers in an eligible region, just return another follower to the supply and place a follower from the supply into an eligible region.
- If there are no followers in an eligible region, just add a follower to an eligible region.
- Otherwise, this action has no effect.

### §7.12 Muster

- **Return a Scottish follower to the supply from any region that borders a region controlled by the Scots. Then place two followers from the supply into that region.**
- If there is **no control or instability disc in Moray**, the player may instead carry out this action in a region **bordering Moray**.
- Both followers must be placed into the same region that the Scottish follower was taken from.
- The placed followers can be of the same faction or of different factions. One or both may also be Scottish.
- If there are no Scottish followers in an eligible region, just place two followers from the supply into an eligible region.
- Otherwise, this action has no effect.

## §8 Playing with four players

### §8.1 Teamwork

1. With four players, play in **teams of two**. The player sitting opposite is a player's teammate.
2. Teammates may **not discuss tactics or strategies**, and must **not show each other their action cards**.
3. Play is the same as normal. All players summon followers to their own courts.
4. The game ends with an invasion or a coronation, but the outcomes are slightly different (§8.2, §8.3).

### §8.2 Invasion (four players)

1. Combine all the followers in both teammates' courts.
2. **The winning team has the highest number of complete sets of followers.** A set consists of one follower from each faction.
3. **Tie:** the team that most recently played an action card wins.

### §8.3 Coronation (four players)

1. Keep each player's followers separate from their teammate's.
2. Place the victory card Coronation side up and determine the power of the factions as in the normal game (§5.3).
3. **The player with the most followers of the most powerful faction in court wins, and so does their teammate.** *The uncrowned player becomes the power behind the throne.*
4. **Tie:** the tied player with the most followers of the second most powerful faction in court wins (with their teammate).
5. **Still tied:** the team that first played all its action cards wins. **See D1 and C10.**

---

## Appendix A: Region borders (read from the board map)

> **Not rulebook text.** The rulebook does not list region borders in words. These were read from the board map printed on page 3 of the rulebook, at high zoom. Check them against a physical board if one is available.

Two regions border each other when their shapes touch on the map. France is not a region and borders nothing for rules purposes.

| Region | Home of | Borders |
|---|---|---|
| Moray | Scots | Strathclyde |
| Strathclyde | — | Moray, Lancaster, Northumbria |
| Lancaster | — | Strathclyde, Northumbria, Gwynedd, Warwick |
| Northumbria | — | Strathclyde, Lancaster, Warwick, Essex |
| Gwynedd | Welsh | Lancaster, Warwick, Devon |
| Warwick | — | Lancaster, Northumbria, Gwynedd, Essex, Devon |
| Essex | English | Northumbria, Warwick, Devon |
| Devon | — | Gwynedd, Warwick, Essex |

That gives 13 borders in all.

Two of these touch only briefly on the map, and are the likeliest to be misread:

- **Northumbria–Essex**
- **Lancaster–Gwynedd**

## Appendix B: Points the rulebook leaves open

These are gaps or ambiguities in the rulebook text. They are recorded here so that they are decided on purpose, not by accident in code. The rulings this project adopted are in [Appendix C](#appendix-c-house-rulings).

1. **Three-player game.** The rulebook has special rules for two players (§3 step 2) and four players (§8), and none for three. It does not say outright that three players use the base rules unchanged, though nothing suggests otherwise.
2. **Supply runs out during setup.** Not addressed. The follower counts make it impossible in practice.
3. **No followers left in any region when summoning.** §4.4 says a player must summon a follower from a region, but does not say what happens if every region is empty.
4. **Negotiation discs.** Each player is given one (§3). Negotiate says to "place a negotiation disc on one of the cards you swapped" (§6.5). The rulebook does not say whose disc is used, or whether a player with no disc left may still play Negotiate. Each player has only one Negotiate card, so a player's own disc is enough in a basic game. With Spy (§7.1) a player could copy Negotiate a second time.
5. **"Controlled by the Scots/Welsh/English".** The Support cards (§6.1–§6.3) and the cunning cards in §7.9–§7.12 refer to a region "controlled by" a faction. §4.3 uses "controlled region" to mean any region with a control or instability disc. The faction-specific wording most naturally means a region holding that faction's control disc.
6. **Anti-undo (§6.6, §6.7).** The rulebook does not define exactly when an action counts as "undoing" an earlier one. The plainest reading is the same two followers swapped back between the same two regions.
7. **Plot (§7.4) in an invasion, and in four-player games.** The rulebook says Plot counts as a follower of a faction of the player's choice "when deciding the winner of the game". It gives Plot's special tiebreak only for a coronation.
8. **Second rank shared at a coronation.** §5.3 breaks a tie with "the second most powerful faction". Two factions that control no regions have no ranking between them, so there may be no single second faction.
9. **Every tiebreak fails.** Neither ending says what happens if the tied players are still tied after the last tiebreak. For example, nobody may have played all their cards, or nobody may have played a card before an invasion.
10. **"The team who first played all their action cards" (§8.3).** It is unclear whether a team has done so when one of its players has, or only when both have.
11. **Spy copying a Spy (§7.1).** Spy copies the card on top of another player's discard pile. The rulebook does not say what happens when that card is itself a Spy. Two Spies could then copy each other without end.
12. **Spy and the anti-undo rule (§6.6, §6.7, §7.1).** Spy "counts as an exact copy of the chosen action". The rulebook does not say whether the rule against undoing another player's Manoeuvre or Outmanoeuvre applies to a Spy that copies one.
13. **Which card Spy copies (§7.1, §4.5).** Designer clarification D7 says a region where an action can be carried out in full must be chosen. Nothing says whether Spy must likewise copy a card it can carry out in full.
14. **Edict's fallbacks (§7.8).** The full swap is with "a bordering region". The fallbacks (one for two, two for one, one for one) do not repeat the word "bordering".

## Appendix C: House rulings

> **Not rulebook text.** These are this project's rulings on the gaps in Appendix B. David adopted C1–C10 on 2026-12-17, and C11–C14 on 2026-12-18. Where a designer clarification (Appendix D) covers a point, it is noted here. The engine implements these, and its code cites them by number.

| # | Gap (Appendix B) | Ruling |
|---|---|---|
| C1 | Three-player game | Use the base rules unchanged. |
| C2 | Supply runs out during setup | Cannot happen with the real component counts. The engine treats it as an internal error. |
| C3 | No followers in any region when summoning | The summon is skipped. The card can still be played. *Confirmed by D4.* |
| C4 | Negotiate when the player has no negotiation disc | The swap still happens, and no disc is placed. This can only arise when Spy copies Negotiate. *Confirmed by D5.* |
| C5 | "Controlled by the Scots/Welsh/English" | Means a region holding that faction's control disc. Unstable regions do not count. |
| C6 | What counts as undoing a Manoeuvre or Outmanoeuvre | A different player's swap that exactly reverses the previous action's swap, restoring the earlier board, with no other action taken in between. A swap that moves the same followers somewhere else, or only partly reverses the earlier swap, is allowed. *Confirmed and extended by D6.* |
| C7 | Plot in an invasion, and in four-player games | **Replaced by D2:** Plot counts only in a coronation. In a four-player game it counts in its owner's court. |
| C8 | Second rank shared at a coronation (two factions control no regions) | Skip that tiebreak step and go on to the next one. |
| C9 | Every tiebreak fails | In a coronation, a tied player who never played an action card counts as having stopped playing earliest (D1). In an invasion, one counts as having played least recently. If tied players are still level after that, they share the win. |
| C10 | The last coronation tiebreak with four players | Following D1: the team whose most recent action card was played earliest wins. A player who never played counts as above (C9). |
| C11 | Spy copying a Spy | A Spy on top of a discard pile cannot be copied. If no other card can be, the Spy has no effect, and the player still summons a follower. |
| C12 | Spy and the anti-undo rule | A Spy that copies Manoeuvre or Outmanoeuvre counts as that card. It cannot undo another player's Manoeuvre or Outmanoeuvre, and a Manoeuvre or Outmanoeuvre cannot undo it, unless another action came in between. |
| C13 | Which card Spy copies | Spy may copy any eligible card, even one it cannot carry out in full. The copied card's own rules then decide how much of it happens. |
| C14 | Edict's fallbacks | Every fallback is still a swap with a bordering region. |

## Appendix D: Designer clarifications

> **Not printed rulebook text.** The designer, Peer Sylvester, answered these points on BoardGameGeek, posting as "Peerchen". They are taken from the RulesPal FAQ for this edition, <https://rulespal.com/the-king-is-dead-second-edition/faq>, which cites each BoardGameGeek post. The original posts could not be checked directly: BoardGameGeek refused automated access. David adopted D1–D10 on 2026-12-17. D11 and D12 were added on 2026-12-18, following his decision to honour the designer's rulings. Where they differ from the printed rules, they take precedence.

| # | Topic | Clarification | Source (BoardGameGeek thread / article, as cited by RulesPal) |
|---|---|---|---|
| D1 | Last coronation tiebreak (§5.3 step 5) | The winner is the tied player who stopped playing action cards earliest: the one whose last action card was played least recently. Cards left in hand do not matter. This differs from the printed wording. | 2552085 / 36602699 and 37554855. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/coronation-tie-after-followers-last-card) |
| D2 | Plot in an invasion (§7.4) | Plot counts only in a coronation. Its follower and its tiebreak do not apply in an invasion. | 2552085 / 36443271. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/plot-not-used-in-invasion) |
| D3 | Revealing Plot (§7.4) | Plot is revealed, not played. It does not count as an action card for any "played first" or "played last" tiebreak. | 2592068 / 36887479; 2639358 / 37840438. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/plot-reveal-not-a-played-card) |
| D4 | Summoning with no followers on the board (§4.4) | The card can still be played, and its effect resolved as far as possible. No follower is taken. | 3395365 / 45092247. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/summon-with-no-followers-on-map) |
| D5 | Spy copying Negotiate (§7.1) | Spy copies the full effect, including placing a negotiation disc, but only if the player has a disc left. | 2706254 / 38245484. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/spy-copies-negotiate-disc) |
| D6 | Undoing a swap (§6.6, §6.7) | Reversing the exact same swap is not allowed, because it restores the earlier board. Moving the same followers somewhere else is allowed. A 2-for-1 swap that moves one follower back while also moving another is allowed, because the board ends up different. | 2664247 / 37767293; 3010282 / 41541174 and 41541317. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/undo-manoeuvre-outmanoeuvre), [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/two-for-one-partly-undoes-swap) |
| D7 | Choosing where to resolve a partial action (§4.5) | A region where the whole action can be carried out must be chosen. Only if no region allows that may the action be resolved in part, and then in the region where the most can be done. | 3705933 / 47658856. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/partial-action-region-choice) |
| D8 | Playing a Support card with nowhere to place followers (§4.5, §6.1–§6.3) | The card can still be played, and a follower is still summoned. | 2609498 / 37109858. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/english-support-no-placement-still-play) |
| D9 | "A region bordering a controlled region" (§6.1–§6.3) | A region never borders itself. A faction's controlled region is not itself a valid target for its Support card. | 2650531 / 37611752. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/support-home-region-not-bordering-itself) |
| D10 | Moving a follower out of the last region (§4.2, §4.4) | A summon is still required after every action, even if it leaves the contested region empty. An empty region becomes unstable. | 2674743 / 37890669. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/last-follower-final-region) |
| D11 | Choosing Ambush's region (§7.2) | Ambush must be carried out in a region where all of it can be done. It may be resolved in part only when no region allows that, for example when the supply has no Scottish followers. | 2586554 / 36821318. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/ambush-must-pick-workable-region) |
| D12 | When Plot's tiebreak applies (§7.4) | Only when players are still tied after the followers of the two most powerful factions are compared. It then replaces the last tiebreak (D1). The Plot holder wins if they are among the tied players, however many there are. | 2639358 / 37666887. [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/plot-coronation-tiebreak-timing), [RulesPal entry](https://rulespal.com/the-king-is-dead-second-edition/faq/plot-holder-wins-several-tied) |
