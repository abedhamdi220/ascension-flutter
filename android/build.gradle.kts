
val useAliyunGoogleMirror =
    providers.gradleProperty("useAliyunGoogleMirror")
        .orElse(
            providers.environmentVariable("USE_ALIYUN_GOOGLE_MIRROR")
        )
        .map { it.equals("true", ignoreCase = true) }
        .getOrElse(false)

allprojects {
    repositories {
        // Standard Java / Kotlin dependencies.
        mavenCentral()

        // Optional Google Maven mirror.
        // Enable explicitly only when the official repository is unavailable.
        if (useAliyunGoogleMirror) {
            maven {
                url = uri("https://maven.aliyun.com/repository/google")

                content {
                    includeGroupByRegex("androidx\\..*")
                    includeGroupByRegex("com\\.android\\..*")
                    includeGroupByRegex("com\\.google\\..*")
                }
            }
        }

        // Official Google Maven repository.
        google()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory =
        newBuildDir.dir(project.name)

    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // Configure only url_launcher_android Robolectric tests.
    if (project.name == "url_launcher_android") {

        // Runtime path can be configured using:
        // -ProbolectricRuntimeDir=<path>
        // or ROBOLECTRIC_RUNTIME_DIR environment variable.
        //
        // Relative paths are resolved from the Android root project.
        val configuredRuntimePath =
            project.providers.gradleProperty("robolectricRuntimeDir")
                .orElse(
                    project.providers.environmentVariable(
                        "ROBOLECTRIC_RUNTIME_DIR"
                    )
                )
                .orNull
                ?.trim()
                ?.takeIf { it.isNotEmpty() }

        val robolectricRuntimeDir =
            configuredRuntimePath?.let {
                rootProject.file(it)
            }

        // Fail early if an explicitly configured runtime directory
        // does not exist.
        if (
            robolectricRuntimeDir != null &&
            !robolectricRuntimeDir.isDirectory
        ) {
            throw org.gradle.api.GradleException(
                "Configured Robolectric runtime directory does not exist: " +
                    robolectricRuntimeDir.absolutePath
            )
        }

        tasks.withType<org.gradle.api.tasks.testing.Test>().configureEach {

            systemProperty(
                "robolectric.offline",
                if (robolectricRuntimeDir != null) "true" else "false"
            )

            systemProperty(
                "robolectric.logging.enabled",
                "true"
            )

            if (robolectricRuntimeDir != null) {
                systemProperty(
                    "robolectric.dependency.dir",
                    robolectricRuntimeDir.absolutePath
                )
            }

            doFirst {
                logger.lifecycle(
                    "[Robolectric] offline = " +
                        systemProperties["robolectric.offline"]
                )

                logger.lifecycle(
                    "[Robolectric] dependency.dir = " +
                        (
                            systemProperties["robolectric.dependency.dir"]
                                ?: "default runtime resolution"
                        )
                )
            }
        }

        // Capture only an immutable path string for task execution.
        // Do not access the Project object inside doLast.
        val diagnosticRuntimePath =
            robolectricRuntimeDir?.absolutePath

        // Diagnostic task. Does not execute tests.
        tasks.register("diagnoseRobolectricCache") {
            doLast {
                println("")
                println("========== ROBOLECTRIC DIAGNOSTICS ==========")
                println("Project: url_launcher_android")

                if (diagnosticRuntimePath == null) {
                    println("Local runtime: not configured")
                    println("Default Robolectric resolution: enabled")
                } else {
                    val runtimeDir =
                        java.io.File(diagnosticRuntimePath)

                    val jars = runtimeDir.listFiles()
                        ?.filter {
                            it.isFile &&
                                it.name.startsWith("android-all-instrumented-") &&
                                it.extension == "jar"
                        }
                        ?.sortedBy { it.name }
                        .orEmpty()

                    println(
                        "Runtime directory: ${runtimeDir.absolutePath}"
                    )
                    println(
                        "Runtime directory exists: ${runtimeDir.isDirectory}"
                    )
                    println("Android runtime JAR count: ${jars.size}")

                    if (jars.isEmpty()) {
                        println("WARNING: No Android runtime JAR files found.")
                    } else {
                        jars.forEach {
                            println("${it.name} (${it.length()} bytes)")
                        }
                    }
                }

                println("=============================================")
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
