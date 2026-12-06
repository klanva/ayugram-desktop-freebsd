PORTNAME=	ayugram-desktop
DISTVERSION=	7.2.9
CATEGORIES=	net-im
MASTER_SITES=	https://github.com/AyuGram/AyuGramDesktop/releases/download/v${DISTVERSION}/
DISTNAME=	AyuGramDesktop-${DISTVERSION}-full
DISTFILES=	${DISTNAME}${EXTRACT_SUFX}

MAINTAINER=	local@FreeBSD.org
COMMENT=	AyuGram Desktop messaging app (Telegram Desktop fork)
WWW=		https://ayugram.one

LICENSE=	GPLv3
LICENSE_FILE=	${WRKSRC}/LICENSE

BROKEN_i386=	does not build, webrtc related
NOT_FOR_ARCHS=		powerpc powerpc64 powerpcspe
NOT_FOR_ARCHS_REASON=	Only little endian is supported

BUILD_DEPENDS=	boost-libs>0:devel/boost-libs \
		microsoft-gsl>0:devel/microsoft-gsl \
		range-v3>0:devel/range-v3 \
		tl-expected>0:devel/tl-expected \
		toomanycooks>0:devel/toomanycooks \
		v4l_compat>0:multimedia/v4l_compat \
		vulkan-headers>0:graphics/vulkan-headers \
		yasm:devel/yasm \
		${LOCALBASE}/lib/libtg_owt.a:net-im/tg_owt \
		${LOCALBASE}/lib/libtlottie.a:graphics/tlottie
LIB_DEPENDS=	libabsl_base.so:devel/abseil \
		libada.so:devel/libada \
		libavformat.so:multimedia/ffmpeg \
		libcrc32c.so:devel/crc32c \
		libdbus-1.so:devel/dbus \
		libdispatch.so:devel/libdispatch \
		libfido2.so:security/libfido2 \
		libfontconfig.so:x11-fonts/fontconfig \
		libfmt.so:devel/libfmt \
		libheif.so:graphics/libheif \
		libhunspell-1.7.so:textproc/hunspell \
		libjxl.so:graphics/libjxl \
		liblz4.so:archivers/liblz4 \
		libopenh264.so:multimedia/openh264 \
		libopus.so:audio/opus \
		libpipewire-0.3.so:multimedia/pipewire \
		libqrcodegencpp.so:graphics/qr-code-generator \
		librnnoise.so:audio/rnnoise \
		libsrtp2.so:net/libsrtp2 \
		libxxhash.so:devel/xxhash \
		libvpx.so:multimedia/libvpx

.if exists(${PORTSDIR}/net-im/tde2e)
BUILD_DEPENDS+=	${LOCALBASE}/lib/libtde2e.a:net-im/tde2e
.else
LIB_DEPENDS+=	libtde2e.so:net-im/tdlib
.endif

USES=		cmake compiler:c++20-lang desktop-file-utils gl gnome jpeg kde:6 localbase \
		minizip openal pkgconfig python:build qt:6 ssl

USE_QT=		5compat base declarative imageformats lottie shadertools svg tools:build
USE_KDE=	coreaddons kimageformats

USE_GL=		gl
USE_GNOME=	cairo glib20 glibmm26 introspection pango

WRKSRC=		${WRKDIR}/${DISTNAME}

CMAKE_ARGS=	-DTDESKTOP_API_ID=${TELEGRAM_API_ID} -DTDESKTOP_API_HASH=${TELEGRAM_API_HASH} \
		-DQT_VERSION_MAJOR=6 -DLINUX=true
CMAKE_ON=	DESKTOP_APP_USE_PACKAGED \
		DESKTOP_APP_DISABLE_AUTOUPDATE \
		DESKTOP_APP_DISABLE_CRASH_REPORTS \
		DESKTOP_APP_DISABLE_QT_PLUGINS

LDFLAGS+=	-lBlocksRuntime

