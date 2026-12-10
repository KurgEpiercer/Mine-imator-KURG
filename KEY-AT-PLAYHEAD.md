# Edits key the playhead

Posing always keys the frame under the playhead. This covers rotating, moving, scaling or bending with the gizmos, typing in the frame editor, and other value changes.

- If there is a key at the playhead, it is edited.
- If there isn't, a **new key is created there**, even when other keys are still selected.
- Selected keys at other frames are no longer changed by accident. To edit an existing key, click it first: clicking a key moves the playhead onto it.

Keys selected on several tracks at the playhead's frame are edited together.

Settings that describe **how a key animates** still apply to every selected key, wherever the playhead is:
- the transition type (including the timeline's quick transition buttons),
- the Bezier ease values,
- Smooth/Spline Tension and Bias,
- the smear on/off switch.

So you can still select several keys and change their transition in one go.

IK posing handles already keyed the playhead and are unchanged. Every change supports Undo/Redo as before.
