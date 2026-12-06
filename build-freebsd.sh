#!/bin/sh
set -eu
export IGNORE_OSVERSION=yes

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
PORT_SRC="${SCRIPT_DIR}/port/net-im/ayugram-desktop"

VERSION="7.2.9"
TARBALL="AyuGramDesktop-${VERSION}-full.tar.gz"
TARBALL_URL="https://github.com/AyuGram/AyuGramDesktop/releases/download/v${VERSION}/${TARBALL}"
EXPECTED_SHA256="ead2665a32f38277e76d3041a5b780100afa0d87b7b1440c1278c5229936a842"

MODE=""
ENABLE_LTO=0
ENABLE_NATIVE=0
SKIP_PKG=0
DO_INSTALL=0
JOBS="$(sysctl -n hw.ncpu 2>/dev/null || echo 4)"
PREFIX="/usr/local"
PORTSDIR="${PORTSDIR:-/usr/ports}"
WORKDIR="${SCRIPT_DIR}/work"
API_ID="${TELEGRAM_API_ID:-601761}"
API_HASH="${TELEGRAM_API_HASH:-20a3432aab43f24bb4460fceac5ba38d}"

usage() {
	cat <<'EOF'
Usage: ./build-freebsd.sh [options]

Options:
  --mode port|standalone  Build via FreeBSD ports (.pkg) or standalone CMake+Ninja
                          (default: port if $PORTSDIR/Mk/bsd.port.mk exists, else standalone)
  --lto                   Enable ThinLTO + LLD (-flto=thin -fuse-ld=lld)
  --native                Optimize for local CPU (-march=native)
  --jobs N                Parallel build jobs (default: hw.ncpu)
  --prefix DIR            Install prefix for standalone mode (default: /usr/local)
  --workdir DIR           Working directory for standalone mode (default: ./work)
  --api-id ID             Telegram API ID (default: FreeBSD port value 601761)
  --api-hash HASH         Telegram API Hash
  --no-pkg                Skip pkg install step
  --install               Install built binary/package after build
  -h, --help              Show this help
EOF
}

while [ "$#" -gt 0 ]; do
	case "$1" in
		--mode)
			MODE="$2"
			shift 2
			;;
		--lto)
			ENABLE_LTO=1
			shift
			;;
		--native)
			ENABLE_NATIVE=1
			shift
			;;
		--jobs)
			JOBS="$2"
			shift 2
			;;
		--prefix)
			PREFIX="$2"
			shift 2
			;;
		--workdir)
			WORKDIR="$2"
			shift 2
			;;
		--api-id)
			API_ID="$2"
			shift 2
			;;
		--api-hash)
			API_HASH="$2"
			shift 2
			;;
		--no-pkg)
			SKIP_PKG=1
			shift
			;;
		--install)
			DO_INSTALL=1
			shift
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $1" >&2
			usage >&2
			exit 1
			;;
	esac
done

if [ -z "$MODE" ]; then
	if [ -f "${PORTSDIR}/Mk/bsd.port.mk" ]; then
		MODE="port"
	else
		MODE="standalone"
	fi
fi

if [ "$MODE" != "port" ] && [ "$MODE" != "standalone" ]; then
	echo "Invalid --mode: $MODE (expected port or standalone)" >&2
	exit 1
fi

run_root() {
	if [ "$(id -u)" -eq 0 ]; then
		"$@"
	elif command -v doas >/dev/null 2>&1; then
		doas "$@"
	elif command -v sudo >/dev/null 2>&1; then
		sudo "$@"
	else
		echo "Need root privileges (run as root, or install doas/sudo) for: $*" >&2
		exit 1
	fi
}

install_deps() {
	echo "==> Installing prebuilt FreeBSD dependencies via pkg..."
	E2E_PKG=""
	if env IGNORE_OSVERSION=yes pkg rquery '%o' net-im/tde2e >/dev/null 2>&1; then
		E2E_PKG="net-im/tde2e"
	elif env IGNORE_OSVERSION=yes pkg rquery '%o' net-im/tdlib >/dev/null 2>&1; then
		E2E_PKG="net-im/tdlib"
	else
		echo "Warning: neither net-im/tde2e nor net-im/tdlib found in pkg repo; you may need to build it from ports." >&2
	fi

	PKGS="
		devel/cmake-core
		devel/ninja
		devel/pkgconf
		lang/python3
		devel/boost-libs
		devel/microsoft-gsl
		devel/range-v3
		devel/tl-expected
		devel/toomanycooks
		multimedia/v4l_compat
		graphics/vulkan-headers
		devel/yasm
		net-im/tg_owt
		graphics/tlottie
		${E2E_PKG}
		devel/abseil
		devel/libada
		multimedia/ffmpeg
		devel/crc32c
		devel/dbus
		devel/libdispatch
		security/libfido2
		devel/libfmt
		graphics/libheif
		textproc/hunspell
		graphics/libjxl
		archivers/liblz4
		multimedia/openh264
		audio/opus
		multimedia/pipewire
		graphics/qr-code-generator
		audio/rnnoise
		net/libsrtp2
		devel/xxhash
		multimedia/libvpx
		graphics/jpeg-turbo
		graphics/mesa-libs
		archivers/minizip
		audio/openal-soft
		devel/desktop-file-utils
		devel/glib20
		devel/glibmm26
		devel/gobject-introspection
		devel/qt6-base
		devel/qt6-5compat
		x11-toolkits/qt6-declarative
		graphics/qt6-imageformats
		graphics/qt6-lottie
		x11-toolkits/qt6-shadertools
		graphics/qt6-svg
		devel/qt6-tools
		graphics/qt6-wayland
		devel/kf6-kcoreaddons
		graphics/kf6-kimageformats
		audio/alsa-lib
		audio/pulseaudio
		x11/libX11
		x11/libxcb
		x11/libXcomposite
		x11/libXdamage
		x11/libXext
		x11/libXfixes
		x11/libXrandr
		x11/libXtst
		x11/xcb-util-keysyms
		x11/libxkbcommon
	"
	# shellcheck disable=SC2086
	run_root env IGNORE_OSVERSION=yes pkg install -y $PKGS
	run_root env IGNORE_OSVERSION=yes pkg clean -ay
}

