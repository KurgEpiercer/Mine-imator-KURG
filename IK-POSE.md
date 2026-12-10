# IK posing handles

Select a straight character limb and open its Constraints panel. Choose **Create IK posing handle**. Move the new folder with the position arrows or position fields at the frame you want to pose.

The handle writes rotation keys onto the actual body parts. It never needs its own keys. An existing body key at that frame is updated without moving neighboring keys. Each drag has one Undo/Redo step. Scrubbing realigns the handle to the resulting body pose.

Choose the response on the limb or handle:

- **Limb only:** rotate that limb while keeping its ancestors unchanged.
- **Pull body:** rotate the limb and its ancestor joints toward the handle, with the character root position fixed.
- **Pin:** constrain that limb's endpoint while dragging another handle on the same character. Other unpinned limbs follow their parents normally.

Pins apply during posing. The result plays back as ordinary FK keyframes; a foot can still slide between widely spaced poses. This is not continuous foot locking. Straight limbs retain their length, so unreachable targets give a best fit.

Existing live target folders keep their previous behavior. **Create live target** remains available for that workflow. Posing handles require a limb without an existing Look At, rotation-copy or bend-IK target; test on a fresh character if your current rig already uses those constraints. They do not convert old target animations automatically.

Use ordinary inherited joint transforms and positive uniform scale. A fully overriding animation layer can prevent the base pose from being edited. Save projects in KURG to retain posing-handle links.

Test: create a hand handle, use Pull body, move it, inspect body keys, Undo/Redo, scrub, save/reopen and make a short export. Add foot handles with Pin to check their response while dragging the hand.
