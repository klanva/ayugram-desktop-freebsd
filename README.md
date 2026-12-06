# AyuGram Desktop 7.2.9 для FreeBSD 14.3-RELEASE-p14 (amd64)

Готовый комплект сборки [AyuGram/AyuGramDesktop](https://github.com/AyuGram/AyuGramDesktop) (`v7.2.9`) под **FreeBSD 14.3-RELEASE-p14 amd64** на базе системных пакетов Qt6, `tg_owt`, `tlottie`, `tde2e`/`tdlib` и `libada` из ветки портов FreeBSD `2026Q4` (где апстрим `telegram-desktop` тоже версии `7.2.9`).

## Что внутри

- `port/net-im/ayugram-desktop/` — готовый порт FreeBSD (`Makefile`, `distinfo`, `pkg-descr`, `pkg-plist`, `files/patch-*`) с опциями `LTO` (`ThinLTO` + `lld`), `NATIVE` (`-march=native`), `X11`, `WAYLAND`, `ALSA`, `PULSEAUDIO`, `SYSTEM_FONTS`.
- `build-freebsd.sh` — скрипт в один клик: ставит готовые бинарные зависимости через `pkg`, скачивает официальный `AyuGramDesktop-7.2.9-full.tar.gz` (с проверкой `SHA256`), применяет патчи под Clang/FreeBSD и собирает либо `.pkg` через порты, либо бинарник `AyuGram` напрямую через CMake + Ninja.
- `.github/workflows/build-freebsd.yml` — сборка `.pkg` в облачной VM FreeBSD 14.3 amd64 через GitHub Actions.

## Способ 1: Сборка прямо на FreeBSD 14.3-RELEASE-p14 amd64

Скопируйте эту папку на машину с FreeBSD и запустите:

```sh
chmod +x ./build-freebsd.sh
./build-freebsd.sh --lto --native --install
```

Полезные флаги:
- `--mode standalone` — сборка через CMake + Ninja без дерева `/usr/ports` (удобно, если порты не выкачаны).
- `--mode port` — сборка настоящего пакета `ayugram-desktop-7.2.9.pkg` в каталог `out/`.
- `--api-id <ID> --api-hash <HASH>` — задать свои ключи с [my.telegram.org](https://my.telegram.org/) (по умолчанию используются ключи порта FreeBSD `telegram-desktop`).
- `--no-pkg` — пропустить `pkg install`, если зависимости уже стоят.

## Способ 2: Ручная установка через `/usr/ports` или Poudriere

```sh
cp -R port/net-im/ayugram-desktop /usr/ports/net-im/ayugram-desktop
cd /usr/ports/net-im/ayugram-desktop
make config
make install clean
```

## Способ 3: Сборка `.pkg` в облаке (GitHub Actions FreeBSD 14.3 VM)

1. Залейте эту папку в свой репозиторий на GitHub.
2. Запустите workflow **Build AyuGram Desktop for FreeBSD 14.3 amd64** во вкладке **Actions** (`workflow_dispatch`).
3. Скачайте готовый архив `ayugram-desktop-7.2.9-freebsd-14.3-amd64` и установите пакет на FreeBSD:

```sh
pkg add ayugram-desktop-7.2.9.pkg
```
