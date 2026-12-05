# stages checkpoint
- DONE: render/stages/_common.gd, index.gd, l01..l13 (.gd), render/props.gd, _preview/preview.gd
- All 13 stages + props render (local xvfb opengl3; build box flaky): 19-33 draw calls/stage, build 5-15 ms.
- Fixed: `sign` builtin clash -> board(); instance colours pre-linearised (were washed out); ceiling parts cast no shadow.
- Report: docs/swarm/reports/stages.md. Status: done.
