# Android Gradle changes for prayer scheduling

Do not replace the current Gradle files wholesale. Merge the following into `android/app/build.gradle.kts` after checking its existing structure:

1. Set `compileSdk` to at least `35` (the current Flutter template value may already be higher).
2. In `android { compileOptions { ... } }`, use Java 11 or newer and enable core library desugaring:

```kotlin
compileOptions {
    sourceCompatibility = JavaVersion.VERSION_11
    targetCompatibility = JavaVersion.VERSION_11
    isCoreLibraryDesugaringEnabled = true
}
```

3. Keep the project's existing Kotlin target if it is already 11 or newer. Otherwise set it to 11 or newer using the syntax already present in the file.
4. In the app-level `dependencies` block, add:

```kotlin
coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
```

The notification plugin's Android setup requires AGP 8.6.0 or newer and compileSdk 35 or newer. If the current project uses an older Android Gradle Plugin, update it carefully rather than replacing the whole Gradle configuration.
