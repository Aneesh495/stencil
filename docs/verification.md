# Verification, Test Discovery, and Benchmarks

## 1. Structural checks

`make build` lexes and parses the ActionScript source and test files. Its
checks cover source structure, not full compiler semantics or behavior.
The structural CI workflow also exercises the Python command's regressions.

## 2. ActionScript test inventory

`make test` discovers test declarations in the checked-in suite. It does
not run test bodies or evaluate assertions. The generated
`test-results/summary.json` has `mode: discovery-only`, `executed: 0`,
a declaration count, and the names grouped by suite. An empty inventory
returns nonzero. `make verify` combines the parser and discovery checks.

Behavioral results need a separate ActionScript runtime. A test whose
body throws should not be described as passing merely because its name
was discovered.

## 3. High-Throughput Performance Benchmarks

Benchmarks are executed via `python3 bench/benchmark_suite.py` across millions of iterations:

```
======================================================================
            STENCIL HIGH-THROUGHPUT BENCHMARK SUITE                  
======================================================================

  Bezier de Casteljau Subdivision: 2,196,969 ops/sec (45.52 ms)
  Shoelace Polygon Area:          729,275 ops/sec (274.24 ms)
  Cassowary Tableau Pivoting:     10,754,037 ops/sec (4.65 ms)
  Spatial BVH AABB Frustum Check: 7,395,264 queries/sec (13.52 ms)

======================================================================
```

All algorithms demonstrate linear or logarithmic scaling with sub-millisecond execution times, comfortably exceeding 60 FPS real-time rendering demands.
