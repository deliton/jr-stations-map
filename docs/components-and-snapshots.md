# Components, previews and snapshot tests

The design system of the iPhone app lives in `apps/ios/JRStationsMap/DesignSystem`. Every component has one `#Preview` per variant and state. Those previews drive two things through [Prefire](https://github.com/BarredEwe/Prefire), the closest thing iOS has to Storybook:

- **Playbook**: a browsable catalog of every preview inside the app.
- **Snapshot tests**: one image test per preview, generated at build time and compared with [swift-snapshot-testing](https://github.com/pointfreeco/swift-snapshot-testing).

## Layout

| Path | What it holds |
| --- | --- |
| `DesignSystem/Foundations` | spacing, radius and size scales, text styles, color and icon tokens |
| `DesignSystem/Components` | the components and their previews |
| `DesignSystem/Preview` | preview helpers: `PreviewPair` renders light and dark at a fixed 375 pt width, the canvas Prefire gives components in snapshot tests |
| `DesignSystem/Playbook` | `ComponentCatalog`, the Playbook screen |
| `Assets.xcassets/Colors`, `Assets.xcassets/Icons` | color tokens with light and dark values, template SVG icons |
| `Resources/Fonts` | Inter, Space Grotesk and Noto Sans JP, registered in `Info.plist` |
| `apps/ios/.prefire.yml` | Prefire settings for both plugins |

## Opening the Playbook

Launch the app with the argument `-playbook` (Edit Scheme, Run, Arguments). The app opens the component catalog instead of the home screen. Search filters by preview name. `PlaybookUITests` launches it the same way.

## Adding a component

1. Build the view from the tokens in `Foundations`.
2. Add a `#Preview("Component · State")` for each variant and state, wrapped in `PreviewPair` so it renders in light and dark at a fixed width.
3. Keep previews deterministic: no animation, no current date, no network. Animated views take a switch to turn the animation off, as `Skeleton` does with `.shimmering(false)` and `UserLocationMarker`, `HistoryTimeline` and `SearchLoadingState` do with `isAnimated: false`.
   Photos load after the view appears, and a snapshot is taken before that, so a preview shows only placeholders. To show photos, set `.environment(\.loadedPhotos, DrawnPhoto.images)` and give the photos `DrawnPhoto.url(_:)` addresses: tall, landscape or very wide drawings appear at once. UI tests launch the app with `-drawnPhotos`, which draws a picture for every photo instead of downloading it.
4. Build. Prefire adds the preview to the Playbook and generates its snapshot test.
5. Record its reference image as below.

## Snapshot tests

`PrefireTestsPlugin` generates `PreviewTests` in `JRStationsMapTests` on every build. Each preview becomes `test_<name>_Preview`, and its reference image is `apps/ios/JRStationsMapTests/__Snapshots__/PreviewTests.generated/<name>.png`. A preview without a reference fails, and so does any pixel difference.

References are recorded on the simulator CI uses: iPhone 16 with the newest installed iOS runtime, which is iOS 26 on the `macos-15` runners (the `OS=latest` destination in `scripts/quality/xcode.sh`). `.prefire.yml` pins the device model and the iOS major version, and the tests stop with an error on any other simulator or OS, because images from another device never match. When the runners move to a new iOS major version, update `required_os` and record the references again.

### Recording or updating references

Add the label `snapshots:record` to the pull request. The "Record snapshots" workflow builds the app, runs the unit tests with `SNAPSHOT_TESTING_RECORD=all`, commits the images to the branch and removes the label. Its commit is pushed with the workflow token, which does not start other workflows, so add any label or push again to rerun the Quality checks against the new references. Review the committed images in the pull request diff before merging.

Locally, on a Mac with Xcode 16.4:

```sh
TEST_RUNNER_SNAPSHOT_TESTING_RECORD=all scripts/quality/xcode.sh unit build/record.xcresult
```

The run reports every snapshot test as failed, because each assertion records instead of comparing. Run it again without the variable to compare against the new images.
