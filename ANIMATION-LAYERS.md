# Animation layers

Select one or more objects or limbs, open **Transform**, and click **Add animation layer**. Each selected timeline gets one light blue row, "Layer 1", directly below it and at the same level. Nothing is made for parts you did not select. The original tracks and their keyframes remain in place.

Select a layer row and animate Position, Rotation, Scale or Layer Bend normally. An empty layer contributes nothing. The row has its own **Additive/Override** mode, **Layer weight** and eye button; select several rows to change them together. Click **Add animation layer** again, on the part or on its layer, for "Layer 2".

Press **Delete** to remove the selected layers. If keyframes are selected, it removes those first.

A row always shows below its target, wherever it sits in the project tree. Deleting or duplicating an object takes its layer rows along.

Projects from before Afterimage Beta 2 used a layer folder with one track per part. Those folders still work. Select one and click **Convert to new layers** to turn every old folder in the project into rows, with the same movement. Tracks without keyframes are left out. Folders whose weight or visibility changes over time, and Follow-through folders, stay as they are.

**Additive** adds position/rotation/bend offsets to the base pose. Scale uses 1 as its neutral value: a scale of 1 leaves the base scale alone, and a scale of 1.1 at full weight multiplies it by 1.1.

**Override** blends the base pose toward the keyed track's absolute local transform. At 100% weight, that track replaces the target's position, rotation, scale and bend; at 0%, it contributes nothing. Each keyed track affects all of those transform channels, so use Additive for small breathing/head offsets when other channels should keep following the base.

Choose either mode with the Additive/Override buttons on a layer or its tracks. Changing the mode changes how the same keys are interpreted; it does not rewrite them. Mode changes and layer creation support Undo/Redo. Weight can be keyframed. Multiple layers are composed in timeline order, with later Override layers blending over earlier results. Layer names/order use ordinary folder controls.

The matrix/IK calculation temporarily composes the layer values, then restores editable base values. Repeated evaluation does not add offsets repeatedly. Controller gizmos follow their target; onion skinning and live Motion Trails resolve adjustment tracks to their target object/rig. Layers are evaluated during image/movie export.

Layer metadata is saved with timeline objects and retained by normal history and duplication. Copying a layer alone keeps its original targets; copying a rig and layer together remaps to copied targets. Project import remaps target save IDs. Missing targets are skipped and reconnect if restored with the same save ID.

First-version limits: transform layers only, with full-track rather than per-axis masks. IK and copy constraints run after layer composition and can constrain the resulting pose. Old Mine-imator builds do not evaluate KURG layer metadata; keep layered projects in this version of KURG.

Layer bend gizmos use the target body's bend geometry; tracks with missing or non-bending targets safely omit these gizmos.

Base pose snapshots are appended as complete arrays so restoring a pose after layer evaluation cannot replace it with a scalar. Layer checks execute the actual GML array helper and cover repeated edits across multiple targets in both modes.
