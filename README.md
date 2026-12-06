# Parley

A small World of Warcraft: Forever addon (`## Interface: 16001`) that replaces the quest and gossip windows with a conversation panel in the style of Guild Wars 2: the NPC speaks one line at a time, and you answer in your character's voice.

## Using it

- **Talk to any NPC.** A panel opens across the lower third of the screen with the NPC's 3D portrait, their name, and their line typing out. The world stays visible and you can keep moving.
- **Quest text is split into lines**, one paragraph at a time (long paragraphs split between sentences). Answer "Go on." (or one of several variations, like "I'm listening." or "And then?") to hear the next line, "Just tell me what you need." to skip to the objectives, or "Not now." to leave.
- **Accepting:** after the story you ask "What do you need me to do?" and the NPC gives the objectives, with the rewards shown underneath. "I'll do it." accepts the quest. PvP-flagging quests say so in the reply.
- **Turning in:** "I have what you asked for." hands the quest in. If there's a reward choice, each item is its own reply ("I'll take Wolfhide Boots."). The selected choice's tooltip, with your equipped item beside it, shows above the panel as you move through them with the D-pad, arrow keys or mouse. Hover any icon in the reward row for its tooltip. Quests that cost money show the cost in the reply.
- **Gossip and multi-quest NPCs** list their quests and options as replies, with Blizzard's own icons. "Farewell." ends the conversation.
- **Controls:**
  - Gamepad: D-pad up/down to choose, A to answer, B to leave.
  - Keyboard: 1-9 to answer directly, up/down plus Space or Enter, Esc to leave.
  - Mouse: click a reply.
  - Pressing answer while a line is still typing finishes the line first. The typing follows Blizzard's "Instant Quest Text" setting.
- **It gets out of the way:** entering combat, opening another NPC window (vendor, trainer, flight master, mailbox, ...), a cinematic, dying or a loading screen closes the conversation and ends the NPC interaction, as Blizzard's windows do.
- `/parley off` brings back Blizzard's windows, `/parley on` returns to Parley. The setting is saved.

## How it works

| File | Job |
|---|---|
| `Text.lua` | Your character's reply lines, and splitting NPC text into lines. |
| `Blizzard.lua` | The only file that touches Blizzard's frames: it unregisters `QUEST_GREETING`/`QUEST_DETAIL`/`QUEST_PROGRESS`/`QUEST_COMPLETE` from `QuestFrame` and `GOSSIP_SHOW` from `CustomGossipFrameManager`, so Blizzard's panels never open. |
| `Panel.lua` | The conversation panel: portrait (`PlayerModel` on `questnpc`/`npc`), typing (`SetAlphaGradient`, as Blizzard's quest frame does), the reward row, the reply list and input. |
| `Conversations.lua` | Turns each quest or gossip state into lines and replies, and calls the quest API directly (`AcceptQuest`, `CompleteQuest`, `GetQuestReward`, `C_GossipInfo.SelectOptionByIndex`, ...). |
| `Core.lua` | Events, saved variables, slash command. |

**Why taint should stay contained:** Parley never shows, hides or calls into Blizzard's quest or gossip panels. They just never hear the events that open them. That means `ShowUIPanel` and the gamepad focus manager never run for them. Gamepad input comes through the panel's own `OnGamePadButtonDown`, not Blizzard's binding stack, which is what `SetPreferredGamepadInteractTarget` reads (the call that got blocked in AuctionLens).

**In instances** NPC names are secret values (`UnitName` is `SecretWhenUnitNameIdentityRestricted`), so the name line has a fixed size and nothing is measured from it.

**If Parley ever errors** while opening or advancing a conversation, it hands quest and gossip windows back to Blizzard until you `/reload` and prints a red message. Talk to the NPC again to get Blizzard's window.

**In combat** the conversation closes when combat starts. If you talk to an NPC while already in combat, the panel can't capture keys (`SetPropagateKeyboardInput` is restricted), so keys go to the game as normal and you answer with the mouse.

## Not yet verified in game

Everything was checked against Blizzard's Forever UI source and API dumps (names, argument counts, Lua 5.1 syntax), and the text splitting was run outside the game. Nothing has been run in the client. To check:

1. Gamepad: D-pad, A and B reach the panel. A doesn't also jump, and B doesn't also clear your target. If they do, the `OnGamePadButtonDown` return value isn't what blocks a press on Forever.
2. Closing the panel in gamepad mode gives no "blocked from an action" error. Check `Logs/taint.log` (`/console taintLog 1`, flushed on `/reload`).
3. The NPC's portrait frames their face well (`SetPortraitZoom(0.7)`), and the talk animation (ID 60) plays while a line types.
4. Gossip → quest transitions (pick a quest from a gossip NPC) stay in one panel without flicker.
5. Item-started quests (from a looted item) and auto-accepted quests open in the panel, and accepting works. Blizzard would normally put these in the objective tracker as a pop-up; Parley shows them right away instead.
6. Reward choice, quests that cost money, and multi-quest greeting NPCs.
7. Pulling a mob mid-conversation closes the panel with no error. Picking a vendor or flight option from gossip closes the panel as the new window opens.

## Install

Symlink this folder into the Forever `Interface/AddOns` folder as `Parley`.

Fan-made; not affiliated with or endorsed by Blizzard Entertainment.
