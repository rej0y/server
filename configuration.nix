{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./modules/frp.nix
    ./modules/spring-break
  ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };

    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };
  };

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
    timeout = 0;
  };

  networking = {
    hostName = "altruist";
    networkmanager.enable = true;
  };

  users.users = {
    rej0y = {
      isNormalUser = true;
      extraGroups = [ "wheel" "spring-break" ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINpkmA0Ako1CSQTj2grWHPC55etVCaepAIs+qv9ljbAF rej0y@charity"
      ];
    };

    parker = {
      isNormalUser = true;
      extraGroups = [ "wheel" "spring-break" ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICwYFeAu1vbmcNSkQFCkfV25SURDBXJ+fERL2cbgUcaL parker@altruist"  
      ];
    };

    dot = {
      isNormalUser = true;
      extraGroups = [ "wheel" "spring-break" ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPTFEzYghXj/bnJbfePAIawWQEVq93kTYlYt1LsxIlTY dot@altruist"  
      ];
    };
  };

  security.rtkit.enable = true;

  environment.systemPackages = with pkgs; [
    git
  ];

  services = {
    pipewire = {
      enable = true;
      alsa = {
        enable = true;
        support32Bit = true;
      };
      pulse.enable = true;
    };

    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
        PermitRootLogin = "no";
      };
    };
  };

  time.timeZone = "America/Boise";

  system.stateVersion = "26.05";
}
