# SaferData fork release helper
#
# Manually cuts a versioned release tarball of @observablehq/notebook-kit
# and attaches it to a GitHub Release on the fork. Consumer projects pin
# to the release-asset URL — no npm registry, no consumer-side build
# step (their CI doesn't need to run npm lifecycle scripts).
#
# Prerequisites:
#   - mise installed.
#   - gh CLI authenticated against the fork repo.
#   - On `dev` (or whatever branch carries the commits you want shipped).
#
# Release procedure:
#   1. Bump "version" in package.json to e.g. "1.5.2-dev.42".
#   2. Commit + push that bump.
#   3. make -f saferdata.mk release
#
# That:
#   - Installs deps (which runs `prepare` → builds dist/).
#   - Runs `npm pack` to produce observablehq-notebook-kit-<version>.tgz.
#   - Creates and pushes tag v<version>.
#   - Creates a GitHub release at that tag with the tarball attached.
#
# Consumers then pin in their package.json:
#   "@observablehq/notebook-kit":
#     "https://github.com/SaferData/notebook-kit/releases/download/v<version>/observablehq-notebook-kit-<version>.tgz"

VERSION := $(shell mise exec -- node -p "require('./package.json').version")
TAG     := v$(VERSION)
TARBALL := observablehq-notebook-kit-$(VERSION).tgz

.PHONY: check install pack release clean

# Fail fast before installing if the tree is dirty or the tag already exists.
check:
	@if [ -n "$$(git status --porcelain)" ]; then \
	  echo "Working tree dirty; commit or stash before releasing."; \
	  exit 1; \
	fi
	@if git rev-parse "$(TAG)" >/dev/null 2>&1; then \
	  echo "Tag $(TAG) already exists; bump package.json version first."; \
	  exit 1; \
	fi

install:
	mise exec -- yarn install --frozen-lockfile

pack: install
	rm -f *.tgz
	mise exec -- npm pack

release: check pack
	git tag "$(TAG)"
	git push origin "$(TAG)"
	gh release create "$(TAG)" "$(TARBALL)" --title "$(TAG)" --generate-notes

clean:
	rm -f *.tgz
	rm -rf dist
