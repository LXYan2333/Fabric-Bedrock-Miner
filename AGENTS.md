# Repository Guidelines

## Project Structure

Fabric Bedrock Miner uses Stonecutter to build multiple Minecraft versions from one source tree. Edit `src/`, not generated files under `versions/<version>/build/`.

- `src/main/kotlin/`: server commands, configuration, networking, and shared compatibility helpers. Keep client-only Minecraft imports out of this source set.
- `src/client/kotlin/`: mining workflows in `client/breaking/`, placement strategies in `breaking/approach/`, rendering, and client configuration.
- `src/client/java/`: Java Mixins. Register them in the appropriate JSON under `src/client/resources/`.
- `src/main/resources/`: Fabric metadata, access widener, and icon. Update both `en_us.json` and `zh_cn.json` in `src/client/resources/assets/bedrock-miner/lang/` for user-facing text.

## Build and Development

Use the Gradle wrapper from the repository root with JDK 26 to match CI. In PowerShell, replace `./gradlew` with `.\gradlew.bat`.

- `./gradlew :26.3:build` builds the mod into `versions/26.3/build/libs/`.
- `./gradlew :26.3:runClient` launches the development client using `versions/26.3/run/`.
- `./gradlew :1.21.11:build :26.1.2:build` checks both sides of a 26.1 compatibility boundary.

Choose targets from `versions.json`. Keep version-specific dependency pins in `stonecutter.properties.toml`. Leave `CI_VERSION` unset locally to load all targets.

## Coding Style

Use four spaces in Kotlin and Java. Follow existing indentation in Gradle scripts. Use PascalCase for classes, camelCase for functions and variables, and uppercase underscores for constants. No formatter or linter is configured.

Prefer existing `*Compat` helpers for API differences. Preserve Stonecutter directives such as `//? if >=26.1` and their commented branches. Read `doc/related minecraft quirk.md` before changing placement or inventory timing.

## Testing

There is no committed automated test suite or coverage threshold. CI builds every supported version. Build affected targets and verify gameplay changes in a disposable survival world. Enable the mod with `Left Alt+B+M`, mine bedrock, and check cleanup and camera direction. On Windows, `tools/test-kit.cmd` supplies equipment and fixes daylight in a singleplayer world with cheats enabled.

## Commits and Pull Requests

Use short, imperative subjects. Optional prefixes such as `docs:` and `tools:` match recent history. Keep unrelated changes separate. Describe the behavior change, link relevant issues, and list versions built and tested in-game. Include screenshots or clips for visual changes.
