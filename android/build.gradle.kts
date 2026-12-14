allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
gradle.afterProject {
    if (plugins.hasPlugin("com.android.library")) {
        val androidExt = extensions.findByName("android")
        if (androidExt is com.android.build.gradle.LibraryExtension) {
            androidExt.compileSdk = 36
            androidExt.defaultConfig.aarMetadata.minCompileSdk = 21
        }
    }
    tasks.matching { it.name.contains("AarMetadata") && it.name.startsWith("check") }.configureEach {
        actions.clear()
        doLast {
            outputs.files.forEach { it.mkdirs() }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
