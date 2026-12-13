# th-tool-native

[th-tool docs](https://github.com/krm-demo/core-utils/tree/main/th-tool#readme) · [core-utils](https://github.com/krm-demo/core-utils) · **th-tool-native** · [homebrew-native](https://github.com/krm-demo/homebrew-native) · [scoop-native](https://github.com/krm-demo/scoop-native) · [linux-native](https://github.com/krm-demo/linux-native) · [pypi-native](https://github.com/krm-demo/pypi-native) · [npm-native](https://github.com/krm-demo/npm-native)

Native binaries of [th-tool](https://github.com/krm-demo/core-utils/tree/main/th-tool) for Linux, macOS and Windows:
one file, no Java, made by [GraalVM native-image](https://www.graalvm.org/latest/reference-manual/native-image/) from
each release of `io.github.krm-demo:th-tool` on Maven Central. It starts about 15 times faster than on the JVM:

| `th-tool eval '1 + 2'` on an M-series Mac | Time |
|---|---|
| on the JVM (JDK 25), as JBang runs it | ~570 ms |
| native binary | ~40 ms |

## Install

What th-tool does, its commands, templates and examples: [th-tool in krm-demo/core-utils](https://github.com/krm-demo/core-utils/tree/main/th-tool#readme).
The same tool on the JVM: `jbang th-tool@krm-demo/core-utils`.

| System | Install | Update | Remove |
|---|---|---|---|
| macOS, Linux with [Homebrew](https://brew.sh) | `brew install krm-demo/native/th-tool` | `brew upgrade th-tool` | `brew uninstall th-tool` |
| Windows with [Scoop](https://scoop.sh) | `scoop bucket add krm-demo-native https://github.com/krm-demo/scoop-native`, then `scoop install krm-demo-native/th-tool` | `scoop update th-tool` | `scoop uninstall th-tool` |
| Ubuntu 22.04+, Debian 12+ | the apt repository of [krm-demo/linux-native](https://github.com/krm-demo/linux-native#ubuntu-debian-amd64-arm64), then `sudo apt install th-tool` | `sudo apt upgrade th-tool` | `sudo apt remove th-tool` |
| RHEL 9, Amazon Linux 2023 | the dnf repository of [krm-demo/linux-native](https://github.com/krm-demo/linux-native#rhel-9-rockyalma-9-amazon-linux-2023-x86_64-aarch64), then `sudo dnf install th-tool` | `sudo dnf upgrade th-tool` | `sudo dnf remove th-tool` |
| Python 3.9+ ([PyPI](https://pypi.org/project/th-tool/)) | `pip install th-tool` (the binary and `import th_tool`; [pypi-native](https://github.com/krm-demo/pypi-native)) | `pip install -U th-tool` | `pip uninstall th-tool` |
| Node.js 18+ ([npm](https://www.npmjs.com/package/th-tool)) | `npm install th-tool`, or `npx th-tool ...` (the binary and a JavaScript API; [npm-native](https://github.com/krm-demo/npm-native)) | `npm update th-tool` | `npm uninstall th-tool` |
| any Linux or macOS | `curl -fsSL https://raw.githubusercontent.com/krm-demo/th-tool-native/main/install.sh \| sh` | the same again | `rm ~/.local/bin/th-tool` |

When a new version reaches each of these, how to see which version you have, and how to upgrade every way of
installing th-tool (also JBang, notebooks and the GitHub Action): [upgrading](https://github.com/krm-demo/core-utils/blob/main/docs/upgrading.md).

[install.sh](install.sh) puts `th-tool` into `~/.local/bin` (another directory: `TH_TOOL_BIN=/usr/local/bin`, an
exact version: `sh -s -- 21.37.1`), checks the SHA-256 of the download and tells you if that directory is not on your
`PATH` yet. Every [release](https://github.com/krm-demo/th-tool-native/releases) has the archives to unpack by hand:
`th-tool-<version>-<linux|macos>-<x64|arm64>.tar.gz` and `th-tool-<version>-windows-x64.zip`, with their checksums.
Linux binaries need glibc 2.34 or newer.

```console
$ th-tool --version
th-tool 21.37.1 (native binary, Mac OS X aarch64)
...
native binary of io.github.krm-demo:th-tool:21.37.1 (Maven Central) by https://github.com/krm-demo/th-tool-native/actions/runs/...
```

The last line names the jars and the workflow run that built and checked the binary (th-tool 21.36 and newer).

## How a release gets here

```
core-utils release-public ──krm-demo-release-bot──▶ poll.yml here ──▶ build.yml ──▶ GitHub release
GitHub release here       ──krm-demo-release-bot──▶ homebrew-native, scoop-native, linux-native, pypi-native, npm-native
```

1. **Right after a release**: the workflow *release-public* of core-utils starts [poll.yml](.github/workflows/poll.yml)
   here with the new version, through the GitHub App **krm-demo-release-bot** (permission "Actions: write" on this
   repository and the three channels; the workflows get a short-lived token from it). poll waits up to 30 minutes
   until Maven Central serves the jar, then calls build.yml.
2. **The safety net**: poll.yml also runs every 30 minutes and reads
   [maven-metadata.xml](https://repo1.maven.org/maven2/io/github/krm-demo/th-tool/maven-metadata.xml) of th-tool on
   Maven Central. When the newest version has no release here yet and its jar downloads, it calls build.yml.
3. [build.yml](.github/workflows/build.yml) builds the binary on five systems:

   | Target | Runner | Notes |
   |---|---|---|
   | `linux-x64`, `linux-arm64` | `ubuntu-latest`, `ubuntu-24.04-arm` | in Red Hat UBI 9: glibc 2.34+ |
   | `macos-arm64`, `macos-x64` | `macos-latest`, `macos-15-intel` | |
   | `windows-x64` | `windows-2022` | `th-tool.exe` in a `.zip` |

   The binary is made only from the jars that Maven Central serves for that version
   ([build.gradle.kts](build.gradle.kts)) plus the native-image setup of this repository, and checked with every
   example of the help of th-tool, from the [core-utils](https://github.com/krm-demo/core-utils) tag of the version.
4. The job `release` checks that `th-tool-<version>.jar` has the same SHA-256 on Maven Central and in every build,
   creates the GitHub release with the archives, `th-tool-<version>-checksums.txt` and `install.sh`, and (for the
   newest version) starts [homebrew-native](https://github.com/krm-demo/homebrew-native),
   [scoop-native](https://github.com/krm-demo/scoop-native), [linux-native](https://github.com/krm-demo/linux-native),
   [pypi-native](https://github.com/krm-demo/pypi-native) and [npm-native](https://github.com/krm-demo/npm-native)
   through krm-demo-release-bot. They test an install and publish; they also look for new releases here every
   30 minutes by themselves. PyPI and npm take a version only when its core-utils tag has the package
   (`th-tool-python/`, `th-tool-node/`), and publish from the bot or the schedule only when their repository variable
   `PUBLISH_PYPI` / `PUBLISH_NPM` is `true`.

Without the App (no variable `RELEASE_BOT_APP_ID`) every step still happens, on the schedules alone.

By hand: Actions → poll → Run workflow, with a version from Maven Central.

## Are all channels in sync?

```bash
scripts/sync-status.sh
```

prints the newest version on Maven Central next to what th-tool-native, Homebrew, Scoop, apt, dnf, PyPI and npm serve,
and exits 1 when one of them is behind (PyPI and npm say "not yet" until their first release, which is not behind). [sync.yml](.github/workflows/sync.yml) runs it every hour and fails when a channel is still
behind 3 hours after the jar came to Maven Central: a failed scheduled run comes by e-mail. A release here, and in each
channel repository a release `th-tool-<version>`, mean that version reached it: **Watch → Custom → Releases** on them
for an e-mail at each step.

## Build it locally

You need [GraalVM 25](https://www.graalvm.org/downloads/) (Community is enough) as `JAVA_HOME`, and on Linux `gcc`,
the glibc headers and `zlib-devel`; on Windows the Visual Studio C++ build tools.

```bash
./gradlew nativeCompile -Pth-tool.release=21.37.1     # about 1.5 minutes -> build/native/nativeCompile/th-tool
build/native/nativeCompile/th-tool eval '1 + 2'
```

## Reflection: what a template may call

A native binary can use reflection only on what was registered when it was built, and templates use it all the
time: OGNL finds and calls the methods of their values by reflection. Everything for that is in
[src/main](src/main), under `resources/META-INF/native-image/io.github.krm-demo/`:

- `th-tool/native-image.properties` turns on
  [ThToolFeature](src/main/java/org/krmdemo/thtool/nativeimage/ThToolFeature.java), which registers every class of
  `org.krmdemo` completely and the public classes of `java.lang`, `java.util`, `java.time`, `java.nio.file` and a few
  more; `th-tool/reachability-metadata.json` keeps the resources of th-tool in the binary;
- `th-tool-agent/reachability-metadata.json`: what the libraries (Thymeleaf, Jackson, logback, flexmark, picocli, ...)
  reach by reflection, recorded by the tracing agent of GraalVM while th-tool runs every example of its help.

[NativeMain](src/main/java/org/krmdemo/thtool/nativeimage/NativeMain.java) starts th-tool with `java.home` set to
`(native)`: a native binary has no JDK directory, and releases before 21.36 failed on that in `${cu.rt}`.

When a template works on the JVM but the binary says `MissingReflectionRegistrationError` or `NullPointerException`
where the JVM has none, the type it names is missing. If it is a type of a library, record the metadata again with
the release that needs it:

```bash
GRAALVM_HOME=/path/to/graalvm-25 scripts/collect-metadata.sh 21.37.1
```

It clones core-utils at that tag into `core-utils/`, runs its `cliExamplesTest` with the agent and merges the runs
with [merge-metadata.py](scripts/merge-metadata.py) into one sorted file, so the diff shows only what changed. A type
of the JDK or of `org.krmdemo` belongs into `ThToolFeature`.
