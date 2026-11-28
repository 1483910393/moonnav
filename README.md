# MoonNav

[![Check and Test](https://github.com/1483910393/moonnav/actions/workflows/check.yml/badge.svg)](https://github.com/1483910393/moonnav/actions/workflows/check.yml)

MoonNav is a pure MoonBit navigation mesh library. The initial milestone turns a 2D polygon with holes into a convex mesh, locates traversable polygons, and returns a continuous path around obstacles.

## Run the example

Install the [MoonBit toolchain](https://www.moonbitlang.com/download) with support for `moon.mod` and the current `#derive` syntax. The tested compiler is `moonc v1.0.0-rc1` (2026-11-26). Native tests also require a C compiler.

```sh
moon run examples/basic_2d -- summary
moon run examples/basic_2d > basic_2d.svg
```

The first command prints the corridor size, path length and waypoints. Open `basic_2d.svg` in a browser to see the walkable mesh, highlighted corridor and route. The default invocation writes standalone SVG to standard output.

## Library

| Package | Responsibility |
| --- | --- |
| `math` | Vectors, AABBs, exact orientation fallback, ring validation and constrained ear clipping |
| `mesh` | Convex merging, portal adjacency, area filtering and a balanced bounding-volume tree |
| `detour` | Area-weighted corridor A* and funnel string-pulling |
| `io` | JSON maps and Wavefront OBJ triangle meshes |
| `viz` | Standalone SVG rendering |

See [the executable API example](README.mbt.md) for the full JSON-to-path call sequence. Coordinates use Cartesian XY in 2D and map to XZ via `Vec2::on_ground`. A map has one simple outer ring and zero or more disjoint, strictly interior, non-nested holes. Rings may use either winding. The mesh accepts finite coordinates within ±10¹⁰⁰. The BV tree is balanced, with pruning based on bounds, and can visit all polygons in the worst case.

Area cost and flags influence which corridor A* selects. The funnel straightens that corridor. The selected corridor can differ from the globally shortest geometric route. OBJ loading provides 3D geometry for future baking. The later milestones cover 3D baking, exact Polyanya search and dynamic updates.

## Verify

```sh
moon check --deny-warn --target all
moon test --target all
moon fmt --check
moon info
git diff --exit-code
```

GitHub Actions runs these checks on Linux, macOS and Windows. The library has no external package dependencies or FFI.

## License and references

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for the reference algorithms and example provenance.
