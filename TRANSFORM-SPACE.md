# Global and Local transform controls

> Since KURG Afterimage, Mine-imator 2.1 has its own transform space menu above the viewport. It replaces the controls described here.

Select a part/object and open **Transform > Gizmo space (move / rotate)**.

- **Global** aligns move arrows and rotation rings to the world axes.
- **Local** aligns them to the selected object's orientation. Rotation rings stay perpendicular, including at Euler gimbal-lock poses.
- **Gimbal** retains the original Euler rotation rings and parent-oriented movement.

The choice is an application preference, defaults to Global, and persists across restarts. Position and rotation fields still display local keyframe values. Undo/Redo and project serialization use the existing keyframe system; no new rotation format is introduced. All previous KURG features, including the user-verified Animation Layers fixes, are included.

Global/Local dragging converts the desired result back to local keyframe channels. Weighted Additive and Override layers account for their contribution, including later Override layers. A completely muted/overridden track cannot move the evaluated pose through these gizmos. Numeric editing remains available.

Constraint-driven position and rotation, and IK-driven rotation, retain their existing controls; the Transform panel displays a note when this applies. Scale and bend controls are unchanged. Rotation snapping uses the drag angle in Global/Local; Gimbal keeps absolute Euler snapping. Movement snapping uses drag distance in Global/Local.

The active part defines the conversion; as with the existing tools, other selected tracks share its local value changes. Use one active part for exact world-space changes across differently oriented hierarchies. Rotation controls use an orthonormal orientation when scale introduces shear; arbitrary shearing cannot be stored in the existing Euler/scale channels. The underlying Euler interpolation is unchanged, so this does not automatically repair spinning curves between existing keys.

Verification: 115 source checks, including 16 transform-space checks that exercise math, weighted/empty layers, actual drag handlers, and drag cleanup. The separate `--test-transform-space` native check compares the generated math with native matrices, including singular/multi-turn poses and global/local composition under rotated parents. Actual UI appearance, pointer interaction, Undo/Redo, save/reopen and export still require native user testing.
