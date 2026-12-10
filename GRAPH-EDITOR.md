# Graph editor

Click the **graph** button in the timeline header (the custom-ease curve icon, right of the transition buttons) to swap the keyframe rows for a curve view of the selected track. Click it again to return to the normal rows.

Select a track in the timeline list (a limb, object, camera…). The graph shows its keyed **Position**, **Rotation**, **Scale** or **Bend** channels; pick the group with the buttons at the top left. The **X / Y / Z** buttons show or hide each axis. Axis names and colors match the transform editor, including the Z-is-up setting.

The graph shares the timeline's zoom, horizontal scroll and playhead. The vertical range fits the visible curves automatically, and the value grid is labelled on the left.

**Editing**
- Hover a key point to see its value. Drag it up or down to change only that axis of that key; the pose updates live.
- Hold **Ctrl** while dragging for fine adjustment (10× slower).
- Clicking a point selects that key and moves the playhead to it (Shift adds to the selection), so the transition buttons, Delete, copy/paste and the frame editor act on it as usual.
- **Drag the line between two keys** to reshape the easing of that segment. The segment turns into a **Bezier** ease and bends so the point you grabbed follows the mouse; both keys stay where they are. Grab near the start to shape the ease-out of the first key, near the end to shape the ease-in toward the next key, and drag past the keys' values for overshoot or anticipation. Hold **Ctrl** for fine control.
- If the segment was not Bezier yet, it first gets a Bezier matching its current shape (within about 2% for Linear, ease, Smooth and Spline curves), so it does not jump when you grab it. Elastic, Bounce and similar can't be matched by a Bezier and change shape on the first grab.
- The result is ordinary Bezier ease values, shown and editable in the frame editor's Ease in / Ease out fields. Because a key's transition is shared by all its axes, reshaping one axis's line changes the timing of that segment on every axis.
- **Drag on empty graph space** to box-select keys, like in the keyframe rows. Keys inside the box (in time and value, on any shown axis) are selected. Hold **Shift** to add to the selection, **Ctrl** to remove from it. A plain click on empty space clears the selection.
- Each drag is one Undo/Redo step. Locked tracks show their curves but cannot be dragged.

Curves are drawn with the same math as playback for Instant, Linear, the ease types, Bezier, Smooth and Spline, so what you see is what plays.

**Limits in this version**
- Keys are moved in value only. Move keys in time with the normal timeline rows.
- Transitions are still per key (shared by all axes); the graph shows each axis separately but cannot give one axis a different ease.
- No tangent handles on the keys; shape the ease by dragging the line instead.
- Seamless repeat wraps are not drawn; the graph shows the plain, unlooped curve.
- The graph shows the track's own keys. Animation-layer offsets, IK and constraints are applied on top during playback and are not drawn.
