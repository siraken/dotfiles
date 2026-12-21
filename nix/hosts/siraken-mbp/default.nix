{
  inputs,
  userProfile,
}:
(import ../../lib/mk-darwin-host.nix { inherit inputs userProfile; }) {
  hostName = "siraken-mbp";
  modules = [
    ../../modules/darwin/workstation.nix
    ./system.nix
    {
      # Homebrew cleanup would uninstall what only dotfiles-private declares.
      dotfiles.private.required = true;

      services = {
        spotifyd = {
          enable = true;
          settings = {
            username = userProfile.username;
            use_keyring = true;
            device_name = "spotifyd @ Kento's MacBook Pro";
            device_type = "computer";
            device = "default";
            bitrate = 320;
            backend = "portaudio";
            initial_volume = 100;
            volume_controller = "softvol";
          };
        };
      };

      homebrew = {
        taps = [
          # Installed by hand before cleanup was enabled; nothing from it is
          # installed right now.
          "novalumo/tap"
          "stablyai/orca"
        ];
        brews = [
          "apktool"
          "arduino-cli"
          "bats-core"
          "cabextract"
          "cdrtools"
          "cocoapods"
          "coursier"
          "ethereum"
          "ffmpeg"
          "giflib"
          "git-filter-repo"
          "git-secrets"
          "goreleaser"
          "gpg"
          "hashcat"
          "hydra"
          "ios-deploy"
          "jmeter"
          "jpeg"
          "libffi"
          "libiconv"
          "libpng"
          "libpq"
          "librsvg"
          "libxslt"
          "llvm"
          "luajit"
          "mas"
          "mist-cli"
          "certbot"
          "monolith"
          "mplayer"
          "mysql"
          "openssl"
          "pango"
          "pdf2svg"
          "pixman"
          "pkg-config"
          "portaudio"
          "pwgen"
          "qemu"
          "redis"
          "samba"
          "skaffold"
          "smartmontools"
          "solidity"
          "sqlite"
          "streamlink"
          "telnet"
          "testdisk"
          "tnftp"
          "watchman"
          "wego"
          "wimlib"
          "xcodegen"
          "zola"
          "pinact"

          # Already installed when cleanup was enabled; keep or drop each one
          # while taking stock. Formulae that only come in as dependencies
          # (awscli, jq, mise) are not listed: cleanup keeps every dependency
          # of what is declared, and drops it with the last formula needing it.
          "imagemagick"
          "mysql-client@8.4"
          # `openssl` now resolves to openssl@4, but nix/modules/path.nix puts
          # the keg-only openssl@3 on PATH.
          "openssl@3"
          "pdfcrack"
        ];
        casks = [
          "alt-tab"
          "appcleaner"
          "audacity"
          "background-music"
          "blackhole-2ch"
          "blackhole-16ch"
          "blackhole-64ch"
          "blender"
          "burp-suite"
          "chatgpt"
          "claude"
          "cyberduck"
          "discord"
          "docker-desktop"
          "drivedx"
          "dropbox"
          "elgato-camera-hub"
          "elgato-control-center"
          "elgato-stream-deck"
          "epic-games"
          "eqmac"
          "figma"
          "firefox"
          "firefox@developer-edition"
          "ghostty"
          "github"
          "google-chrome"
          "google-chrome@canary"
          "google-drive"
          # Formerly "cursor"; Homebrew renamed the cask.
          "grok-build-app"
          "hammerspoon"
          "handbrake-app"
          "imageoptim"
          "keycastr"
          "linear"
          "lm-studio"
          "logitech-g-hub"
          "microsoft-teams"
          "minecraft"
          "notion"
          "numi"
          "obs"
          "obsidian"
          "onedrive"
          "onyx"
          "raspberry-pi-imager"
          "raycast"
          "sdformatter"
          "session-manager-plugin"
          "sf-symbols"
          "spotify"
          "steam"
          "tableplus"
          "tor-browser"
          "transmit"
          "unity-hub"
          "visual-studio-code"
          "vlc"
          "wezterm"
          "wireshark-app"
          "xquartz"
          "zoom"
          "zulu@17"

          # Already installed when cleanup was enabled; keep or drop each one
          # while taking stock.
          "antigravity"
          "cloudflare-warp"
          "godot"
          "google-gemini"
          "homebrew-app"
          "orca"
          "ping-notifier"
          "thunderbird"
          "webtorrent"
          "whisky"
        ];
      };
    }
  ];
}
