# Spline (Catmull–Rom)

Select a keyframe and choose **Spline (Catmull–Rom)** from its transition selector. It uses neighboring poses to make a flowing curve and may move past the keyed values. The selected key controls the segment leading to the next key, as with the other transition types.

Spline keys appear as a ring with a center dot. The dot grows when selected or at the playhead on a selected track. Smooth keeps its existing circle marker.

Smooth remains the option that prevents overshoot. Spline uses uniform Catmull–Rom interpolation, with repeated values at the ends of an open track. Each segment uses its own frame duration; uneven spacing can change speed at a key. Seamless playback uses wrapped neighboring keys, including timeline regions.

Spline applies to continuously interpolated values, including position, rotation, scale, and bend. Visibility, target references, and other stepped values keep their usual behavior. Scale can overshoot too, so check poses that approach zero scale.

**Preferences > Program > Default keyframe type** now uses a dropdown: Linear, Instant, Bezier, Smooth, or Spline (Catmull–Rom). It applies to new keys and saves between launches.

Please test switching individual keys, mixing types, Undo/Redo, save/reopen, looping, default preference persistence, and a short export. A useful comparison is four equally spaced poses with rotation values 0, 30, 30, 0: Spline should swing beyond 30 between the middle poses, while Smooth stays at 30 there.
