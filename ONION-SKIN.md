# Onion skinning

Open the arrow beside **Overlays** in the main viewport and enable **Onion skinning (5 frames before/after)**. Keep Overlays enabled in each viewport where ghosts should appear.

While paused, select an object or rig and scrub. Blue is the pose five frames earlier; amber is the pose five frames later. These poses are evaluated immediately, so playback is not needed to collect them. Selecting a limb previews its owning rig. Ghosts outside the project range are omitted. Ghosts hide during playback and are excluded from image/movie export.

Sampling uses the existing keyframe interpolation, parenting, IK and copy-constraint calculations. A native transaction deep-copies instance fields and restores them, including nested arrays and dynamic fields. Audio, particle side effects, frame skipping and live geometry/resource rebuilding are disabled during sampling. Ghost bends use separately owned meshes; borrowed default meshes are retained. Disabling the feature releases ghost meshes and viewport surfaces. The toggle is saved in viewport preferences; sampled poses are not saved to projects or undo history.

First-version limits: the offset is fixed at five frames and opacity at 25%; ghosts show the currently loaded geometry/materials. Animated resource swaps and animated path geometry are not rebuilt for ghost frames. Procedural shake state is held at the current evaluation. Very large scenes may pause briefly when recalculating ghosts.

Validation: 78 source checks, including 12 onion checks; 14 native snapshot rollback checks with `Mine-imator-KURG.exe --test-editor-pose`. The native rollback test includes generated metadata that describes the inherited internal ID as a Variant even though its storage is an integer. Snapshots exclude identity fields. The test runs before normal startup and does not open settings, projects or graphics resources.

Native visual testing still needs a standard character, a bent/IK pose, Undo/Redo, save/reopen, toggling overlays off/on, both viewport cameras, and a short export. The installed application is not replaced by staging this test build.