if [ "$MODE" = "port" ]; then
	if [ ! -f "${PORTSDIR}/Mk/bsd.port.mk" ]; then
		echo "FreeBSD ports tree not found at ${PORTSDIR}. Pass --mode standalone or install ports tree." >&2
		exit 1
	fi

	TARGET_PORT="${PORTSDIR}/net-im/ayugram-desktop"
	echo "==> Syncing port to ${TARGET_PORT}..."
	run_root rm -rf "$TARGET_PORT"
	run_root mkdir -p "${PORTSDIR}/net-im"
	run_root cp -R "$PORT_SRC" "$TARGET_PORT"

	WITH_LIST=""
	[ "$ENABLE_LTO" -eq 1 ] && WITH_LIST="${WITH_LIST} LTO"
	[ "$ENABLE_NATIVE" -eq 1 ] && WITH_LIST="${WITH_LIST} NATIVE"

	MAKE_ARGS="BATCH=yes ALLOW_UNSUPPORTED_SYSTEM=yes DISABLE_VULNERABILITIES=yes MAKE_JOBS_NUMBER=${JOBS} TELEGRAM_API_ID=${API_ID} TELEGRAM_API_HASH=${API_HASH}"
	if [ -n "$WITH_LIST" ]; then
		MAKE_ARGS="${MAKE_ARGS} WITH=\"${WITH_LIST# }\""
	fi

	if [ "$SKIP_PKG" -eq 0 ]; then
		echo "==> Resolving port dependencies via make missing..."
		MISSING_RAW="$(env IGNORE_OSVERSION=yes sh -c "cd '${TARGET_PORT}' && make ${MAKE_ARGS} missing" || true)"
		AVAIL_PKGS=""
		for raw in $MISSING_RAW; do
			orig="${raw%%@*}"
			if env IGNORE_OSVERSION=yes pkg rquery '%o' "$orig" >/dev/null 2>&1; then
				AVAIL_PKGS="${AVAIL_PKGS} ${orig}"
			fi
		done
		if [ -n "$AVAIL_PKGS" ]; then
			echo "==> Installing prebuilt port dependencies via pkg..."
			# shellcheck disable=SC2086
			run_root env IGNORE_OSVERSION=yes pkg install -y $AVAIL_PKGS
			run_root env IGNORE_OSVERSION=yes pkg clean -ay
		fi
	fi

	echo "==> Building FreeBSD package via ports (jobs=${JOBS})..."

	# shellcheck disable=SC2086
	run_root env FORCE_PKG_REGISTER=yes IGNORE_OSVERSION=yes sh -c "cd '${TARGET_PORT}' && make ${MAKE_ARGS} package"

	mkdir -p "${SCRIPT_DIR}/out"
	PKG_PATH="$(find "${PORTSDIR}/packages" -name 'ayugram-desktop-*.pkg' -type f 2>/dev/null | head -n 1 || true)"
	if [ -z "$PKG_PATH" ]; then
		PKG_PATH="$(find "${TARGET_PORT}/work/pkg" -name 'ayugram-desktop-*.pkg' -type f 2>/dev/null | head -n 1 || true)"
	fi
	if [ -n "$PKG_PATH" ]; then
		cp -f "$PKG_PATH" "${SCRIPT_DIR}/out/"
		echo "==> Package ready: ${SCRIPT_DIR}/out/$(basename "$PKG_PATH")"
		if [ "$DO_INSTALL" -eq 1 ]; then
			run_root pkg add -f "${SCRIPT_DIR}/out/$(basename "$PKG_PATH")"
		fi
	else
		echo "Warning: package file not found in standard ports output directories." >&2
	fi
	exit 0
fi

