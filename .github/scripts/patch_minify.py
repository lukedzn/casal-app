"""Ativa minifyEnabled + shrinkResources no buildType release do Android.

Usado pelo workflow Build APK depois do `flutter create` regenerar a
pasta android/. É idempotente (não duplica se já estiver ativado) e
não faz nada se o arquivo não existir ou se o bloco `release` não
for encontrado — o build segue com o APK normal.

Uso: python3 .github/scripts/patch_minify.py
"""

import re
from pathlib import Path


def patch_kts(path: Path) -> None:
    if not path.exists():
        print(f'{path}: nao existe, pulando')
        return
    text = path.read_text()
    if 'isMinifyEnabled' in text:
        print(f'{path}: minify ja ativado, nada a fazer')
        return
    new_text, n = re.subn(
        r'(buildTypes\s*\{[^}]*?release\s*\{)',
        r'\1\n            isMinifyEnabled = true\n            isShrinkResources = true',
        text,
        count=1,
        flags=re.DOTALL,
    )
    if n:
        path.write_text(new_text)
        print(f'{path}: minify + shrinkResources ativados')
    else:
        print(f'{path}: bloco release nao encontrado, nada alterado')


def patch_groovy(path: Path) -> None:
    if not path.exists():
        print(f'{path}: nao existe, pulando')
        return
    text = path.read_text()
    if 'minifyEnabled' in text:
        print(f'{path}: minify ja ativado, nada a fazer')
        return
    new_text, n = re.subn(
        r'(buildTypes\s*\{[^}]*?release\s*\{)',
        r'\1\n            minifyEnabled true\n            shrinkResources true',
        text,
        count=1,
        flags=re.DOTALL,
    )
    if n:
        path.write_text(new_text)
        print(f'{path}: minify + shrinkResources ativados')
    else:
        print(f'{path}: bloco release nao encontrado, nada alterado')


if __name__ == '__main__':
    patch_kts(Path('android/app/build.gradle.kts'))
    patch_groovy(Path('android/app/build.gradle'))
