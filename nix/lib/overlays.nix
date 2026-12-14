# Shared nixpkgs overlays.
#
# Applied by every host builder (`mk-darwin-host.nix` / `mk-nixos-host.nix`), so
# a new overlay lands on all profiles at once instead of being copy-pasted per
# host.
{ inputs }:
[
  (final: _prev: {
    # Used as-is so the store paths match cache.numtide.com; any override
    # here changes them and forces a local build.
    llm-agents = inputs.llm-agents.packages.${final.stdenv.hostPlatform.system};
  })

  # WORKAROUND: the prebuilt `purs` segfaults inside ld.so (glibc 2.44) once patchelf
  # rewrites both its interpreter and its rpath in a single call, which breaks
  # the bash-completion step of the build. Running the two edits separately,
  # rpath first, yields a working binary. Drop this once nixpkgs fixes it.
  (final: prev: {
    purescript =
      if final.stdenv.hostPlatform.isLinux then
        prev.purescript.overrideAttrs (old: {
          installPhase = ''
            mkdir -p $out/bin
            PURS="$out/bin/purs"

            install -D -m555 -T purs $PURS
            chmod u+w $PURS
            patchelf --set-rpath ${old.libPath} $PURS
            patchelf --interpreter ${final.stdenv.cc.bintools.dynamicLinker} $PURS
            chmod u-w $PURS

            mkdir -p $out/share/bash-completion/completions
            $PURS --bash-completion-script $PURS > $out/share/bash-completion/completions/purs-completion.bash
          '';
        })
      else
        prev.purescript;
  })

  # WORKAROUND: flyctl's TestVersionWithoutHostname re-runs itself under
  # `/usr/bin/sandbox-exec` with a profile that denies the `kern.hostname`
  # sysctl. Inside a Nix build on macOS that nested sandbox cannot be applied
  # ("sandbox_apply: Operation not permitted"), so the test, and with it the
  # whole build, fails. The test is Darwin-only, so the skip is too.
  # Drop this once nixpkgs skips the test (flyctl 0.5.28 still runs it).
  (final: prev: {
    flyctl =
      if final.stdenv.hostPlatform.isDarwin then
        prev.flyctl.overrideAttrs (
          old:
          let
            # `go test` keeps only the last `-skip`, so extend the existing
            # pattern instead of adding a second flag.
            lib = final.lib;
            flags = old.checkFlags or [ ];
            isSkip = lib.hasPrefix "-skip=";
            skips = lib.filter isSkip flags;
            skip = "TestVersionWithoutHostname";
          in
          {
            checkFlags = lib.filter (f: !isSkip f) flags ++ [
              (if skips == [ ] then "-skip=${skip}" else "${lib.last skips}|${skip}")
            ];
          }
        )
      else
        prev.flyctl;
  })
]
