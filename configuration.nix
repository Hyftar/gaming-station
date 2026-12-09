{ config, pkgs, pkgs-unstable, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/nvme0n1";
  boot.loader.grub.useOSProber = true;
  boot.kernelPackages = pkgs.linuxPackages_6_12;
  boot.kernel.sysctl = {
    "vm.max_map_count" = 2147483642;
  };

  networking.hostName = "kalista";

  users.users."hyftar" = {
    isNormalUser = true;
    description = "Simon Landry";
    extraGroups = [ "networkmanager" "wheel" "docker" "uinput" ];
    packages = with pkgs; [
      discord
      prismlauncher
      runelite
      # Local copy until nixpkgs PR #547255 is merged; then switch to pkgs.jagex-launcher.
      (callPackage ./pkgs/jagex-launcher/package.nix { })
    ];
  };

  time.timeZone = "America/Toronto";
  i18n.defaultLocale = "en_CA.UTF-8";

  networking.networkmanager.enable = true;

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    wayland.compositor = "kwin";
    theme = "breeze";
  };

  services.desktopManager.plasma6.enable = true;

  services.printing = {
    enable = true;
    drivers = with pkgs; [
      gutenprint
    ];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  services.xserver = {
    enable = true;
    videoDrivers = [ "nvidia" ];
    xkb.options = "compose:ralt";
  };

  services.openssh.enable = true;

  programs.firefox.enable = true;
  programs.gamemode.enable = true;

  # Lets the Jagex Launcher start the RuneLite AppImage it downloads.
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  virtualisation.docker.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
      curl
      glib
      nodejs
    ];
  };

  environment.systemPackages = with pkgs; [
    kdePackages.ark
    kdePackages.spectacle
    kdePackages.kate
    kdePackages.kdepim-addons
    kdePackages.akonadi-calendar
    vim
    pkgs-unstable.google-chrome
    wget
    curl
    git
    pkgs-unstable.zed-editor
    (runCommand "zed-cli-alias" { } "mkdir -p $out/bin && ln -s ${pkgs-unstable.zed-editor}/bin/zeditor $out/bin/zed")
    pkgs-unstable.vscode
    tsukimi
    pkgs-unstable.vicinae
  ];

  systemd.packages = [ pkgs-unstable.vicinae ];
  systemd.user.services.vicinae = {
    wantedBy = [ "graphical-session.target" ];
    # NixOS gives user services a minimal PATH (coreutils/grep/sed/systemd only),
    # and Vicinae passes its environment to the apps it launches. Desktop entries
    # with bare Exec= names (e.g. "systemsettings") then fail with execve ENOENT.
    environment.PATH = lib.mkForce
      "/run/wrappers/bin:%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin";
  };

  hardware.uinput.enable = true;

  systemd.user.services.vicinae-shortcut = {
    description = "Bind Alt+Space to Vicinae in KDE global shortcuts";
    wantedBy = [ "plasma-kwin_wayland.service" ];
    before = [ "plasma-kwin_wayland.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      kwc=${pkgs.kdePackages.kconfig}/bin/kwriteconfig6
      $kwc --file kglobalshortcutsrc --group services --group org.kde.krunner.desktop --key _launch "$(printf 'Alt+F2\tSearch')"
      $kwc --file kglobalshortcutsrc --group services --group vicinae.desktop --key toggle "Alt+Space"
    '';
  };

  environment.etc."xdg/autostart/discord-delayed.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Discord (delayed)
    Icon=discord
    Exec=sh -c "sleep 8 && exec discord --start-minimized"
    X-KDE-autostart-phase=2
  '';

  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    plasma-browser-integration
  ];

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    liberation_ttf
    fira-code
  ];

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
