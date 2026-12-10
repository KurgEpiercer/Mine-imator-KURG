# Rigid limb targets (no bend)

Select an arm/leg body part and open **Constraints > Create rigid target**. KURG creates a root-level folder named after the part, places it at the straight geometry's endpoint, and selects it. Move/keyframe that target to aim the whole part toward it. The part's Constraints panel also offers **Select aim target**.

This uses Look At, so a part does not need Mine-imator's bend-based IK support. Setup calibrates the orientation offset from the current pose. It sets the Look At target, three offset angles and full blend on the limb's keyframe at the playhead. An occupied key is reused without moving neighboring keys. The target has an initial position key at frame 0 and matching position defaults.

No bend, position, scale or ordinary rotation channels are changed on the limb. Existing bend keys remain as they were. Existing Look At targets are selectable rather than replaced; setup is disabled when another rotation-copy or bend-IK constraint is active. Playback must be paused.

One Undo reverses setup, restores any overwritten constraint fields, removes the generated target, and restores selection. Redo restores the target with stable references. Target positions and constraints use the existing project/clipboard/serialization mechanisms; no new project fields or rig format are required.

Look At rotation conversion now uses the checked Euler conversion used by Global/Local tools, including singular poses, instead of the older conversion that failed a native 90-degree pose test.

The IK matrix-refresh pass preserves Look At and copy constraints. Previously that pass rebuilt supported limbs without constraints, erasing rigid-target aiming even when no IK target was assigned. Existing rigid targets need no data conversion; keep the separate bend-based IK target unset.

A rigid target controls direction. It does not stretch the limb, bend a knee/elbow, or guarantee foot planting when the body moves. Target distance does not change limb length. Move the target around the limb's root for visible rotation. Geometry bounds provide a starting endpoint; custom pivots or unusual shapes may need the target repositioned.

Source tests cover availability without native IK, endpoint placement without bend, occupied-key replacement, unchanged channels, Undo/Redo, stable target references and UI actions. Native math tests check initial orientation calibration and Look At blend endpoints across ordinary, singular and multi-turn poses. Actual setup, dragging, save/reopen and export still require user testing.
