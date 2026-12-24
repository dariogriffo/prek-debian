PREK_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$PREK_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <prek_version> <build_version> [architecture]"
    echo "Example: $0 0.6.2 1 arm64"
    echo "Example: $0 0.6.2 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, ppc64el, riscv64, all"
    exit 1
fi

# Upstream tags are v-prefixed (e.g. v0.6.2).
UPSTREAM_REPO="j178/prek"
UPSTREAM_TAG="v${PREK_VERSION}"
UPSTREAM_URL="https://github.com/${UPSTREAM_REPO}/releases/download/${UPSTREAM_TAG}"

# Map a Debian architecture to upstream's asset spelling. Upstream publishes
# glibc Linux builds for x86_64, aarch64, powerpc64le and riscv64gc only, so
# there is no i386, armel, armhf or s390x package.
get_prek_release() {
    local arch=$1
    case "$arch" in
        "amd64")   echo "prek-x86_64-unknown-linux-gnu" ;;
        "arm64")   echo "prek-aarch64-unknown-linux-gnu" ;;
        "ppc64el") echo "prek-powerpc64le-unknown-linux-gnu" ;;
        "riscv64") echo "prek-riscv64gc-unknown-linux-gnu" ;;
        *)         echo "" ;;
    esac
}

# glibc floor of upstream's binaries, measured with
# readelf -V -W prek | grep -o 'GLIBC_[0-9.]*' | sort -uV | tail -1
# Every arch is below bookworm's 2.36 and jammy's 2.35, so each runs on
# every suite that has the architecture.
get_libc_min() {
    case "$1" in
        "amd64")   echo "2.16" ;;
        "arm64")   echo "2.28" ;;
        "ppc64el") echo "2.17" ;;
        "riscv64") echo "2.30" ;;
    esac
}

# Upstream publishes a .sha256 per asset, but GitHub also records each
# asset's sha256 in the release metadata: the download must match it.
verify_digest() {
    local file=$1 sum
    sum=$(sha256sum "$file" | cut -d' ' -f1)
    if ! curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
            "https://api.github.com/repos/${UPSTREAM_REPO}/releases/tags/${UPSTREAM_TAG}" \
        | tr -d ' \n' | sed 's/"name":"/\n/g' \
        | grep -q "^${file}\".*\"digest\":\"sha256:${sum}\""; then
        echo "❌ $file does not match the sha256 digest GitHub records for it (or the API was unreachable; set GITHUB_TOKEN)"
        return 1
    fi
}

# The tarball holds prek-<target>/{prek,LICENSE,THIRD_PARTY_NOTICES}, so it
# extracts into a directory named after the release.
download_release() {
    local release=$1

    rm -rf "$release" || true
    rm -f "${release}.tar.gz" || true

    if ! wget -q "${UPSTREAM_URL}/${release}.tar.gz"; then
        echo "❌ Failed to download ${release}.tar.gz"
        return 1
    fi

    if ! verify_digest "${release}.tar.gz"; then
        rm -f "${release}.tar.gz"
        return 1
    fi

    if ! tar -xzf "${release}.tar.gz"; then
        echo "❌ Failed to extract ${release}.tar.gz"
        return 1
    fi
    rm -f "${release}.tar.gz"

    if [ ! -f "$release/prek" ] || [ ! -f "$release/THIRD_PARTY_NOTICES" ]; then
        echo "❌ Unexpected tarball layout for $release (missing prek or THIRD_PARTY_NOTICES)"
        return 1
    fi
    chmod +x "$release/prek"
}

# Shell completions come from running prek, and they are the same for
# every architecture, so they are generated once with the binary that runs
# on this machine (the other arches' binaries can't run in the amd64 image).
generate_completions() {
    local native_arch native_release

    case "$(uname -m)" in
        x86_64)        native_arch=amd64 ;;
        aarch64|arm64) native_arch=arm64 ;;
        *) echo "❌ No prek binary runs on $(uname -m) to generate completions"; return 1 ;;
    esac
    native_release=$(get_prek_release "$native_arch")

    if ! download_release "$native_release"; then
        echo "❌ Failed to download prek to generate completions"
        return 1
    fi

    rm -rf completions
    if ! sh debian/gen-completions.sh "$native_release/prek" completions; then
        echo "❌ Failed to generate shell completions"
        return 1
    fi
    rm -rf "$native_release"
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local prek_release

    prek_release=$(get_prek_release "$build_arch")
    if [ -z "$prek_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64, ppc64el, riscv64"
        return 1
    fi

    echo "Building for architecture: $build_arch using $prek_release"

    if ! download_release "$prek_release"; then
        echo "❌ Failed to prepare prek binary for $build_arch"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture.
    # The fixed ~griffo keeps it below a distro's own build of the same version.
    FULL_VERSION="$PREK_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "prek-$build_arch" \
        --build-arg PREK_VERSION="$PREK_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg PREK_RELEASE="$prek_release" \
        --build-arg LIBC_MIN="$(get_libc_min "$build_arch")"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "prek-$build_arch")"
    if ! docker cp "$id:/prek_$FULL_VERSION.deb" - > "./prek_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./prek_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$prek_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if ! generate_completions; then
    exit 1
fi

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building prek $PREK_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures
    ARCHITECTURES=("amd64" "arm64" "ppc64el" "riscv64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la prek_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi

rm -rf completions
