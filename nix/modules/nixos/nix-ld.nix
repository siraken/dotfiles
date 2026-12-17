# Run generic (non-Nix) Linux binaries on every NixOS host.
#
# Such binaries hard-code /lib64/ld-linux-x86-64.so.2 as their loader, which on
# NixOS is only a stub that refuses to start them. nix-ld puts a shim there that
# hands off to the real glibc loader with `programs.nix-ld.libraries` on the
# library path. Nix-built programs are unaffected.
#
# Needed by the prebuilt runtimes mise installs (node, python, …) and by what
# calls them, such as the node hooks of Claude Code plugins. The default library
# set (glibc, libstdc++, zlib, openssl, …) covers command-line tools; add to it
# only when a binary fails with "cannot open shared object file".
{
  programs.nix-ld.enable = true;
}
