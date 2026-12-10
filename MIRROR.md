# Mine-imator KURG v1 - temporary keyframe highlights

This Windows test build includes the existing KURG mirror, paste replacement/undo fix,
default project tempo preference, and original upstream credits plus KURG: @Kurg12.

- Normal and flipped paste temporarily color every pasted key green, including replacements.
- Undoing a paste colors only restored overwritten keyframes amber.
- Redoing a paste colors its keys green again. Other undo actions do not add highlights.
- Clicking or selecting a highlighted key clears its color. Automatic paste/history selection
  happens before feedback is applied, so it does not instantly erase the new highlight.
- Preferences > Program > Keyframe highlight duration (seconds) defaults to 3; range 0-30.
  Zero disables the highlight. The preference persists with the normal application settings.
- Keyframe colors are transient editor feedback, not saved animation data or render effects.

Open Mine-imator-KURG.exe in this folder. The app uses its own Data folder and preferences.
It does not replace the installed app, personal projects, rigs, settings or activation.

38 source checks and native compilation passed. The checks cover the existing mirror,
paste/undo/redo, preference persistence, highlight expiry, selection clearing, and zero duration.
Native visual verification of the new colors, timer and preference is still pending.
Try normal and flipped paste over several existing keys, then Undo and Redo. Confirm only
the affected keys change color, that they expire, and that clicking clears a selected key.
Change the duration, restart, and verify the preference persists.

Source base: Simply Upscaled 1.0.14.0, db4b54996dce297214f2733d986092e0247346ea.
https://github.com/YogaindoCR/Mine-imator-2.0.2-Simply-Upscaled-Build

The source archive contains changed files and a patch against that base. Apply it to a
matching checkout, run node tests/verify_branding.cjs, then follow CppProject/BUILD.md.
The configured local Build-KURG.cmd also builds the current workspace and stages a test app.
No private projects, rigs, profile or activation files are included in this test folder.
Keep upstream notices. Full redistribution/license packaging remains a separate task.
Standard mirror mapping assumes symmetric rest axes and conventional left/right part names.
