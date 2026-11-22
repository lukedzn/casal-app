import pathlib
import re

gradle_kts = pathlib.Path("android/app/build.gradle.kts")
if not gradle_kts.exists():
    raise SystemExit("android/app/build.gradle.kts não encontrado")

content = gradle_kts.read_text(encoding="utf-8")

signing_block = """    signingConfigs {
        create("release") {
            val keyPropsFile = rootProject.file("key.properties")
            if (keyPropsFile.exists()) {
                val props = keyPropsFile
                    .readLines()
                    .filter { it.contains("=") }
                    .associate {
                        val idx = it.indexOf("=")
                        it.substring(0, idx).trim() to it.substring(idx + 1).trim()
                    }
                storeFile = file(props["storeFile"] ?: "casal_release.jks")
                storePassword = props["storePassword"] ?: ""
                keyAlias = props["keyAlias"] ?: ""
                keyPassword = props["keyPassword"] ?: ""
            }
        }
    }

    buildTypes {"""

updated, count = re.subn(r"[ \t]*buildTypes\s*\{", signing_block, content, count=1)
if count == 0:
    raise SystemExit("Bloco buildTypes { não encontrado em build.gradle.kts")

updated = updated.replace(
    'signingConfig = signingConfigs.getByName("debug")',
    'signingConfig = signingConfigs.getByName("release")',
)

gradle_kts.write_text(updated, encoding="utf-8")
print("Assinatura oficial de release configurada com sucesso em android/app/build.gradle.kts!")
