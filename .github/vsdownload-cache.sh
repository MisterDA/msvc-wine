#!/usr/bin/env bash
#
# Helper for the CI cache of the packages downloaded by vsdownload.py.
#
#   vsdownload-cache.sh key         Print the cache key.
#   vsdownload-cache.sh populate D  Download all the packages that the CI
#                                   jobs use into the cache directory D.
#
# The cache key changes whenever the Visual Studio manifests are updated, or
# when this script or vsdownload.py change.

set -euo pipefail

cd "$(dirname "$0")/.."

# vsdownload.py arguments of every package selection used by the CI jobs.
# Keep this in sync with the jobs in .github/workflows. Selections that are
# subsets of another one (e.g. --architecture x64 or --architecture host)
# don't need to be listed.
VARIANTS=(
    "--host-arch x64"
    "--host-arch arm64"
    "--host-arch x64 --major 15"
    "--host-arch x64 --major 16"
    "--host-arch x64 --major 15 --msvc-version 14.16"
    "--host-arch x64 --major 16 --msvc-version 14.29"
    "--host-arch x64 --major 17 --msvc-version 14.30"
    "--host-arch x64 --major 17 --sdk-version 10.0.26100"
)

# Major versions whose manifest is used by the variants above.
MAJORS=(18 17 16 15)

case "${1:-}" in
key)
    key="vsdownload-$(cat "$0" vsdownload.py | sha256sum | cut -c1-16)"
    for major in "${MAJORS[@]}"; do
        version=$(./vsdownload.py --major "$major" --print-version |
                  sed -n 's/^Loaded installer manifest for //p')
        if [ -z "$version" ]; then
            echo "Unable to get the version of Visual Studio $major" >&2
            exit 1
        fi
        key="$key-$version"
    done
    echo "$key"
    ;;
populate)
    cache=${2:?missing cache directory}
    for variant in "${VARIANTS[@]}"; do
        # shellcheck disable=SC2086
        ./vsdownload.py --accept-license --only-download --cache "$cache" $variant
    done
    ;;
*)
    echo "Usage: $0 key | populate <dir>" >&2
    exit 1
    ;;
esac
