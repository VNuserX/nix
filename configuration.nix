{ config, pkgs, lib, ... }:

{ 
  imports = [
    ./hardware-configuration.nix
    ./modules/users/nuser.nix
    ./modules/shells/zsh.nix
    ./modules/tools/fzf.nix
    ./modules/desktop/sway.nix
    ./modules/desktop/rofi.nix
    ./modules/services/ollama.nix
    ./modules/services/pipewire.nix
  ];

  # Bootloader settings
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [ "nix-command" "flakes" ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      persistent = true;
      options = "--delete-older-than 30d";
    };
  };

  # Declarative Brave Debloat & Hardening Policy (Modern)
  environment.etc."brave/policies/managed/debloat.json".text = builtins.toJSON {
    # 1. Disable Crypto / Web3
    BraveRewardsDisabled = true;
    BraveWalletDisabled = true;

    # 2. Disable AI & Built-in Services
    BraveAIChatEnabled = false;
    BraveVPNDisabled = true;
    TorDisabled = true;
    BraveNewsDisabled = true;
    BraveTalkDisabled = true;
    BraveSpeedreaderEnabled = false;

    # 3. Strip Telemetry & Background Pings
    BraveP3AEnabled = false;
    BraveStatsPingEnabled = false;
    BraveWebDiscoveryEnabled = false;
    MetricsReportingEnabled = false;
    FeedbackSurveysEnabled = false;

    # 4. Browser Cleanliness & Modern Autofill Blocking
    PasswordManagerEnabled = true;
    BackgroundModeEnabled = false;
    AutofillSettings = [
      {
        url_pattern = "*";
        blocked_types = [
          "contact_info"
          "payments"
          "identity_docs"
          "travel"
        ];
      }
    ];
  };

  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-wlr
    ];
    config.common.default = [ "gtk" ];
  };

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    LIBVA_DRIVER_NAME = "iHD";
  };

  modules = {
    user.enable = true;
    user.name = "nuser";
    
    zsh.enable = true;
    zsh.powerlevel10k = true;

    fzf.enable = true;
    fzf.enablePreviews = true;
   
    sway.enable = true;
    
    pipewire.enable = true;
    pipewire.pulse = true;
  };

  zramSwap = {
    enable = true;
    memoryPercent = 25;
  };

  environment.variables.GTK_THEME = "Adwaita:dark";

  virtualisation.docker.enable = true;

  security.rtkit.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        Experimental = true;
        FastConnectable = true;
      };
      Policy = {
        AutoEnable = true;
      };
    };
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver
      libva-utils
      vpl-gpu-rt
    ];
  };

  nixpkgs.config.allowUnfree = true;

  services.envfs.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      zlib
      zstd
      stdenv.cc.cc
      curl
      openssl
    ];
  };

  services.cron = {
    enable = true;
    systemCronJobs = [
      "*/5 * * * *  nuser  /home/nuser/vault/sync-passwords.sh"
      "0 17 * * *   nuser  /home/nuser/scripts/backup.sh"
    ];
  };

  services.blueman.enable = true;
  services.resolved.enable = true;

  services.upower.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;

    extraConfig.pipewire = {
      "99-disable-bell" = {
        "context.properties" = {
          "module.x11.bell" = false;
        };
      };
    };
  };
  services.pulseaudio.enable = false;

  users.defaultUserShell = pkgs.zsh;
  users.users.nuser = {
    shell = pkgs.zsh;
    extraGroups = [ "wheel" "networkmanager" "audio" "bluetooth" "docker" ];
  };

  programs.dconf = {
    enable = true;
    profiles.user.databases = [{
      settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";
    }];
  };

  systemd.services.twingate.wantedBy = lib.mkForce [ ];

  fileSystems."/boot".options = lib.mkForce [ "fmask=0077" "dmask=0077" ];

  networking.hostName = "nixos-nuser";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/Riga";

  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;
  services.gnome.gcr-ssh-agent.enable = false;

  # NEW: keep login keyring encrypted with the current password whenever
  # `passwd` is used — prevents Brave/foot/keyring asking for the OLD password
  security.pam.services.passwd.enableGnomeKeyring = true;

  programs.ssh.startAgent = true;

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  environment.systemPackages = with pkgs; [
    brave
    tree
    killall
    bash 
    vim
    neovim
    git
    firefox
    keepassxc
    rofi
    thunar
    cliphist
    swappy
    meld
    glib
    pwvucontrol
    appimage-run
    btop
    blueman
    networkmanagerapplet
    joplin-desktop
    tree-sitter
    gcc
    gnumake
    libnotify
    wlsunset
    unzip
    ripgrep
    fd
    gnupg
    terraform-docs
    argo-workflows
    seahorse
  ];

  fonts = {
    packages = with pkgs; [
      font-awesome_4
      nerd-fonts.jetbrains-mono
      nerd-fonts.iosevka
      nerd-fonts.hack
      nerd-fonts.caskaydia-mono   # Cascadia Mono Nerd Font (Win11 Terminal look)
      font-awesome
    ];
  };

  system.stateVersion = "26.05";
}
