<!--
DOCUMENT INFORMATION
Document Name: README.md
Author: Bruno DELNOZ
Email: bruno.delnoz@protonmail.com
Version: v11.5.2
Date / Time: 2026-06-10 06:05
Project: ChatGPT Voice Flow
Short description: Runtime package for the ChatGPT Voice Flow browser extension v10 developer state-machine rebuild.
-->

# ChatGPT Voice Flow



## v11.5.2 — Strict DOM State + Loop Gate Fix

This version treats Read Aloud as active only while ChatGPT exposes a visible **Stop** item/control after Read Aloud starts. When Stop disappears and Read Aloud is available again, the flow returns to Response Ended / Waiting User Input.

Developer UI changes: **Next Step** was removed. The manual row now provides **Start Flow**, **Stop Flow**, and **Stop Read**.

## v11.4.8 — DOM-First State Resolver Fix

- Added an explicit **ChatGPT Response Ended** state between Writing and Read Aloud.
- Added an explicit **Waiting User Input** state after response end / read completion.
- Read Aloud is now a separate action after response end, not the natural next state after Writing.
- Current state detection prioritizes visible page evidence: thinking indicators, writing/generation indicators, final assistant `…` menu, active Read Aloud controls, then waiting input.
- Loop restart is allowed only after response end or after Read Aloud completion, never while ChatGPT is still thinking or writing.

## v11.4.6 — Developer State UI + Step 3 Guard Fix

- State-only Developer rows are display-only and no longer show No/Yes controls.
- The active current step uses a fluorescent green dot in the left step bullet.
- Watched/armed action steps keep a separate non-current watched style.
- Step 3 now enters a transcription-pending guard so the widget cannot fall back to Step 2 before Step 4/5.
- Manual state-forcing controls were removed; Current State is based on detection/runtime state.

## v11.4.4 — Read Aloud Menu Single-Shot Fix

This build fixes the repeated three-dot menu behavior during Step 8. Automatic Read Aloud now makes only one controlled menu attempt per assistant answer. It searches only the newly opened visible menu, never falls back to the whole page, and records a failed attempt for the current answer so it cannot spam the `…` button.

If the menu opens but the strict Read Aloud / Lire à voix haute entry is not found, the extension closes the menu, reports `Read aloud not found: single-shot skip`, and stops Step 8 for that answer.

## v11.4.3 — Read Aloud Strict State Fix

This build fixes the Step 8 phase boundary. Step 8 is now displayed as the current state only after a real Read Aloud click or while reading is active. The extension no longer marks Read Aloud as current just because the response looked stable.

It also hardens the Read Aloud selector. The automatic click refuses links, downloads, ZIP links, sandbox links, copy/share/feedback controls and unrelated menu entries. When the three-dot menu is opened, the extension only clicks a strict Read Aloud / Lire à voix haute menu item.

The assistant response stability delay is increased to better survive ChatGPT sequences such as thinking → writing → thinking → writing before Step 8 is allowed to run.

## v11.4.2 — Loop Restart Hard Gate Fix

This version fixes the unwanted automatic restart observed after Step 8 = NO and Step 9 = NO.

Expected Developer Full Flow behavior after this fix:

1. T.O.S. may trigger Step 3 only.
2. Step 5 may send automatically only if Step 5 is YES.
3. Step 8 is optional. If Step 8 is NO, Read Aloud is skipped.
4. Step 9 is now a hard gate. If Step 9 is NO, no automatic voice recording restart is allowed.
5. Changing any Developer step Yes/No cancels stale async restart jobs immediately.


## v11.4.0 — Developer Full Flow Chain Fix

This version fixes the Developer Mode runtime gates.

When Developer Mode is enabled, the legacy rows `Send Transcription`, `Read Aloud`, and `Start Transcription` are intentionally forced OFF. v11.4.0 now uses the Developer step Yes/No toggles as the runtime source of truth for automatic chaining.

Expected Developer Full Flow behavior:

1. Step 2 is voice recording in progress.
2. T.O.S. only triggers Step 3: request recorded voice-to-text transcription.
3. After ChatGPT writes the transcript into the composer, Step 5 sends it automatically when Step 5 is YES.
4. Steps 6 and 7 are visible response states while ChatGPT thinks/writes.
5. Step 8 starts Read Aloud automatically when Step 8 is YES and the answer is stable.
6. If Step 8 is NO and Step 9 is YES, Read Aloud is skipped and the flow loops after the stable answer.
7. Step 9 restarts voice recording only when Step 9 and Step 1 are YES.

ChatGPT Voice Flow is a local Brave / Chromium extension for controlling a ChatGPT Web voice workflow.

## v10.2.0 baseline

This version deliberately uses **v8.8.0 as code base**.

`v9.0.0` is not used as runtime base because it regressed during real testing. Its changelog is used only as a reference for corrections to preserve.

## v10.2.0 concept

The extension now exposes a Developer Mode based on workflow blocks and states instead of only a few Yes / No toggles.

Workflow blocks:

- Voice recording.
- Transcript / message.
- ChatGPT response.
- Loop / restart.

Developer workflow steps:

