{ lib, pkgs, ... }:

let
  settings = import ./settings.nix { inherit pkgs; };
  plugins = import ./plugins.nix { inherit pkgs; };
  server = {
    dir = "/var/lib/spring-break";
    jar = pkgs.fetchurl {
      name = "paper-${settings.paper.version}-${settings.paper.build}.jar";
      url = "https://fill-data.papermc.io/v1/objects/${settings.paper.sha256}/paper-${settings.paper.version}-${settings.paper.build}.jar";
      curlOptsList = [ "-A" "spring-break-server/1.0 (https://github.com/rej0y/server)" ];
      hash = builtins.convertHash {
        hash = settings.paper.sha256;
        hashAlgo = "sha256";
        toHashFormat = "sri";
      };
    };
    init = pkgs.writeShellScript "server-init" ''
      set -eu
      install -Dm0640 ${
        pkgs.writeText "server.properties" (lib.generators.toKeyValue {} settings.properties)
      } ${server.dir}/server.properties
      printf 'rcon.password=%s\n' "$(< "$CREDENTIALS_DIRECTORY/rcon-password")" >> ${server.dir}/server.properties
      install -Dm0640 ${
        pkgs.writeText "eula.txt" "eula=${lib.boolToString settings.eula}\n"
      } ${server.dir}/eula.txt
      mkdir -p ${server.dir}/plugins
      find ${server.dir}/plugins -maxdepth 1 -type l -name '*.jar' -delete
      ${lib.concatMapStringsSep "\n" (
        plugin: ''ln -sfT ${plugin.jar} ${server.dir}/plugins/${plugin.fileName}''
      ) plugins}
    '';
  };
in
{
  imports = [ ./backup.nix ];

  users = {
    groups.spring-break = {};
    users.spring-break = {
      isSystemUser = true;
      group = "spring-break";
      home = server.dir;
    };
  };
  systemd.services.spring-break = {
    description = "Spring Break Minecraft Server";
    path = with pkgs; [
      coreutils
      findutils
    ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "spring-break";
      Group = "spring-break";
      StateDirectory = "spring-break";
      StateDirectoryMode = "0750";
      UMask = "0027";
      WorkingDirectory = server.dir;
      Restart = "on-failure";
      RestartSec = "15s";
      ExecStartPre = server.init;
      ExecStart = "${settings.java.version}/bin/java ${lib.escapeShellArgs (settings.java.args ++ [ "-jar" server.jar "nogui" ])}";
      SuccessExitStatus = "0 143";
    };
  };
}
