#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
version=0.64.7
checksum=e82e224325cbd3403fc7b68caf6c917926dc106de3af875fca4b87e3c4634038

if command -v swiftformat >/dev/null && [ "$(swiftformat --version)" = "$version" ]; then
  exec swiftformat . --cache ignore "$@"
fi

# 로컬과 CI에서 같은 버전을 사용하고, 프로젝트에 도구 의존성을 추가하지 않는다.
directory=$(mktemp -d)
trap 'rm -rf "$directory"' EXIT
curl -fsSL --retry 3 "https://github.com/nicklockwood/SwiftFormat/releases/download/$version/swiftformat.zip" \
  -o "$directory/swiftformat.zip"
echo "$checksum  $directory/swiftformat.zip" | shasum -a 256 -c -
unzip -q "$directory/swiftformat.zip" swiftformat -d "$directory"
"$directory/swiftformat" . --cache ignore "$@"
