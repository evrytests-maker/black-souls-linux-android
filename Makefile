PORT_VERSION ?= 0.1.0
INCLUDE_GAME ?= 1
GAME ?= 1
PAYLOAD_ROOT ?= $(CURDIR)/payload
MKXP_Z_BINARY ?= ../mkxp-z/mkxp-z.x86_64
MKXP_Z_STDLIB ?= ../mkxp-z/stdlib
MKXP_Z_SCRIPTS ?= ../mkxp-z/scripts
SOURCE ?= $(CURDIR)/payload
ifeq ($(INCLUDE_GAME),1)
ifeq ($(GAME),2)
APPIMAGE := dist/Black-Souls-II-Complete-$(PORT_VERSION)-x86_64.AppImage
else
APPIMAGE := dist/Black-Souls-I-Complete-$(PORT_VERSION)-x86_64.AppImage
endif
else
APPIMAGE := dist/Black-Souls-Community-$(PORT_VERSION)-x86_64.AppImage
endif

.PHONY: all appimage appimage-1 appimage-2 appimages check install doctor clean
all: appimage

appimage:
	MKXP_Z_BINARY="$(MKXP_Z_BINARY)" \
	MKXP_Z_STDLIB="$(MKXP_Z_STDLIB)" \
	MKXP_Z_SCRIPTS="$(MKXP_Z_SCRIPTS)" \
	VERSION="$(PORT_VERSION)" INCLUDE_GAME="$(INCLUDE_GAME)" GAME="$(GAME)" \
	PAYLOAD_ROOT="$(PAYLOAD_ROOT)" bash linux/build-appimage.sh

appimage-1:
	$(MAKE) appimage GAME=1

appimage-2:
	$(MAKE) appimage GAME=2

appimages: appimage-1 appimage-2

check:
	bash tools/check.sh

install: appimage
	"$(APPIMAGE)" install "$(SOURCE)"

doctor: appimage
	APPIMAGE_EXTRACT_AND_RUN=1 "$(APPIMAGE)" doctor

clean:
	rm -rf build dist
