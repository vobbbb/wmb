# WorldMarkBar (WMB)

WorldMarkBar (WMB) is a powerful and lightweight World of Warcraft addon that provides a unified, customizable bar for placing **World Markers** (ground flags) and **Raid Target Marks**. It is designed to streamline raid and dungeon management for leaders and assistants.

## Key Features

- **Unified Interface**: Quickly switch between World Markers (Flags) and Raid Target Marks.
- **Dedicated Buttons**: Includes quick-access buttons for **Ready Check** and **Pull Timers**.
- **Customizable Layout**: Drag and move the bar to your preferred position.
- **Minimap Support**: Easy access via a minimap icon using the included LibDBIcon library.
- **Combat Safe**: The UI intelligently handles combat restrictions.

## Usage Guide

### Mode Swapping
The bar has two main modes:
- **🚩 Flags Mode**: Place world markers on the ground.
- **🎯 Marks Mode**: Place target markers on your current target.

Click the **Mode Switcher** icon immediately before the markers to toggle between these modes outside combat.

In Flags mode, left-click a flag and click the ground to place it. Right-click a flag to remove it. Ground markers require a group, and in a raid only the leader or assistants can place them.

### Moving the Bar
1. Look for the **Drag Handle** (the icon on the far left).
2. **Left-Click and Drag** to move the bar anywhere on your screen.
3. You can lock/unlock the position via slash commands or the minimap icon.
4. Click the **H/V** button beside the drag handle to switch between horizontal and vertical layouts outside combat. The bar remembers your choice.

### Quick Actions
- **X Button**: Left-click to remove the mark from your target or, in Flags mode outside combat, the first active flag in bar order. Right-click to clear all marks of the current mode.
- **Ready Check**: Starts the game's ready check for your group or raid.
- **Pull Timer**: Right-click the clock to choose 5, 10, 15, or 30 seconds. Left-click to start the group countdown. The bar remembers your selection.

## Slash Commands

You can use `/wmb` or `/worldmarkbar` followed by these commands:

- `/wmb show`: Shows the bar.
- `/wmb hide`: Hides the bar.
- `/wmb lock`: Locks the bar in place.
- `/wmb unlock`: Allows moving the bar.
- `/wmb f` or `flag`: Switches to Flags mode.
- `/wmb m` or `mark`: Switches to Marks mode.
- `/wmb horizontal` or `/wmb vertical`: Changes the bar orientation outside combat and saves your choice.
- `/wmb minimap`: Toggles the minimap icon.

## Installation

1. Place the `wmb-main` folder in `World of Warcraft/_forever_/Interface/AddOns/`.
2. Verify that `wmb-main.toc` is directly inside `wmb-main`.
3. Restart WoW Forever and enable **WorldMarkBar (WMB)** in the AddOns list.

---
*Created by Vobbbb*
