# WorldMarkBar (WMB)
<img width="324" height="34" alt="image" src="https://github.com/user-attachments/assets/ebe51ad1-af55-424a-b732-bfcb9a07bbc4" />

=================

WorldMarkBar (WMB) is a World of Warcraft addon that unifies two common marking tools into a single, compact bar:

- F (Flags): World Markers / ground markers placed at the cursor position.
- M (Marks): Raid Target Icons applied to the current target.

A single switch button allows you to change modes instantly.

--------------------------------------------------
Features
--------------------------------------------------

- Horizontal, draggable bar with:
  - ≡ Drag handle to move the bar.
  - F / M mode switch button.
  - Buttons 1–8 for markers.
  - X clear button (context-sensitive).
- Persistent settings via SavedVariables:
  - Position
  - Visibility
  - Lock state
  - Mode (F / M)
- Correct icon remapping in Flag mode so the displayed icon matches the actual world marker created by /wm.
- Combat-safe behavior:
  - Secure macros are not reassigned during combat.
  - Macros are automatically reapplied when combat ends.

--------------------------------------------------
Installation
--------------------------------------------------

1. Download and extract the addon.
2. Copy the folder `WorldMarkBar` to:

   Retail:
   World of Warcraft/_retail_/Interface/AddOns/

3. Restart the game or type `/reload`.
4. Enable the addon from the AddOns menu if needed.

--------------------------------------------------
Usage
--------------------------------------------------

Bar Controls
------------

≡ (Drag Handle)
- Drag to move the bar (must be unlocked).

F / M (Mode Switch)
- F = Flags (World Markers)
- M = Marks (Raid Target Icons)

Buttons 1–8
- Mode F:
  Places a world marker at the cursor position.
  Macro used: /wm N

- Mode M:
  Sets a raid target icon on the current target.
  Macro used: /tm [@target,exists] N

X (Clear Button)
- Mode F:
  Clears all world markers.
  Macro used: /cwm 0

- Mode M:
  Clears the raid target icon from the current target.
  Macro used: /tm [@target,exists] 0

--------------------------------------------------
Slash Commands
--------------------------------------------------

/wmb show      - Show the bar
/wmb hide      - Hide the bar
/wmb lock      - Lock the bar position
/wmb unlock    - Unlock the bar position
/wmb f         - Switch to Flags mode
/wmb m         - Switch to Marks mode

--------------------------------------------------
Permissions & Notes
--------------------------------------------------

World Markers (Flags):
- Placing or clearing world markers requires appropriate permissions.
- In raids, you must be Raid Leader or Assistant.
- If the buttons do nothing, verify your permissions.

Combat Restrictions:
- World of Warcraft restricts changes to secure buttons during combat.
- WMB will update icons immediately but will defer macro changes until combat ends.

--------------------------------------------------
Addon Structure
--------------------------------------------------

WorldMarkBar.toc
- Addon metadata and SavedVariables definition.

WorldMarkBar.lua
- Core addon logic:
  - SavedVariables and defaults
  - Frame and button creation
  - Mode handling (F / M)
  - Secure macro assignment
  - Layout logic
  - Slash commands
  - Event handling

--------------------------------------------------
Troubleshooting
--------------------------------------------------

Clear button in Flags mode does not work:
- Ensure you have raid permissions.
- Try outside of combat.

Clear button in Marks mode does not work:
- Ensure you have a valid target selected.
- Try outside of combat.

The bar cannot be moved:
- Run /wmb unlock.

--------------------------------------------------
License
--------------------------------------------------

Free for personal use.
If redistributed, please keep attribution and the addon name intact.
