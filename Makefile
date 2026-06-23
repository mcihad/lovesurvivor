APP_NAME := Geometric Survivor
APP_SLUG := geometric-survivor
APP_EXE := GeometricSurvivor
VERSION ?= dev
LOVE_VERSION ?= 11.5

DIST_DIR := dist
BUILD_DIR := .build
RUNTIME_DIR := $(BUILD_DIR)/runtime
PACKAGE_DIR := $(BUILD_DIR)/package

LOVE_FILE := $(DIST_DIR)/$(APP_SLUG)-$(VERSION).love
GAME_FILES := main.lua conf.lua README.md $(shell find src assets data -type f | sort)

LOVE_BIN ?= $(shell command -v love 2>/dev/null)
LINUX_ARCH ?= $(shell uname -m)
LINUX_ZIP := $(DIST_DIR)/$(APP_SLUG)-$(VERSION)-linux-$(LINUX_ARCH).zip
LINUX_STAGE := $(PACKAGE_DIR)/linux
LINUX_PACKAGE := $(LINUX_STAGE)/$(APP_SLUG)
LINUX_STAMP := $(LINUX_STAGE)/.prepared

WINDOWS_RUNTIME_URL ?= https://github.com/love2d/love/releases/download/$(LOVE_VERSION)/love-$(LOVE_VERSION)-win64.zip
WINDOWS_RUNTIME_ARCHIVE ?= $(RUNTIME_DIR)/love-$(LOVE_VERSION)-win64.zip
WINDOWS_ZIP := $(DIST_DIR)/$(APP_SLUG)-$(VERSION)-windows-x86_64.zip
WINDOWS_STAGE := $(PACKAGE_DIR)/windows
WINDOWS_RUNTIME_UNPACKED := $(WINDOWS_STAGE)/runtime
WINDOWS_PACKAGE := $(WINDOWS_STAGE)/$(APP_SLUG)
WINDOWS_STAMP := $(WINDOWS_STAGE)/.prepared

MACOS_RUNTIME_URL ?= https://github.com/love2d/love/releases/download/$(LOVE_VERSION)/love-$(LOVE_VERSION)-macos.zip
MACOS_RUNTIME_ARCHIVE ?= $(RUNTIME_DIR)/love-$(LOVE_VERSION)-macos.zip
MACOS_ZIP := $(DIST_DIR)/$(APP_SLUG)-$(VERSION)-macos.zip
MACOS_STAGE := $(PACKAGE_DIR)/macos
MACOS_RUNTIME_UNPACKED := $(MACOS_STAGE)/runtime
MACOS_PACKAGE := $(MACOS_STAGE)/$(APP_SLUG)
MACOS_STAMP := $(MACOS_STAGE)/.prepared

REQUESTED_PACKAGES := $(filter linux windows macos,$(MAKECMDGOALS))

.DEFAULT_GOAL := help

.PHONY: help pack love linux windows macos pack-linux pack-windows pack-macos clean

help:
	@printf '%s\n' \
		'Geometric Survivor paketleme komutlari:' \
		'  make pack linux              Linux paketi olusturur' \
		'  make pack windows            Windows x86_64 paketi olusturur' \
		'  make pack macos              macOS uygulama paketi olusturur' \
		'  make love                    Yalnizca tasinabilir .love arsivi olusturur' \
		'  make clean                   Uretilen dosyalari temizler' \
		'' \
		'Ornek surumlu paket: make VERSION=1.0.0 pack linux'

pack:
	@if [ -z "$(REQUESTED_PACKAGES)" ]; then \
		printf '%s\n' 'Kullanim: make pack <linux|windows|macos>'; \
		exit 2; \
	fi

love: $(LOVE_FILE)

linux: $(LINUX_ZIP) $(LINUX_STAMP)
	@printf 'Paket hazir: %s\n' "$(LINUX_ZIP)"
	@printf 'Acik paket: %s\n' "$(LINUX_PACKAGE)"

windows: $(WINDOWS_ZIP) $(WINDOWS_STAMP)
	@printf 'Paket hazir: %s\n' "$(WINDOWS_ZIP)"
	@printf 'Acik paket: %s\n' "$(WINDOWS_PACKAGE)"

macos: $(MACOS_ZIP) $(MACOS_STAMP)
	@printf 'Paket hazir: %s\n' "$(MACOS_ZIP)"
	@printf 'Acik paket: %s\n' "$(MACOS_PACKAGE)"

pack-linux: linux

pack-windows: windows

pack-macos: macos

$(LOVE_FILE): $(GAME_FILES) Makefile
	@mkdir -p "$(DIST_DIR)"
	@rm -f "$@"
	@zip -q -9 -r "$@" main.lua conf.lua README.md src assets data
	@printf 'Olusturuldu: %s\n' "$@"

$(LINUX_STAMP): $(LOVE_FILE)
	@if [ -z "$(LOVE_BIN)" ] || [ ! -x "$(LOVE_BIN)" ]; then \
		printf '%s\n' 'Hata: Linux paketi icin love calistirilabilir dosyasi bulunamadi.'; \
		exit 2; \
	fi
	@rm -rf "$(LINUX_PACKAGE)"
	@mkdir -p "$(LINUX_PACKAGE)"
	@cat "$(LOVE_BIN)" "$(LOVE_FILE)" > "$(LINUX_PACKAGE)/$(APP_SLUG)"
	@chmod +x "$(LINUX_PACKAGE)/$(APP_SLUG)"
	@cp "$(LOVE_FILE)" "$(LINUX_PACKAGE)/"
	@printf '%s\n' \
		'Geometric Survivor - Linux' \
		'' \
		"Oyunu baslatmak icin ./$(APP_SLUG) komutunu calistirin." \
		'Bu Linux ikilisi sistem kutuphanelerini kullanir.' \
		> "$(LINUX_PACKAGE)/README.txt"
	@touch "$@"

