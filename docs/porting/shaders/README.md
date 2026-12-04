[Porting](../README.md)

# The shaders, translated

Every fragment shader of the Linux app (`shaders/`: the transitions written for this
app, those ported from gl-transitions in `shaders/gl-transitions`, the media effects in
`shaders/effects`, and the slides' own such as `behindfill.frag` and `capture.frag`),
turned by Qt 6.10's own shader tool into:

- `metal/<same path>.metal`: Metal Shading Language 2.0, entry point `main0`;
- `hlsl/<same path>.hlsl`: HLSL for shader model 5.0, entry point `main`.

They were made on 2026-12-04, from version 0.145, by

```
qsb --msl 20 --hlsl 50 -o one.qsb shaders/<name>.frag
qsb -x msl,20  -o metal/<name>.metal one.qsb
qsb -x hlsl,50 -o hlsl/<name>.hlsl one.qsb
```

for each file. They are a **starting point, not finished code**:

- **The comments are gone.** The GLSL files in `shaders/` explain what each shader does
  and why; read those, and copy their comments into the port's own shaders.
  `shaders/dissolve.frag` explains the contract every transition keeps (what it is
  given, that progress 0 and 1 give exactly what is going and what is coming, that
  colours stay premultiplied). [Part 06](../parts/06-transitions-builds-frameclock.md)
  has the whole contract and the catalogue.
- **Names are mangled** in places (`_27` for the uniform block). Rename them.
- **The uniform block is Qt Quick's.** Each begins with `qt_Matrix` and `qt_Opacity`,
  which Qt Quick hands every shader effect, then the shader's own values (`progress`,
  `ratio`, `resolution`, `options`, `tint`, `direction`) in the order the GLSL declares
  them. A port's renderer gives the same values; the matrix can go if the port's vertex
  stage does not need it, and the opacity is the layer's.
- **Texture coordinates** run from the top left, y down, as in Qt Quick. Metal's do
  too; Direct3D's do too. Keep them so.
- **Samplers** are one a texture, as Qt made them: linear filtering, clamped to the edge
  is what Qt Quick's shader effects use (to check against `qml/TransitionLayer.qml`).
- `gl-transitions/LICENSE` covers the shaders ported from gl-transitions (MIT); it
  holds for their translations too.

When a shader in `shaders/` changes, make its two translations again by the commands
above, or change the port's own shader by hand: these copies are not kept in step
automatically.
