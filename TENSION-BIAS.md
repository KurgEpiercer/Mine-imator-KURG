# Tension and Bias (Smooth and Spline keys)

Select a key whose transition is **Smooth** or **Spline**. The frame editor's Keyframe section shows two sliders under the transition menu:

- **Tension** (-100% to 100%, default 0)
  - Positive tightens the curve: motion slows as it reaches this key and speeds up again after. At 100% it comes to a stop on the key, like an ease in/out.
  - Negative loosens it. On **Spline** the motion carries its momentum through the key, so it **overshoots the pose and settles back**, even at the peak of a swing or when moving into a hold. At -100% a swing's peak overshoots by roughly 15–20% of the move, and a move into a hold by roughly 40%.
- **Bias** (-100% to 100%, default 0)
  - Positive (**follow-through**): the curve keeps the direction it had coming into the key, so motion carries past the key.
  - Negative (**anticipation**): the curve already leans into the next move before reaching the key.

The settings belong to the key. They shape the curve **leaving** this key and the curve **arriving** at it; other segments are untouched. The curve still passes exactly through every key.

**Smooth vs Spline**
- **Spline** is free to overshoot, so Tension and Bias give the strongest effect. Tightening and Bias follow the classic Kochanek–Bartels controls (continuity fixed at 0). Loosening is extended to carry momentum through the key, because plain Kochanek–Bartels tension has no effect at a peak.
- **Smooth** never overshoots a key, by design. Tension and Bias change its timing (where along the segment the motion is fast or slow) while staying between the two keys' values. Smooth slows to a stop at peaks and holds whatever the settings, so Tension only changes keys in the middle of a motion. **Use Spline when you want overshoot.**
- With loose tension, Bias picks the direction of the carried momentum: positive or 0 overshoots *after* the key (follow-through), negative overshoots *before* it (anticipation).

Both at 0 give exactly the original Smooth and Spline curves, so existing projects animate the same. Projects from older versions load with 0.

Changes to the sliders apply to all selected keys and support Undo/Redo. They are saved with the project and kept by copy/paste. A new key inherits Tension and Bias from the key before it, the same way it inherits the transition type. The graph editor shows the result live.
