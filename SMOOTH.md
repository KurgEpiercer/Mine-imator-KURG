# Smooth interpolation

Select keyframes and choose **Smooth** in **Keyframe settings > Transition**, alongside Linear and Bézier. The transition applies from each selected key to its next key, matching the existing modes. Advanced mode is not required.

Smooth keys appear as circles on the timeline, with the same selection colors and temporary paste/undo highlights as other keys.

Smooth uses time-aware, monotone cubic curves for continuous scalar properties, including position, rotation, scale and bend. Neighboring keys determine the slopes automatically. The first and last keys ease in/out; intermediate keys can flow through without stopping. Peaks and flat segments have zero slopes, and the curve stays between the segment's keyed values. This is an auto-clamped smoothing mode, not an exact reproduction of Blockbench's Catmull-Rom or Blender's Bézier algorithm.

Seamless looping uses neighboring keys from the active loop region. Duplicate-time endpoints are skipped when choosing neighbors. Colors and integer-only properties retain their existing interpolation rules with smooth ease-in/out progress; discrete switches and references retain step behavior. Rotation values retain explicit turns, as in the other Mine-imator modes.

The existing transition action handles selection and Undo/Redo. The mode is stored as `smooth` in the existing project value format. Existing projects keep their interpolation modes. Older Mine-imator builds do not understand Smooth and fall back to linear playback for it; use KURG with Smooth support to preserve the intended motion.

Verification: run `node tests/verify_smooth.cjs` (14 checks), then `node tests/verify_branding.cjs` (38 existing checks). Native app testing should cover the selector, playback, Undo/Redo, save/reopen, and a short export before replacing the installed app.
