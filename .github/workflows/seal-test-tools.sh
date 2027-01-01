# Sourced by the sealed build's wheel-test step (seal-build.yml) from the Pillow checkout,
# after the wheel is built and installed: installs the optional tools and Python packages
# Pillow's test suite uses when present, so those tests run instead of skipping.
# Packages that only ship binary wheels for some interpreters (numpy, cffi, Qt) are
# installed where a wheel existed at the release date; their tests skip elsewhere.
echo "::group::Install optional test tools"
if [ -n "$IS_MACOS" ]; then
    # Homebrew compiles from source on macOS Intel (Tier 3) -> take the tools from conda-forge
    mamba_arch=osx-64
    if [ "$(uname -m)" = arm64 ]; then mamba_arch=osx-arm64; fi
    curl -fsSL "https://micro.mamba.pm/api/micromamba/${mamba_arch}/latest" | tar -xj -C /tmp bin/micromamba
    /tmp/bin/micromamba create -y -q -r /tmp/seal-mamba -p /tmp/seal-tools -c conda-forge ghostscript netpbm
    # appended (not prepended) so only gs / ppm* resolve from the conda env
    export PATH="$PATH:/tmp/seal-tools/bin"
    # macOS names the Polish locale pl_PL.ISO8859-2; Python's "polish" alias needs it as-is
    mkdir -p /tmp/seal-locale
    for l in /usr/share/locale/*; do ln -sf "$l" /tmp/seal-locale/; done
    ln -sf /usr/share/locale/pl_PL.ISO8859-2 /tmp/seal-locale/polish
    export PATH_LOCALE=/tmp/seal-locale
elif [ -n "$IS_ALPINE" ]; then
    apk add ghostscript netpbm netpbm-extras libjpeg-turbo-utils xvfb
else
    DEBIAN_FRONTEND=noninteractive apt-get install -y ghostscript netpbm libjpeg-turbo-progs xvfb xauth locales \
        libegl1 libgl1 libxkbcommon-x11-0 libxcb-cursor0 libxcb-icccm4 libxcb-image0 libxcb-keysyms1 \
        libxcb-randr0 libxcb-render-util0 libxcb-shape0 libdbus-1-3 libfontconfig1
    locale-gen pl_PL pl_PL.UTF-8
fi
if [ -z "$IS_MACOS" ]; then
    Xvfb :99 -screen 0 1024x768x24 >/dev/null 2>&1 &
    export DISPLAY=:99
fi
python3 -m pip install ipython
pkgs="numpy cffi PyQt6"
# Qt ships CPython-only wheels
if [ "$(python3 -c 'import sys; print(sys.implementation.name)')" = pypy ]; then pkgs="numpy cffi"; fi
for pkg in $pkgs; do
    if python3 -m pip install --only-binary=:all: "$pkg"; then
        echo "seal: installed $pkg"
    else
        echo "seal: no $pkg wheel for this Python/platform at the release date; its tests skip"
    fi
done
echo "::endgroup::"
