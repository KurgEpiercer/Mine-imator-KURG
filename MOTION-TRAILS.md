# Live motion trails

In the main viewport toolbar, open the arrow beside **Overlays** and enable **Live motion trails (play/scrub)**. Keep Overlays enabled in each viewport where you want the trail. Select an object or limb and play or scrub to collect a trail. **Clear motion trail** removes its samples.

Blue dots are observed positions before the current playhead, and amber dots are already-observed positions after it. Lines connect adjacent observed frame buckets only. A skipped frame leaves a gap. A dot records the actual sampled time, including fractional frames during playback; it is not a promise that the application evaluated the pose exactly at an integer frame.

Ordinary objects track their evaluated world origin. Bendable body parts track the endpoint using the evaluated world matrix and inherited bend, so rotation-only hand/foot animation produces a useful path. Parenting, IK and constraints are observed from the resulting pose rather than reimplemented by a separate predictor.

The cache holds at most 241 samples, with a visible window of 120 frames on either side of the playhead. Changing the selected track, changing the project through the existing edit/history system, opening/resetting the project, toggling the feature, or using Clear discards the old trail. Only the active selected track is recorded.

The toggle is a saved viewport preference, initially off. Sample positions are transient editor data: they are not saved in projects, placed in undo history, or rendered by image/movie export.

Limit: this is a **live capture** trail. Future or skipped poses appear after visiting them during playback/scrubbing. Precalculating an entire future path is deferred until animation poses can be evaluated in isolation without altering the active scene.

Verification: `node tests/verify_motion_trails.cjs` executes 14 observer/overlay checks. The 52 previous source checks remain passing. Native testing should confirm the menu, movement/rotation/bend trails, parented and IK poses, clearing after edits, and a short export without the overlay.
