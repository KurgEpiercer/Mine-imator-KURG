# Default keyframe type

Open Preferences > Program > Default keyframe type. Use the dropdown to choose Linear, Instant, Bezier, Smooth, or Spline (Catmull–Rom).

The setting is saved between launches and supplies the type when a new key has no earlier key on the same track. Otherwise, the new key inherits the nearest earlier key's type. Existing keys keep their type. Pasted, imported, and moved keys keep their own animation settings. Replacing a key with an IK posing edit changes its rotation, not its type.

Undo/Redo retains the choice used by the original action even if you change this preference afterward. Linear is the initial default for older settings files.

Please check all five choices in the app, restart to check persistence, and try Undo/Redo after changing the preference. Use a project copy for testing.