$(LINUX_ZIP): $(LINUX_STAMP)
	@rm -f "$@"
	@cd "$(LINUX_STAGE)" && zip -q -9 -r "$(abspath $@)" "$(APP_SLUG)"
	@printf 'Olusturuldu: %s\n' "$@"

$(WINDOWS_RUNTIME_ARCHIVE):
	@mkdir -p "$(dir $@)"
	@command -v curl >/dev/null || { printf '%s\n' 'Hata: Windows runtime indirmesi icin curl gerekli.'; exit 2; }
	@printf 'Indiriliyor: %s\n' "$(WINDOWS_RUNTIME_URL)"
	@curl --location --fail --retry 2 --silent --show-error --output "$@" "$(WINDOWS_RUNTIME_URL)"

$(WINDOWS_STAMP): $(LOVE_FILE) $(WINDOWS_RUNTIME_ARCHIVE)
	@rm -rf "$(WINDOWS_STAGE)"
	@mkdir -p "$(WINDOWS_RUNTIME_UNPACKED)" "$(WINDOWS_PACKAGE)"
	@unzip -q "$(WINDOWS_RUNTIME_ARCHIVE)" -d "$(WINDOWS_RUNTIME_UNPACKED)"
	@set -eu; \
		runtime_exe="$$(find "$(WINDOWS_RUNTIME_UNPACKED)" -type f -name love.exe -print -quit)"; \
		if [ -z "$$runtime_exe" ]; then printf '%s\n' 'Hata: Windows runtime icinde love.exe bulunamadi.'; exit 2; fi; \
		runtime_path="$$(dirname "$$runtime_exe")"; \
		cp -a "$$runtime_path"/. "$(WINDOWS_PACKAGE)/"
	@cat "$(WINDOWS_PACKAGE)/love.exe" "$(LOVE_FILE)" > "$(WINDOWS_PACKAGE)/$(APP_EXE).exe"
	@rm -f "$(WINDOWS_PACKAGE)/love.exe" "$(WINDOWS_PACKAGE)/lovec.exe"
	@printf '%s\n' \
		'Geometric Survivor - Windows' \
		'' \
		"Oyunu baslatmak icin $(APP_EXE).exe dosyasini acin." \
		> "$(WINDOWS_PACKAGE)/README.txt"
	@touch "$@"

$(WINDOWS_ZIP): $(WINDOWS_STAMP)
	@rm -f "$@"
	@cd "$(WINDOWS_STAGE)" && zip -q -9 -r "$(abspath $@)" "$(APP_SLUG)"
	@printf 'Olusturuldu: %s\n' "$@"

$(MACOS_RUNTIME_ARCHIVE):
	@mkdir -p "$(dir $@)"
	@command -v curl >/dev/null || { printf '%s\n' 'Hata: macOS runtime indirmesi icin curl gerekli.'; exit 2; }
	@printf 'Indiriliyor: %s\n' "$(MACOS_RUNTIME_URL)"
	@curl --location --fail --retry 2 --silent --show-error --output "$@" "$(MACOS_RUNTIME_URL)"

$(MACOS_STAMP): $(LOVE_FILE) $(MACOS_RUNTIME_ARCHIVE)
	@rm -rf "$(MACOS_STAGE)"
	@mkdir -p "$(MACOS_RUNTIME_UNPACKED)" "$(MACOS_PACKAGE)"
	@unzip -q "$(MACOS_RUNTIME_ARCHIVE)" -d "$(MACOS_RUNTIME_UNPACKED)"
	@set -eu; \
		runtime_app="$$(find "$(MACOS_RUNTIME_UNPACKED)" -type d -name love.app -print -quit)"; \
		if [ -z "$$runtime_app" ]; then printf '%s\n' 'Hata: macOS runtime icinde love.app bulunamadi.'; exit 2; fi; \
		cp -a "$$runtime_app" "$(MACOS_PACKAGE)/$(APP_NAME).app"
	@sed -i \
		-e '/<key>CFBundleIdentifier<\/key>/{n;s#<string>.*</string>#<string>com.lovesurvivor.geometricsurvivor</string>#;}' \
		-e '/<key>CFBundleName<\/key>/{n;s#<string>.*</string>#<string>$(APP_NAME)</string>#;}' \
		"$(MACOS_PACKAGE)/$(APP_NAME).app/Contents/Info.plist"
	@cp "$(LOVE_FILE)" "$(MACOS_PACKAGE)/$(APP_NAME).app/Contents/Resources/game.love"
	@printf '%s\n' \
		'Geometric Survivor - macOS' \
		'' \
		"Oyunu baslatmak icin $(APP_NAME).app uygulamasini acin." \
		> "$(MACOS_PACKAGE)/README.txt"
	@touch "$@"

$(MACOS_ZIP): $(MACOS_STAMP)
	@rm -f "$@"
	@cd "$(MACOS_STAGE)" && zip -q -9 -r -y "$(abspath $@)" "$(APP_SLUG)"
	@printf 'Olusturuldu: %s\n' "$@"

clean:
	@rm -rf "$(BUILD_DIR)" "$(DIST_DIR)"
	@printf '%s\n' 'Paketleme ciktilari temizlendi.'
