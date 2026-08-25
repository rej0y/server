{ config, pkgs, ... }:

let
  settings = import ./settings.nix { inherit pkgs; };
  backupDir = "/var/backup";
  hddMount = "/mnt/spring-break-backup";
  repositoryPath = hddMount;
  snapshot = "${backupDir}/spring-break-snapshot";
in
{
  fileSystems.${hddMount} = {
    device = "/dev/disk/by-uuid/7d805729-2be9-4f4c-9c87-b187e5417455";
    fsType = "btrfs";
    options = [
      "noatime"
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  sops = {
    defaultSopsFile = ../../secrets/spring-break.yaml;

    age.sshKeyPaths = [
      "/etc/ssh/ssh_host_ed25519_key"
    ];

    secrets = {
      restic-password = {};
      rcon-password = {
        restartUnits = [ "spring-break.service" ];
      };
    };
  };

  services.restic.backups.spring-break = {
    repository = repositoryPath;
    passwordFile = config.sops.secrets.restic-password.path;
    initialize = true;

    paths = [
      "${snapshot}/var/lib/spring-break"
    ];

    pruneOpts = [
      "--keep-last 24"
      "--keep-daily 14"
      "--keep-weekly 8"
    ];

    timerConfig = {
      OnCalendar = "hourly";
      Persistent = false;
    };

    backupPrepareCommand = ''
      set -eu

      rconPassword="$(< "$CREDENTIALS_DIRECTORY/rcon-password")"

      rcon() {
        MCRCON_PASS="$rconPassword" mcrcon "$@"
      }

      if [[ -e "${snapshot}" ]]; then
        btrfs subvolume delete "${snapshot}"
      fi

      rcon save-off
      trap 'rcon save-on' EXIT

      rcon "save-all flush"
      btrfs subvolume snapshot -r / "${snapshot}"

      rcon save-on
      trap - EXIT
    '';

    backupCleanupCommand = ''
      set -eu

      if [[ -e "${snapshot}" ]]; then
        btrfs subvolume delete "${snapshot}"
      fi
    '';
  };

  systemd = {
    tmpfiles.rules = [
      "d ${backupDir} 0700 root root - -"
      "d ${hddMount} 0700 root root - -"
    ];

    services = {
      spring-break.serviceConfig.LoadCredential = [
        "rcon-password:${config.sops.secrets.rcon-password.path}"
      ];

      restic-backups-spring-break = {
        path = with pkgs; [
          btrfs-progs
          mcrcon
        ];

        environment = {
          MCRCON_HOST = "127.0.0.1";
          MCRCON_PORT = toString settings.properties."rcon.port";
        };

        unitConfig = {
          RequiresMountsFor = repositoryPath;
          ConditionPathIsMountPoint = repositoryPath;
        };

        serviceConfig.LoadCredential = [
          "rcon-password:${config.sops.secrets.rcon-password.path}"
        ];
      };
    };
  };
}