- Start voice recording for transcription.
- Voice recording in progress.
- Request recorded voice-to-text transcription.
- Write transcribed text to interface.
- Send transcribed text to ChatGPT.
- ChatGPT in thinking mode.
- ChatGPT in writing mode.
- ChatGPT in read aloud mode.
- Loop back to step 1.

## Normal mode

The existing Mini / Maxi widget behavior is preserved for now.

## Developer Mode

Developer Mode adds:

- a visible current workflow state;
- the four workflow blocks;
- the nine workflow steps;
- active bullets;
- per-step On / Off toggles;
- per-step Test buttons;
- a state-aware Stop button.

Developer Mode is intended for debugging the workflow before a future simplified user mode is rebuilt.

## Hard rules preserved

- Start Transcription set to No blocks automatic voice recording restart.
- T.O.S. only acts during voice recording / transcription.
- T.O.S. is a trigger, not a state.
- Next is state-aware.
- Stop is state-aware.
- Read aloud must be stopped before restarting the microphone.
- Thinking / writing must not restart the microphone unless explicitly and safely requested.
- Stale async jobs are invalidated through automation epochs.

## v10.2.0 update

- Manifest import bug fixed by using a short Manifest V3 description.
- Developer Mode now includes a step selector with `Run Selected` and `Set State`.
- Purpose: test any one of the 9 workflow steps without running the full loop.

## v10.2.0 — Developer Mode reset and T.O.S.-only trigger row

- Compact Developer Mode width for small screens.
- Legacy `Send Transcription`, `Read Aloud` and `Start Transcription` rows are hidden in Developer Mode.
- `T.O.S.` remains visible because it is the trigger for requesting recorded voice transcription.
- Developer step toggles now default OFF after version upgrade and must be enabled explicitly.
- State-only steps no longer expose a misleading `Test` action.
- Entering Developer Mode disables old auto Send/Read/Loop toggles and invalidates stale async jobs.


## v11.0.0 - Fast dev update workflow

This version adds a fast local update workflow for unpacked Brave extension testing.

User workflow:

1. Download the new runtime ZIP into `./.zip/`.
2. Run `./update-dev-version.sh --latest` from the repository root.
3. Click `Reload Ext` in Developer Mode.
4. If the widget disappears, click the Brave extension icon once.

Known local repository path used for this project:

`/mnt/data2_78g/Security/scripts/Projects_web/braveChatGPTVoiceFloWextension`

The updater script preserves `AGENTS.md`, `CLAUDE.md`, `.git`, `.zip` and `.old`.

## v11.1.0 — Developer Mode ON/OFF correction

- Developer Mode now starts enabled after upgrade.
- Each of the 9 workflow steps now has explicit `No` and `Yes` controls.
- Selected `Yes` is green; selected `No` is red.
- Missing Developer Mode step configuration is treated as OFF, not ON.
- Developer Mode width was reduced to save screen space.
- Legacy `Send`, `Read`, and `Start transcription` rows stay hidden in Developer Mode.
- `T.O.S.` remains visible as the useful trigger for step 3.

## v11.2.0 — Native Messaging Update Dev

Added a local developer-only update workflow.

The widget now includes an `Update` button in Developer Mode.

The button asks the background service worker to call the local Native Messaging host `be.noxoz.voiceflow.dev_updater`.

The host runs:

```text
./update-dev-version.sh --latest
```

After a successful update, the extension reloads and marks open ChatGPT tabs for refresh so the new runtime is loaded without the old content script staying alive.

First-time setup still requires:

```text
./update-dev-version.sh --install-native-host
```

This feature is developer-only and is not intended for final end users.

## v11.3.0 — Mini button instead of hide

The header dot no longer hides the widget.

It now switches the widget into a compact mini button.

The compact mini button displays `VF`.

Clicking `VF` restores the full widget.

This follows the mini-button behavior requested from the separate AutoSend reference extension while keeping the ChatGPT Voice Flow controls unchanged.

## v11.3.1 — Developer step button fix

This release fixes the Developer Mode panel used for live VoiceFlow debugging. Step `No` / `Yes` buttons now visibly update, enabled rows show a watched-state highlight, and state-only steps can be marked with a clickable `State` control. Manual Developer tests for start recording and loop restart can run without enabling the full automatic flow first.


## v11.4.6 Developer UI note

- State-only steps are display-only and no longer show No/Yes controls.
- The current detected step uses a fluorescent green dot.
- Step 3 now keeps the workflow in transcription-pending / transcript-write until composer text appears or send starts.

## v11.5.2 runtime note

- Current state is now strict DOM-first: Voice Recording, Text Written, Read Aloud Stop, Thinking, Writing, Response Ended, then Waiting User Input.
- Waiting User Input is never displayed while a real voice-recording control is visible.
- Step 10 is terminal when Step 11 Loop is OFF. Step 1 YES cannot restart the mic by itself.
- Only manual Start Flow / Test Step 1 can bypass the automatic loop gate.


## v11.5.1 runtime note

Full Flow OFF is a hard automation gate. Manual Developer Test buttons remain manual, but no automatic T.O.S., send/read chain, or loop restart runs while Full Flow is OFF.

The response state chain is now DOM-first: Thinking/Writing continues until the latest assistant message actions / three-dot menu are visible; then Response Ended is shown; if Read Aloud is OFF, the flow stops on Waiting User Input.
