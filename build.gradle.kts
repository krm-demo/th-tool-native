plugins {
    java
    id("org.graalvm.buildtools.native") version "1.1.20"
}

// the released version of th-tool on Maven Central: -Pth-tool.release=21.37.1
val release = providers.gradleProperty("th-tool.release")
    .orElse(provider { throw GradleException("which release of th-tool? -Pth-tool.release=<version>") })

dependencies {
    // th-tool and all its dependencies, as Maven Central serves them
    implementation(release.map { "io.github.krm-demo:th-tool:$it" })
    // ThToolFeature: the API of native-image, which native-image itself provides when it builds the binary
    compileOnly("org.graalvm.sdk:nativeimage:25.0.2")
}

// the jars of the binary, to compare th-tool-<version>.jar with Maven Central (build.yml)
tasks.register<Sync>("centralJarsCopy") {
    description = "Copies th-tool <th-tool.release> and its dependencies from Maven Central into build/central-jars"
    from(configurations.runtimeClasspath)
    into(layout.buildDirectory.dir("central-jars"))
}

// where the binary was made: the last line of "th-tool --version" (th-tool 21.36 and newer read it)
val nativeBuildInfo = tasks.register<WriteProperties>("nativeBuildInfo") {
    description = "Writes META-INF/th-tool/native-build.properties into the native binary"
    destinationFile = layout.buildDirectory.file("native-build-info/META-INF/th-tool/native-build.properties")
    property("native.source", release.map { "io.github.krm-demo:th-tool:$it (Maven Central)" })
    property("native.url", providers.environmentVariable("GITHUB_SERVER_URL")
        .zip(providers.environmentVariable("GITHUB_REPOSITORY")) { server, repo -> "$server/$repo" }
        .zip(providers.environmentVariable("GITHUB_RUN_ID")) { repoUrl, runId -> "$repoUrl/actions/runs/$runId" }
        .orElse("(local build)"))
}
sourceSets.main {
    resources.srcDir(files(layout.buildDirectory.dir("native-build-info")).builtBy(nativeBuildInfo))
}

graalvmNative {
    toolchainDetection = false
    binaries.named("main") {
        imageName = "th-tool"
        mainClass = "org.krmdemo.thtool.nativeimage.NativeMain"
        sharedLibrary = false
        // the binary runs on every CPU of its architecture, not only on CPUs like the one of the build
        buildArgs.add("-march=compatibility")
        // ThToolFeature and the reachability metadata come from src/main/resources/META-INF/native-image
    }
}
