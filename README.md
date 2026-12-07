# Quest Parley

A small World of Warcraft: Forever addon (`## Interface: 16001`) that replaces the quest and gossip windows with a conversation panel in the style of Guild Wars 2: the NPC speaks one line at a time, and you answer in your character's voice.

![Quest Parley: the NPC speaks a line at a time and you pick your reply](docs/screenshots/1-conversation.png)

| | |
|---|---|
| ![Quest offer with objectives and rewards](docs/screenshots/2-quest-offer.png) | ![Turning in, with a reply that fits the quest](docs/screenshots/3-turn-in.png) |
| Accepting a quest: objectives, rewards, "I'll do it." | Turning in: the reply fits what the quest asked for. |
| ![Quest completion with rewards](docs/screenshots/4-reward.png) | ![Gossip NPC with a quest and dialogue options](docs/screenshots/5-gossip.png) |
| Completing it, with the rewards shown. | Gossip NPCs list their quests and options as replies. |

## Using it

- **Talk to any NPC.** A panel opens across the lower third of the screen with the NPC's 3D portrait, their name, and their line typing out. The world stays visible and you can keep moving.
- **Quest text is split into lines**, one paragraph at a time (long paragraphs split between sentences). Answer "Go on." (or one of several variations, like "I'm listening." or "And then?") to hear the next line, "Just tell me what you need." to skip to the objectives, or "Not now." to leave.
- **Accepting:** after the story you ask "What do you need me to do?" and the NPC gives the objectives, with the rewards shown underneath. "I'll do it." accepts the quest. PvP-flagging quests say so in the reply.
- **Turning in:** hand the quest in with a reply that fits what it asked for ("Here, I've brought them.", "It's done. They're dead.", "Here's the coin."). If there's a reward choice, each item is its own reply ("I'll take Wolfhide Boots."). The selected choice's tooltip, with your equipped item beside it, shows above the panel as you move through them with the D-pad, arrow keys or mouse. Hover any icon in the reward row for its tooltip. Quests that cost money show the cost in the reply.
- **Gossip and multi-quest NPCs** list their quests and options as replies, with Blizzard's own icons. "Farewell." ends the conversation.
- **Controls:**
  - Gamepad: D-pad up/down to choose, A to answer, B to leave.
  - Keyboard: 1-9 to answer directly, up/down plus Space or Enter, Esc to leave.
  - Mouse: click a reply.
  - Pressing answer while a line is still typing finishes the line first. The typing follows Blizzard's "Instant Quest Text" setting.
- **It gets out of the way:** entering combat, opening another NPC window (vendor, trainer, flight master, mailbox, ...), a cinematic, dying or a loading screen closes the conversation and ends the NPC interaction, as Blizzard's windows do.
- `/qp off` (or `/questparley off`) brings back Blizzard's windows, `/qp on` returns to Quest Parley. The setting is saved.

## How it works

| File | Job |
|---|---|
| `Text.lua` | Your character's reply lines, and splitting NPC text into lines. |
| `Blizzard.lua` | The only file that touches Blizzard's frames: it unregisters `QUEST_GREETING`/`QUEST_DETAIL`/`QUEST_PROGRESS`/`QUEST_COMPLETE` from `QuestFrame` and `GOSSIP_SHOW` from `CustomGossipFrameManager`, so Blizzard's panels never open. |
| `Panel.lua` | The conversation panel: portrait (`PlayerModel` on `questnpc`/`npc`), typing (`SetAlphaGradient`, as Blizzard's quest frame does), the reward row, the reply list and input. |
| `Conversations.lua` | Turns each quest or gossip state into lines and replies, and calls the quest API directly (`AcceptQuest`, `CompleteQuest`, `GetQuestReward`, `C_GossipInfo.SelectOptionByIndex`, ...). |
| `Core.lua` | Events, saved variables, slash command. |

**Why taint should stay contained:** Quest Parley never shows, hides or calls into Blizzard's quest or gossip panels. They just never hear the events that open them. That means `ShowUIPanel` and the gamepad focus manager never run for them. Gamepad input comes through the panel's own `OnGamePadButtonDown`, not Blizzard's binding stack, which is what `SetPreferredGamepadInteractTarget` reads.

**In instances** NPC names are secret values (`UnitName` is `SecretWhenUnitNameIdentityRestricted`), so the name line has a fixed size and nothing is measured from it.

**If Quest Parley ever errors** while opening or advancing a conversation, it hands quest and gossip windows back to Blizzard until you `/reload` and prints a red message. Talk to the NPC again to get Blizzard's window.

**In combat** the conversation closes when combat starts. If you talk to an NPC while already in combat, the panel can't capture keys (`SetPropagateKeyboardInput` is restricted), so keys go to the game as normal and you answer with the mouse.

## About

MIT licensed. Built with help from Claude Code (AI); every change was reviewed and tested in game by me.

Fan-made; not affiliated with or endorsed by Blizzard Entertainment.
