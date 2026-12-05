#!/bin/bash
# cc wrapper for the playground (installed as the server's `cc`, e.g.
# /opt/pat/bin/cc): with
# PATPLAY_NO_LTO=1 (set in patplay.service), drop -flto so patc's runtime
# and program objects are native, not LLVM bitcode — wasm-ld then links
# without its LTO passes (~1 s saved per playground build; the module is
# bigger and a little slower to run). Without the variable, plain clang.
if [ -n "$PATPLAY_NO_LTO" ]; then
  args=()
  for a in "$@"; do
    case "$a" in
      -flto|-flto=*) ;;
      *) args+=("$a") ;;
    esac
  done
  exec /usr/bin/clang "${args[@]}"
fi
exec /usr/bin/clang "$@"
