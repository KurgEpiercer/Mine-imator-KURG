# Mine-imator KURG v1.7.1

Custom Windows 64-bit fork by @Kurg12, based on Simply Upscaled 1.0.14.0, Community Build and Mine-imator 2.0.2.

Extract the entire folder to a writable location, then open Mine-imator-KURG.exe. Keep the executable, vcomp140.dll, Data and Particles together. No installer is needed. Your first launch creates local preferences and project folders. This release contains no personal projects, rigs, settings or activation data.

To update an existing KURG installation, close it and back up the folder first. Copy the program files from this folder into it. Keep your existing Projects, rigs, Data/settings.midata, Data/key.midata and Data/recent.midata. The executable filename is unchanged so existing KURG shortcuts can continue to work. This release includes the tested smear frames update.

New in v1.7.1:
- Editing a value in the properties panel changes every selected keyframe again (two or more selected on a track). Posing in the viewport still only keys the playhead.
- Fixed edits of different keyframes being merged into one undo step.

New in v1.7:
- Fixed projects that would not open ("file has been corrupted") after the viewport went black. KURG saved an invalid camera position; those projects now open normally.
- Invalid numbers are never written to project files anymore.
- The viewport camera ignores invalid positions and resets itself instead of staying black. Details are logged in Data/log.txt on lines starting with KURG:.

New in v1.6:
- Smear frames with Classic, Brush, Slashes and Crescent styles.
- Keyed On/Off switches to enable the effect during selected animation sections.
- Shared pose sampling and a corrected texture binding for visible smears.
- New keyframes inherit the transition type of the closest earlier key on the same track; the default keyframe type preference applies only when there is no earlier key.
- Graph editor: per-axis curves in the timeline, drag key values, drag the line to reshape easing (Bezier), box-select keys.
- Tension and Bias for Smooth/Spline keys (loose Spline tension overshoots; Bias for follow-through or anticipation).
- Pose edits key the frame under the playhead instead of changing selected keys elsewhere; transition/ease settings still apply to all selected keys.
- Keyframed parent switching ("Parent from this frame") for handing props between objects without jumps.
- Follow-through bake: spring-based secondary motion for capes, hair and tails, written to an Additive "Follow-through" layer.
- Structure (.nbt) import fixed: Axiom/structure-block exports with banners, signs and decorated pots load correctly, including 1.21.5+ plain-text sign lines.
- Importing scenery with many animated blocks shows a tick-box list per kind (signs, banners, chests...) instead of silently skipping them above 512; the choice is saved with the project.
- Fatal errors log a call stack to Data/log.txt to help diagnose crashes.

Included features:
- Flipped paste, selected-key mirroring, key replacement and grouped Undo/Redo.
- Temporary paste/undo highlights with adjustable duration.
- Default project tempo and default keyframe type preferences.
- Smooth and Spline (Catmull-Rom), with distinct circle markers; default-type dropdown.
- Motion trails, onion skinning, Additive/Override animation layers.
- Local/Global/Gimbal transform controls.
- Rigid live targets and IK posing handles with Limb only, Pull body and Pin.
- Custom startup artwork, original contributor credits and KURG branding.

Keyframe creation includes the tested app-level Redo-state fix.

Read the feature guides for constraints and known limitations. Posing pins constrain a drag; they do not continuously lock feet during FK playback. Spline intentionally allows overshoot. Transitions remain per key (shared by all axes); the graph editor moves keys in value only.

All source checks and 392 native checks passed. A separate source ZIP accompanies this release.

Credits: David Andrei, Nimi, Marvin, mbanders, YogaindoCR, Voxy and all upstream contributors. KURG additions: @Kurg12. Minecraft assets belong to their respective owners. KURG is an unofficial fork.

Preserve Notices/UPSTREAM-NOTICE.txt and the bundled third-party notices. The upstream notice restricts software redistribution; this archive does not grant or verify permission to redistribute upstream code, assets or libraries.
