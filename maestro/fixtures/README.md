# Visual fixtures

For expected result counts, collections, brands, categories, source lines, and dataset-version status, see the [fixture and catalog data contract](data-contract.md) and its [machine-readable JSON](data-contract.json). The contract preserves assertion values; it does not reconcile them against unversioned live data.

These fixtures crop static controls from the manual campaign on the physical Samsung at 1080 × 2340. Use the matching Arabic appearance and the device’s verified display scale.

| Fixture | Manual evidence | Area |
| --- | --- | --- |
| Picks selected | E1097.png | x 720, y 272, width 360, height 169 |
| Products selected | E1095.png | x 360, y 272, width 360, height 169 |
| Looks selected | E1096.png | x 0, y 272, width 360, height 169 |
| Unfilled product heart | E156.png | x 174, y 1351, width 90, height 89 |
| Collapsed FAQ list | E125.png | full screen |
| Expanded order-tracking answer | E126.png | full screen |
| Joe Rogan profile reference | E351.png | Full profile visual reference used by TC-103, including the hero portrait |

The tab checks match the active gold underline. The wishlist scenario verifies the empty heart before interacting and after dismissing authentication. The images contain only the controls under test.

TC-103 compares the selected Joe Rogan profile to the recorded full-screen reference, including the hero portrait. The FAQ page is drawn without Android accessibility text nodes on this build. Its visual assertions use the unchanged manual campaign screenshots; fixed row taps are limited to the verified Samsung viewport.

| A168WA gallery close | E1616.png | Full-screen gallery state; visual comparison threshold 95% |
| A168WA gallery angle one | E1644.png | Full-screen gallery state; visual comparison threshold 95% |
| A168WA gallery angle two | E1646.png | Full-screen gallery state; visual comparison threshold 95% |
| A168WA gallery full view | E1683.png | Full-screen gallery state; visual comparison threshold 95% |
