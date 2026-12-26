APP := .build/CtrlRueditas.app
CONTENTS := $(APP)/Contents
SIGN_IDENTITY ?= -

.PHONY: app test check
app:
	swift build -c release
	mkdir -p "$(CONTENTS)/MacOS" "$(CONTENTS)/Resources" .build/AppIcon.iconset
	swift Tools/Icon.swift .build/AppIcon.iconset
	iconutil -c icns .build/AppIcon.iconset -o "$(CONTENTS)/Resources/AppIcon.icns"
	cp Info.plist "$(CONTENTS)/Info.plist"
	cp LICENSE "$(CONTENTS)/Resources/LICENSE"
	cp "$$(swift build -c release --show-bin-path)/CtrlRueditas" "$(CONTENTS)/MacOS/CtrlRueditas"
	codesign --force --sign "$(SIGN_IDENTITY)" "$(APP)"
	codesign --verify --strict "$(APP)"

test:
	swift test -c release

check:
	plutil -lint Info.plist
	$(MAKE) test
	$(MAKE) app