# Standalone CMake + Ninja build
if [ "$SKIP_PKG" -eq 0 ]; then
	install_deps
fi

mkdir -p "$WORKDIR"
TAR_PATH="${WORKDIR}/${TARBALL}"
SRC_DIR="${WORKDIR}/AyuGramDesktop-${VERSION}-full"
BUILD_DIR="${WORKDIR}/build"

if [ ! -f "$TAR_PATH" ]; then
	echo "==> Downloading ${TARBALL}..."
	fetch -o "$TAR_PATH" "$TARBALL_URL"
fi

ACTUAL_SHA256="$(sha256 -q "$TAR_PATH")"
if [ "$ACTUAL_SHA256" != "$EXPECTED_SHA256" ]; then
	echo "SHA256 mismatch for ${TAR_PATH}:" >&2
	echo "  expected: ${EXPECTED_SHA256}" >&2
	echo "  actual:   ${ACTUAL_SHA256}" >&2
	exit 1
fi

if [ ! -d "$SRC_DIR" ]; then
	echo "==> Extracting ${TARBALL}..."
	tar -xf "$TAR_PATH" -C "$WORKDIR"
fi

echo "==> Removing bundled third-party directories replaced by FreeBSD packages..."
for d in \
	GSL QR TooManyCooks dispatch expected fcitx5-qt hime hunspell \
	jemalloc jimf kcoreaddons kimageformats libcbor libfido2 lz4 \
	minizip nimf plasma-wayland-protocols range-v3 wayland \
	wayland-protocols xxHash
do
	rm -rf "${SRC_DIR}/Telegram/ThirdParty/${d}"
done

echo "==> Applying FreeBSD compatibility patches..."
for p in "${PORT_SRC}/files"/patch-*; do
	if patch -d "$SRC_DIR" -p0 -s -N --dry-run < "$p" >/dev/null 2>&1; then
		patch -d "$SRC_DIR" -p0 -s -N < "$p"
	else
		echo "Patch $(basename "$p") already applied or skipped."
	fi
done

sed -i '' -e '/-Wno-maybe-uninitialized/d' -e '/-fstack-clash-protection/d' \
	"${SRC_DIR}/cmake/options_linux.cmake"

EXTRA_CFLAGS="-I${PREFIX}/include"
EXTRA_CXXFLAGS="-I${PREFIX}/include"
EXTRA_LDFLAGS="-L${PREFIX}/lib -lBlocksRuntime"

if [ "$ENABLE_LTO" -eq 1 ]; then
	EXTRA_CFLAGS="${EXTRA_CFLAGS} -flto=thin"
	EXTRA_CXXFLAGS="${EXTRA_CXXFLAGS} -flto=thin"
	EXTRA_LDFLAGS="${EXTRA_LDFLAGS} -flto=thin -fuse-ld=lld -Wl,--thinlto-jobs=2"
fi

if [ "$ENABLE_NATIVE" -eq 1 ]; then
	EXTRA_CFLAGS="${EXTRA_CFLAGS} -march=native"
	EXTRA_CXXFLAGS="${EXTRA_CXXFLAGS} -march=native"
fi

echo "==> Configuring CMake (Ninja, Release, Qt6, packaged deps)..."
cmake -G Ninja -B "$BUILD_DIR" -S "$SRC_DIR" \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX="$PREFIX" \
	-DCMAKE_PREFIX_PATH="$PREFIX" \
	-DCMAKE_C_COMPILER=cc \
	-DCMAKE_CXX_COMPILER=c++ \
	-DCMAKE_C_FLAGS="$EXTRA_CFLAGS" \
	-DCMAKE_CXX_FLAGS="$EXTRA_CXXFLAGS" \
	-DCMAKE_EXE_LINKER_FLAGS="$EXTRA_LDFLAGS" \
	-DLINUX=true \
	-DQT_VERSION_MAJOR=6 \
	-DTDESKTOP_API_ID="$API_ID" \
	-DTDESKTOP_API_HASH="$API_HASH" \
	-DDESKTOP_APP_USE_PACKAGED=ON \
	-DDESKTOP_APP_DISABLE_AUTOUPDATE=ON \
	-DDESKTOP_APP_DISABLE_CRASH_REPORTS=ON \
	-DDESKTOP_APP_DISABLE_QT_PLUGINS=ON

echo "==> Building AyuGram (${JOBS} jobs)..."
cmake --build "$BUILD_DIR" -j "$JOBS"

BIN_PATH="$(find "$BUILD_DIR" -name 'AyuGram' -type f -perm +111 | head -n 1 || true)"
echo "==> Build complete: ${BIN_PATH:-${BUILD_DIR}/bin/AyuGram}"

if [ "$DO_INSTALL" -eq 1 ]; then
	echo "==> Installing into ${PREFIX}..."
	run_root cmake --install "$BUILD_DIR"
	run_root update-desktop-database "${PREFIX}/share/applications" >/dev/null 2>&1 || true
fi
