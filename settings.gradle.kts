// The native binary of a released th-tool: only the jars that Maven Central serves for it, plus the native-image
// setup of this repository (src/main). See README.md.
//   ./gradlew nativeCompile -Pth-tool.release=21.37.1
pluginManagement {
    repositories {
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode = RepositoriesMode.FAIL_ON_PROJECT_REPOS
    repositories {
        mavenCentral()
    }
}

rootProject.name = "th-tool-native"