OPTIONS_DEFINE=		SYSTEM_FONTS LTO NATIVE
OPTIONS_DEFAULT=	ALSA PULSEAUDIO X11 WAYLAND
OPTIONS_GROUP=		AUDIO
OPTIONS_MULTI=		DESKTOP
OPTIONS_GROUP_AUDIO=	ALSA PULSEAUDIO
OPTIONS_MULTI_DESKTOP=	X11 WAYLAND

AUDIO_DESC=		Audio backend for voice calls
DESKTOP_DESC=		Desktop integration
SYSTEM_FONTS_DESC=	Use system fonts instead of bundled patched ones
LTO_DESC=		Build with ThinLTO and LLD (faster binary, higher RAM use)
NATIVE_DESC=		Optimize for local CPU (-march=native, non-portable)

ALSA_LIB_DEPENDS=	libasound.so:audio/alsa-lib
PULSEAUDIO_LIB_DEPENDS=	libpulse.so:audio/pulseaudio
SYSTEM_FONTS_CMAKE_BOOL=	DESKTOP_APP_USE_PACKAGED_FONTS
LTO_CFLAGS=		-flto=thin
LTO_CXXFLAGS=		-flto=thin
LTO_LDFLAGS=		-flto=thin -fuse-ld=lld -Wl,--thinlto-jobs=2
NATIVE_CFLAGS=		-march=native
NATIVE_CXXFLAGS=	-march=native
WAYLAND_USE=		qt=wayland
X11_CMAKE_BOOL_OFF=	DESKTOP_APP_DISABLE_X11_INTEGRATION
X11_USES=		xorg
X11_USE=		xorg=x11,xcb,xcomposite,xdamage,xext,xfixes,xrandr,xtst
X11_LIB_DEPENDS=	libxcb-keysyms.so:x11/xcb-util-keysyms \
			libxkbcommon.so:x11/libxkbcommon

TELEGRAM_API_ID?=	601761
TELEGRAM_API_HASH?=	20a3432aab43f24bb4460fceac5ba38d

post-extract:
	${RM} -rf \
		${WRKSRC}/Telegram/ThirdParty/GSL \
		${WRKSRC}/Telegram/ThirdParty/QR \
		${WRKSRC}/Telegram/ThirdParty/TooManyCooks \
		${WRKSRC}/Telegram/ThirdParty/dispatch \
		${WRKSRC}/Telegram/ThirdParty/expected \
		${WRKSRC}/Telegram/ThirdParty/fcitx5-qt \
		${WRKSRC}/Telegram/ThirdParty/hime \
		${WRKSRC}/Telegram/ThirdParty/hunspell \
		${WRKSRC}/Telegram/ThirdParty/jemalloc \
		${WRKSRC}/Telegram/ThirdParty/jimf \
		${WRKSRC}/Telegram/ThirdParty/kcoreaddons \
		${WRKSRC}/Telegram/ThirdParty/kimageformats \
		${WRKSRC}/Telegram/ThirdParty/libcbor \
		${WRKSRC}/Telegram/ThirdParty/libfido2 \
		${WRKSRC}/Telegram/ThirdParty/lz4 \
		${WRKSRC}/Telegram/ThirdParty/minizip \
		${WRKSRC}/Telegram/ThirdParty/nimf \
		${WRKSRC}/Telegram/ThirdParty/plasma-wayland-protocols \
		${WRKSRC}/Telegram/ThirdParty/range-v3 \
		${WRKSRC}/Telegram/ThirdParty/wayland \
		${WRKSRC}/Telegram/ThirdParty/wayland-protocols \
		${WRKSRC}/Telegram/ThirdParty/xxHash

post-patch:
	${REINPLACE_CMD} -e /-Wno-maybe-uninitialized/d -e /-fstack-clash-protection/d \
		${WRKSRC}/cmake/options_linux.cmake

.include <bsd.port.mk>
