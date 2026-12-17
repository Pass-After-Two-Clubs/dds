# Embedding DDS in Flutter

Build Android and web artifacts from the same DDS revision. Use a platform-neutral
Dart interface, such as a future returning the 20 double-dummy trick counts for
a PBN deal. Use a conditional import with `dart.library.js_interop` for the
web implementation so the web build does not import `dart:ffi`.

Both APIs return `1` on success and order the table by strain (S, H, D, C,
NT), then hand (N, E, S, W). Pass a deal string such as
`N:QJ6.K652.J85.T98 873.J97.AT764.Q4 K5.T83.KQ9.A7652 AT942.AQ4.32.KJ3`
as a NUL-terminated string on the native side.

## Android

Use Android NDK r28 or newer. Point `ANDROID_NDK_HOME` at that installation.
The toolchain targets Android API 23. Set the Flutter app's minimum SDK to
23 or higher.

```sh
bazelisk build --config=android --config=opt \
    --repo_env=ANDROID_NDK_HOME="$ANDROID_NDK_HOME" \
    --platforms=//android:arm64-v8a //jni:dds_shared
```

Copy `bazel-bin/jni/libdds.so` to
`android/app/src/main/jniLibs/arm64-v8a/libdds.so` in the Flutter app. Repeat
with `--platforms=//android:x86_64` for an x86-64 emulator and copy it under
`jniLibs/x86_64/`. Copy each build before switching targets because
`bazel-bin` points to the most recent configuration.

Use the declarations in [dds_c_api.h](../library/src/api/dds_c_api.h) to
bind `dds_c_create_solvercontext_default`, `dds_c_calc_dd_table_pbn` and
`dds_c_destroy_solvercontext`. Open `libdds.so` with `dart:ffi`, zero-fill
the `DdTableDealPBN` struct, and copy the PBN bytes into its 80-byte `cards`
field, leaving space for the terminator. The function writes to a caller-owned
`DdTableResults` struct. Run calls in a background isolate and keep each DDS
context owned by a single caller. Destroy the context when finished.

Check the built ELF architecture, 16 KB load segment alignment, and exported
FFI symbols using the NDK's `llvm-readelf`:

```sh
bash android/check_shared_library.sh /path/to/llvm-readelf bazel-bin/jni/libdds.so arm64-v8a
```

## WebAssembly

Run `./web/update_wasm.sh` and serve the generated `web/dds_web_wasm.js`
and `web/dds_web_wasm.wasm` with the app. Follow the
[Wasm build guide](wasm_build.md) for cross-origin isolation headers required
by the pthread build.

Load the generated script with `importScripts` in a dedicated classic web worker. Fetch the Wasm bytes and
initialize its Emscripten factory with `createDdsModule({wasmBinary})`.
For each request, allocate 80 bytes for the result, call
`dds_web_calc_table` via `module.ccall` with a string and result pointer,
and read 20 consecutive `i32` values via `module.getValue` on success. Free
the result buffer in a `finally` block. Use `dart:js_interop` and
`package:web` in the Flutter web implementation to exchange requests and
results with the worker.

The [existing Wasm smoke test](../web/tests/dds_web_wasm_node.mjs) verifies
all 20 values for the same sample PBN deal.
