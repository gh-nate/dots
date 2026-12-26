# Copyright (c) 2026 gh-nate
# SPDX-License-Identifier: MIT

set -e

version="6.1.0"
dir="chicken-$version"
archive="$dir.tar.gz"
url="https://code.call-cc.org/releases/$version/$archive"
curl -LO "$url"
hash_suffix="sha256"
curl -LO "$url.$hash_suffix"
sha256sum -c "$archive.$hash_suffix"
tar xzf "$archive"
cd "$dir"
./configure --prefix "$HOME/.local"
make -j
make install

echo Done.
