{ lib, pkgs, ... }:

let
  sources = pkgs.callPackage ../_sources/generated.nix { };

  codex-latest =
    let
      version = sources.codex.version;
      platform = "linux-x64";
    in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "codex";
      inherit version;

      src = sources.codex.src;

      platformPackage = sources.codex-linux-x64.src;

      nativeBuildInputs = [
        pkgs.makeWrapper
      ];

      dontConfigure = true;
      dontBuild = true;

      unpackPhase = ''
        runHook preUnpack
        mkdir codex codex-${platform}
        tar -xzf "$src" -C codex --strip-components=1
        tar -xzf "$platformPackage" -C codex-${platform} --strip-components=1
        runHook postUnpack
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p \
          "$out/lib/node_modules/@openai/codex" \
          "$out/lib/node_modules/@openai/codex-${platform}" \
          "$out/bin"

        cp -r codex/. "$out/lib/node_modules/@openai/codex/"
        cp -r codex-${platform}/. "$out/lib/node_modules/@openai/codex-${platform}/"

        chmod +x "$out/lib/node_modules/@openai/codex/bin/codex.js"
        chmod +x "$out/lib/node_modules/@openai/codex-${platform}/vendor/x86_64-unknown-linux-musl/bin/codex"

        makeWrapper ${pkgs.nodejs}/bin/node "$out/bin/codex" \
          --add-flags "$out/lib/node_modules/@openai/codex/bin/codex.js" \
          --prefix PATH : ${lib.makeBinPath [
            pkgs.bubblewrap
            pkgs.ripgrep
          ]}

        runHook postInstall
      '';

      meta = {
        description = "Lightweight coding agent that runs in your terminal";
        homepage = "https://github.com/openai/codex";
        changelog = "https://raw.githubusercontent.com/openai/codex/refs/tags/rust-v${version}/CHANGELOG.md";
        license = lib.licenses.asl20;
        mainProgram = "codex";
        platforms = [ "x86_64-linux" ];
      };
    };

  navicat-mysql = pkgs.navicat-premium.overrideAttrs (finalAttrs: previousAttrs: {
    pname = "navicat-mysql";
    version = "17.3.9";

    src = pkgs.appimageTools.extract {
      inherit (finalAttrs) pname version;
      src = pkgs.fetchurl {
        url = "https://dn.navicat.com/download/navicat17-mysql-en-x86_64.AppImage";
        hash = "sha256-4DEkdT53yXbHgVA9h9pzghO+N2UxlJRCxp5Oy9P68cM=";
      };
    };

    installPhase = previousAttrs.installPhase + ''
      ln -s $out/bin/navicat $out/bin/navicat-mysql
    '';

    preFixup = ''
      rm -f $out/lib/libselinux.so.1
      ln -s ${pkgs.libselinux.out}/lib/libselinux.so.1 $out/lib/libselinux.so.1

      if [ -e $out/lib/glib/libglib-2.0.so.0 ]; then
        rm $out/lib/glib/libglib-2.0.so.0
        ln -s ${pkgs.glib.out}/lib/libglib-2.0.so.0 $out/lib/glib/libglib-2.0.so.0
      fi

      for libpq in $out/lib/pq-g/libpq.so.5.5 $out/lib/pq-g/libpq_ce.so.5.5; do
        if [ -e "$libpq" ]; then
          patchelf --replace-needed libcrypt.so.1 ${pkgs.libxcrypt}/lib/libcrypt.so.2 "$libpq"
          patchelf --replace-needed libselinux.so.1 ${pkgs.libselinux.out}/lib/libselinux.so.1 "$libpq"
        fi
      done

      wrapQtApp $out/bin/navicat \
        --prefix LD_LIBRARY_PATH : ${
          lib.makeLibraryPath [
            pkgs.e2fsprogs
            pkgs.expat
            pkgs.fontconfig
            pkgs.freetype
            pkgs.glib
            pkgs.glibc
            pkgs.harfbuzz
            pkgs.libGL
            pkgs.libx11
            pkgs.libgpg-error
            pkgs.libsecret
            pkgs.libselinux
            pkgs.libxcb
            pkgs.libxkbcommon
            pkgs.p11-kit
            pkgs.pango
          ]
        }:$out/lib \
        --set QT_PLUGIN_PATH $out/plugins \
        --set QT_QPA_PLATFORM xcb \
        --set QT_STYLE_OVERRIDE Fusion \
        --chdir $out
    '';

    meta = previousAttrs.meta // {
      homepage = "https://www.navicat.com/products/navicat-for-mysql";
      changelog = "https://www.navicat.com/products/navicat-for-mysql-release-note";
      description = "Database development tool for MySQL and MariaDB";
      platforms = [ "x86_64-linux" ];
      mainProgram = "navicat-mysql";
    };
  });

  # Bibliotecas que os apps Electron empacotados em .deb precisam em runtime
  electronRuntimeDependencies = with pkgs; [
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    glib
    gtk3
    libayatana-appindicator
    libcap_ng
    libdrm
    libgbm
    libGL
    libnotify
    libsecret
    libuuid
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libXtst
    mesa
    nspr
    nss
    pango
    libseccomp
    systemd
  ];

  t3code =
    let
      version = sources.t3code.version;
    in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "t3code";
      inherit version;

      src = sources.t3code.src;

      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        dpkg
        makeWrapper
      ];

      buildInputs = electronRuntimeDependencies;

      # O app embute a variante musl de um módulo nativo (ffi-rs) que não é
      # usada em glibc; ignora a dependência para o autoPatchelf não falhar.
      autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

      dontConfigure = true;
      dontBuild = true;

      unpackPhase = ''
        runHook preUnpack
        dpkg-deb --fsys-tarfile "$src" | tar --no-same-owner --no-same-permissions -xf -
        runHook postUnpack
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p "$out/bin" "$out/lib" "$out/share"
        cp -r "opt/T3 Code (Nightly)" "$out/lib/t3code"

        cp -r usr/share/applications "$out/share/"
        cp -r usr/share/icons "$out/share/"

        substituteInPlace "$out/share/applications/t3code.desktop" \
          --replace-fail '"/opt/T3 Code (Nightly)/t3code"' "$out/bin/t3code"

        makeWrapper "$out/lib/t3code/t3code" "$out/bin/t3code" \
          --add-flags --no-sandbox \
          --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath electronRuntimeDependencies}:$out/lib/t3code \
          --prefix PATH : ${lib.makeBinPath [
            pkgs.xdg-utils
          ]} \
          --set-default NIXOS_OZONE_WL 1

        runHook postInstall
      '';

      meta = {
        description = "Desktop app for coding agents (nightly channel)";
        homepage = "https://t3.codes/";
        mainProgram = "t3code";
        platforms = [ "x86_64-linux" ];
      };
    };

  orca =
    pkgs.stdenvNoCC.mkDerivation {
      pname = "orca";
      inherit (sources.orca) version src;

      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        dpkg
        makeWrapper
      ];

      buildInputs = electronRuntimeDependencies;

      # O app embute variantes musl de módulos nativos (koffi, orcad) que não
      # são usadas em glibc; ignora a dependência para o autoPatchelf não falhar.
      autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

      dontConfigure = true;
      dontBuild = true;

      unpackPhase = ''
        runHook preUnpack
        dpkg-deb --fsys-tarfile "$src" | tar --no-same-owner --no-same-permissions -xf -
        runHook postUnpack
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p "$out/bin" "$out/lib" "$out/share"
        cp -r opt/Orca "$out/lib/orca"

        cp -r usr/share/applications "$out/share/"
        cp -r usr/share/icons "$out/share/"

        substituteInPlace "$out/share/applications/orca-ide.desktop" \
          --replace-fail "/opt/Orca/orca-ide" "$out/bin/orca-ide"

        # Terminais do T3 Code exportam ELECTRON_RUN_AS_NODE=1, que faria o
        # Electron rodar como Node puro e recusar --no-sandbox.
        makeWrapper "$out/lib/orca/orca-ide" "$out/bin/orca-ide" \
          --unset ELECTRON_RUN_AS_NODE \
          --add-flags --no-sandbox \
          --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath electronRuntimeDependencies}:$out/lib/orca \
          --prefix PATH : ${lib.makeBinPath [
            pkgs.xdg-utils
          ]} \
          --set-default NIXOS_OZONE_WL 1

        runHook postInstall
      '';

      meta = {
        description = "IDE for running coding agents in parallel worktrees";
        homepage = "https://orca.dev/";
        mainProgram = "orca-ide";
        platforms = [ "x86_64-linux" ];
      };
    };

  claude-code =
    let
      version = sources.claude-code.version;
    in
    pkgs.stdenvNoCC.mkDerivation {
      pname = "claude-code";
      inherit version;

      src = sources.claude-code.src;

      nativeBuildInputs = with pkgs; [
        autoPatchelfHook
        makeWrapper
      ];

      buildInputs = with pkgs; [
        stdenv.cc.cc.lib
        zlib
      ];

      dontUnpack = true;
      dontStrip = true;

      installPhase = ''
        runHook preInstall
        install -Dm755 "$src" "$out/bin/claude"
        runHook postInstall
      '';

      postFixup = ''
        wrapProgram "$out/bin/claude" \
          --argv0 claude \
          --set DISABLE_AUTOUPDATER 1 \
          --set DISABLE_INSTALLATION_CHECKS 1 \
          --set-default DISABLE_NON_ESSENTIAL_MODEL_CALLS 1 \
          --set DISABLE_TELEMETRY 1 \
          --set CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC 1
      '';

      meta = {
        description = "Anthropic's terminal-based AI coding agent";
        homepage = "https://claude.ai";
        license = lib.licenses.unfree;
        mainProgram = "claude";
        platforms = [ "x86_64-linux" ];
      };
    };
  # Binário Go estático (variante sem plugins), não precisa de autoPatchelf.
  cliproxyapi = pkgs.stdenvNoCC.mkDerivation {
    pname = "cliproxyapi";
    version = sources.cliproxyapi.version;

    src = sources.cliproxyapi.src;
    sourceRoot = ".";

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;

    installPhase = ''
      runHook preInstall
      install -Dm755 cli-proxy-api "$out/bin/cli-proxy-api"
      runHook postInstall
    '';

    meta = {
      description = "Proxy that exposes CLI/OAuth model accounts as OpenAI/Claude/Gemini compatible APIs";
      homepage = "https://github.com/router-for-me/CLIProxyAPI";
      license = lib.licenses.mit;
      mainProgram = "cli-proxy-api";
      platforms = [ "x86_64-linux" ];
    };
  };
in

{
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    wget
    unzip
    git
    gnumake
    btop
    kitty
    awww
    waybar
    wofi
    bubblewrap
    grim
    slurp
    wl-clipboard
    cliphist
    libnotify
    mako
    hyprlock
    hypridle
    intel-gpu-tools
    brightnessctl
    mpv
    vlc
    libreoffice
    qbittorrent
    gh
    nodejs
    docker-compose
    lazydocker
    wiremix
    nerd-fonts.jetbrains-mono
    vscode
    google-chrome
    moonlight-qt
    navicat-mysql
    t3code
    orca
    cliproxyapi
    claude-code
    obs-studio
  ];
}
