# Original reference mage — authoring source

Open `reference_mage.tscn` to edit the rig. Press F5 for the comparison workshop.
This is the full-resolution original artwork, with no resizing, palette
replacement or generated redraw. It is a resting-animation authoring asset;
running, casting and Bevy integration remain future work.

## Scene structure

`ReferenceMage` carries the motion properties. `Parts` contains 19 individually
named, textured `Polygon2D` meshes. `AnimationPlayer` contains `RESET` and the
four-second looping `idle`. `SourceResidue` preserves faint, distant pixels and
invisible RGB data from the generated reference without enlarging body-part
crops. It is not a painted body part and stays outside the cutout gallery.

| Area | Separate elements |
| --- | --- |
| Hat | Tassel, crown with star, brim |
| Head | Face, ear, hair with eye |
| Costume | Cape, collar, clasp, tunic, belt with buckle |
| Arms | Front sleeve, rear sleeve, front hand, rear hand |
| Legs | Front trouser leg, rear trouser leg, front boot, rear boot |

The cutouts contain visible source artwork only. Occluded anatomy has not been
invented. Large articulated poses would require additional hidden joint art
and a new review; this idle stays within the connected source silhouette.

## Editable files

- `regions.json`: source-coordinate selection polygons and ownership priority.
- `parts/*.png`: cropped, exclusive source pixels with transparent margins.
- `source.png`: exact decoded reference copy for native Godot import.
- `source_residue.png`: preserved remainder described above.
- `manifest.json`: original SHA-256, crop origins and visible pixel counts.
- `reference_mage.tscn`: serialized meshes, UVs, rest positions and animation keys.
- `rig.gd`: common deformation field, fixed soles and neutral reset.
- `stage.gd`: fit the artwork in the resizable comparison panels.

The mesh grid uses global source coordinates, even though textures are cropped.
All cutouts sample the same field, so a seam receives identical motion from
both sides. UVs remain in source space. The animation is processed before the
mesh update. To change motion, edit the five property tracks in Godot's
Animation panel or adjust the deformation amplitudes in `rig.gd`. The rig
script also runs in the editor, so scrubbing the animation previews the mesh.
Keep `strength` within the tested 0–1.5 range.

Translating an individual cutout or changing only one side of its mesh breaks
the shared seam constraint. Make selection changes in `regions.json`, then run
`godot.sh --build-reference` and let Godot reimport the textures. The builder
replaces generated textures, manifest and scene, including animation tracks;
commit manual animation edits before rebuilding.

Texture imports must stay lossless, nearest-filtered and without mipmaps.
**Keep `process/fix_alpha_border=false`** on the reference assets. Godot's
default correction changed 41 translucent edge pixels when applied separately
to cutouts. With correction disabled, the actual rest render matches the
reference render at every pixel. Keep the `.import` settings in Git.

## Validation

From the repository root:

```sh
./projects/art-animation/godot.sh --check
./projects/art-animation/godot.sh --check-render
```

The first command imports assets and runs the reference checks plus the older
rig/cloth regressions. `test_reference_mage.gd` compares reconstructed raw RGBA
against the unchanged source, checks exclusive pixel ownership, validates UV
registration, samples all 121 keys at maximum strength, checks triangle areas
and coincident seams, verifies stationary soles, and checks loop pose/velocity
continuity and neutral reset. It does not establish artistic acceptance.

The second command requires a desktop GPU. It compares actual transparent
1293 × 1217 Godot renders, fails on any differing pixel, and captures eight
half-second idle poses. Captures go into ignored `../.cache/`.

Native Godot references: [Polygon2D](https://docs.godotengine.org/en/stable/classes/class_polygon2d.html)
and [AnimationPlayer](https://docs.godotengine.org/en/stable/classes/class_animationplayer.html).
