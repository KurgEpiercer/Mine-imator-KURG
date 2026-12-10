# Joint-chain IK without limb bending

Pull body now rotates the actual joint hierarchy instead of translating the character root. A hand target can turn its shoulder, torso and character root toward the goal. A leg uses the hip/root joints available in the model. A rig cannot gain joints that are absent from its hierarchy.

1. Create rigid targets normally through **Constraints > Create rigid target**. Keep bend-based IK targets unset.
2. Select a limb or its target folder and open **Constraints > Full-body IK (no bend)**.
3. Choose **Pull body**, then move/keyframe the target. Joints between the part and its character/model root rotate toward it. The root's position stays fixed.
4. **Follow** is the default for other ordinary folder targets: they travel and rotate with their parent body frame.
5. **Pin** keeps a target in world space and gives its endpoint higher priority in the joint solve. Pins constrain position, not hand/foot orientation. **Follow** releases it.

The solver uses bounded cyclic joint rotation with weighted endpoint goals and decreasing steps. It neither stretches limbs nor writes bend, position or rotation keys on the rig. It installs temporary local rotation overrides during matrix evaluation, bypasses Look At on solved joints, then clears the overrides. Original animation/layer values remain editable and intact. Animate target positions to drive the solved pose; mode choices are static rig settings with Undo/Redo and save/reopen support.

Straight limbs and a fixed root cannot reach every target. Conflicting pins receive a best fit, and anatomical angle limits are not enforced. A target already on a reachable arc may only rotate its limb; pulling beyond that limb's reach involves its available ancestors. Pulling directly beyond a fully extended chain cannot make it longer. Mode changes may reposition a pose, so choose modes before animating.

Supported chains inherit position and rotation, have positive uniform scale, and do not use independent position/rotation/path/Look At constraints on their ancestors, inherited poses, or bend IK. Generated target folders should stay outside the character hierarchy. Shared or cyclic targets are not carried as followers. Unsupported chains retain ordinary rigid aiming rather than invoking the joint solver.

The existing `kurg_body_response` field remains unchanged: 0 Follow, 1 Pull body, 2 Pin. Old projects default to Follow. The temporary `rigid_body_rotation` field is never serialized or copied into history. Earlier translation-only test builds interpret Pull body differently; use this joint-chain build for the corrected behavior.

139 source checks include joint turns, fixed-length two-joint reach, torso rotation with a fixed root, pinned feet, follower rotation, no drift, unreachable goals, unchanged key values, modes/history, persistence, and the render override hooks. 127 native transform/aim/joint checks include Minecraft-shaped shoulder/torso/hip chains, pinned feet, fixed-root assertions, and local matrix reconstruction under a rotated uniformly scaled parent. Native snapshot rollback adds 14 checks. Actual app interaction, playback, save/reopen and export still require user testing.
