{ ... }:

{
  users.users.dot = {
    isNormalUser = true;
    extraGroups = [ "wheel" "spring-break" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPTFEzYghXj/bnJbfePAIawWQEVq93kTYlYt1LsxIlTY dot@altruist"
    ];
  };

  home-manager.users.dot = import ./home.nix;
}
