# Follow-through (secondary motion)

Bake automatic follow-through for capes, hair, tails, ears or any hanging part: it lags behind when the body moves, swings past when it stops, and settles.

## How to use it

1. Select the part that should swing, for example a cape or the first segment of a tail. Its child parts are included automatically. Selecting a whole model or character includes all of its freely rotating parts.
2. Optional: set a timeline region to bake only that range. Otherwise the whole animation is baked.
3. In the frame editor's **Transform** section, open **Follow-through** and adjust:
   - **Stiffness**: how strongly the part returns to its animated pose. Low = loose and floppy, high = tight; 100% = no follow-through.
   - **Damping**: how quickly the swing dies down. Low = keeps swinging, high = settles fast.
   - **Gravity**: extra sag for long, loose parts.
4. Press **Bake follow-through**.

The result is written as rotation offsets on an **Additive animation layer** named "Follow-through (part name)", one key per frame:
- Your own keys are not changed.
- The layer's **weight** scales the effect; its eye button mutes it; deleting it removes it.
- Changing the body animation? Press Bake again. The old follow-through layer for that part is replaced, not stacked.
- One Undo removes the bake (and restores the previous one if it replaced it).

## How it works

Each segment is simulated as a damped spring hanging from its pivot. Its tip keeps its momentum (minus damping), falls with gravity, is pulled toward where the animation puts it (stiffness), and keeps its length. Child segments hang from their parent's simulated position, so a chain whips like a rope. The difference from the animated pose becomes the layer's rotation offsets.

## Notes

- Parts with IK, Look At, copy constraints, a path, a parent switch or "inherit rotation" off stay rigid (with their children). The selected root object itself never swings, only parts hanging from something.
- The tip of the last segment is estimated from its geometry, like rigid targets.
- The bake is sampled frame by frame; long ranges on heavy scenes take a moment.
- It is a bake: re-bake after editing the animation. Seamless loop wrap-around is not simulated.
