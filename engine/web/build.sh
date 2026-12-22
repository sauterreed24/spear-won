#!/usr/bin/env bash
# Builds the engine the browser version runs on: stock Godot plus spear-won.patch, without the parts the game never uses.
#   engine/web/build.sh <work folder>
# It needs git, python3 and about 4 GB of disk, takes 15 to 40 minutes, and replaces engine/web/template.zip.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); work=$1; v=4.7.1; em=4.0.11
mkdir -p "$work" && cd "$work"
[ -d godot-$v-stable ] || { curl -fsSL "https://github.com/godotengine/godot/releases/download/$v-stable/godot-$v-stable.tar.xz" | tar -xJ; patch -d godot-$v-stable -p1 < "$here/spear-won.patch"; }
[ -d emsdk ] || { git clone -q --depth 1 https://github.com/emscripten-core/emsdk; emsdk/emsdk install $em; emsdk/emsdk activate $em; }
[ -d ve ] || { python3 -m venv ve; ve/bin/pip -q install scons; }
source emsdk/emsdk_env.sh
off=""; for m in astcenc basis_universal betsy bmp camera csg cvtt dds enet etcpak fbx glslang gltf godot_physics_2d godot_physics_3d gridmap hdr interactive_music jolt_physics jsonrpc ktx lightmapper_rd mbedtls meshoptimizer mobile_vr mono mp3 multiplayer navigation_2d navigation_3d objectdb_profiler openxr raycast tga theora tinyexr upnp vhacd visual_shader webrtc websocket webxr xatlas_unwrap zip; do off="$off module_${m}_enabled=no"; done
cd godot-$v-stable
../ve/bin/scons platform=web target=template_release threads=no optimize=speed lto=thin deprecated=no disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes $off -j"$(nproc)"
cp bin/godot.web.template_release.wasm32.nothreads.zip "$here/template.zip"
