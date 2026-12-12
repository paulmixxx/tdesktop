#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "$0")"
build_env=(docker run --rm --user "$(id -u):$(id -g)"
    -v "$PWD:/usr/src/tdesktop" -e CARGO_BUILD_JOBS=2
    ghcr.io/telegramdesktop/tdesktop/centos_env:latest)

if [[ ! -f out/build-Debug.ninja ]]; then
    git submodule update --init --recursive
    python3 .agents/skills/process-inbox/scripts/workspace.py build-wait
    "${build_env[@]}" Telegram/configure.sh -D CMAKE_CONFIGURATION_TYPES=Debug \
        -D CMAKE_C_FLAGS_DEBUG=-O0 -D CMAKE_CXX_FLAGS_DEBUG=-O0 \
        -D DESKTOP_APP_SPECIAL_TARGET=linux -D TDESKTOP_API_TEST=ON \
        -D DESKTOP_APP_DISABLE_AUTOUPDATE=ON
fi

python3 .agents/skills/process-inbox/scripts/workspace.py build-wait
"${build_env[@]}" cmake --build out --config Debug --target Telegram --parallel 4
mkdir -p -m 700 out/local-profile
exec "$PWD/out/Debug/Telegram" -noupdate -workdir "$PWD/out/local-profile"
