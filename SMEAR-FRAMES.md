# Smear frames — styles and keyed switches

Select a character body part, open **Constraints**, and enable **Smear frames**. Its controls open when you enable it.

Choose a **Style**:

- **Classic:** the original crossing ribbons.
- **Brush:** uneven curved strands with ragged edges.
- **Slashes:** separated pointed streaks.
- **Crescent:** a broad pointed arc with thin surrounding strokes.

New parts start with black Brush at 80% opacity. Projects saved with the previous smear implementation retain Classic and their existing settings.

**Active on this keyframe** switches the effect on or off using ordinary pose keys, with Undo/Redo and copy/paste support. For example, set frame 0 Off, frame 10 On, and frame 20 Off. These switches change exactly at the key, without easing. Keep the main Smear frames checkbox enabled for the part.

Every pose key has its own switch. Existing keys default to On; select several keys to turn them Off together for an interval. New pose keys inherit the current state. The trail stops when a sampled past pose is Off, so it does not connect through a disabled sample.

- **Whole animation / Frame range:** choose when the effect is visible.
- **Trail length (frames):** how far the smear looks back, from 0.25 to 8 animation frames. Start with 2.
- **Width:** scale the ribbon width relative to the part, from 0.1 to 3.
- **Opacity:** overall strength, fading toward the tail.
- **Color:** choose a custom color for the smear.

The effect follows sampled world transforms, including parent motion and evaluated layers/IK. It works while scrubbing, during playback and in the ordinary low/high quality scene rendering paths, including exports. Style, range and appearance settings support Undo/Redo and save with the project, including disabled custom settings. Duplicating a body part copies its settings. The frame range is an additional visibility gate over the keyed switch.

Stationary parts produce no trail. The live pose is reused, and one batch evaluates at most four past poses per unique trail length. Parts share matching sample times, and the scene is snapshotted only once for the whole batch. At the default length, only two past poses are evaluated. New styles reuse these samples. More enabled parts and longer trails still increase CPU sampling cost.

The effect uses a custom solid color and the part's unbent bounds. It does not reproduce skin textures, bend-only deformation or particle simulation. Smears are excluded from selection/picking and shadow casting. More enabled parts and longer trails can reduce playback performance.

The styles and keyed switches are included in KURG v1.6 after user testing. When updating, keep a backup of your app folder and important projects. For a first try, use a fast arm swing, then compare the styles and adjust trail length, width, opacity and color.
