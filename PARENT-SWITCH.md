# Parent switching

Hand props from one object to another during the animation — pick a sword up from a table, pass an item between characters, drop or throw something — without it jumping.

## How to use it

1. Select the prop (an item, block, model, character, camera…) and move the playhead to the frame where the hand-off happens.
2. In the frame editor's **Transform** section, open **Parent from this frame** and choose what it should follow from now on (for example the character's right arm). Choose **None** to go back to its normal timeline parent (for dropping or throwing it).
3. Keep animating. While attached, the prop moves with its parent, and its position/rotation/scale keys are relative to that parent, so you can still adjust how it sits in the hand.

When you switch:
- The prop stays exactly where it is on screen at that frame. Its key is converted into the new parent's space.
- If the prop had earlier motion, a key is added one frame before the switch, so that motion is unchanged.
- Later keys that still used the old parent are converted too (up to the next switch), each keeping its on-screen pose at its own frame.
- It is one Undo/Redo step.

Attaching to an arm or leg follows the bent lower half, so a held item stays in the hand when the elbow bends.

## Details

- The parent is stored per key, like a transition. A new key inherits it from the key before.
- Between two keys with different parents the prop holds its pose, then switches at the key; positions in two different parents' spaces can't be blended meaningfully. Smooth/Spline curves ignore neighbouring keys that use a different parent.
- Only the transform follows the new parent. Visibility, color and other inherited settings still come from the normal timeline parent.
- An object can't follow itself, its own children, or anything that already follows it. Rig body parts stay attached to their rig; switch the prop, not the limb.
- If the followed object is deleted, keys that used it go back to the normal parent (Undo restores them). Parents are saved with the project and in exported keyframe files.
- The graph editor shows the held/switched curve exactly as it plays.
- Props with uniform scale (the usual case) keep their exact pose when switched. A prop scaled differently per axis (e.g. 2 × 0.5 × 1) keeps its exact position, but its shape can change slightly under a rotated parent. Mine-imator applies scale along the parent's axes, so that shape can't be stored in position/rotation/scale keys.
