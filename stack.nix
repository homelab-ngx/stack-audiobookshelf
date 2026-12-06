{ pkgs, ... }:

# Audiobookshelf from nixpkgs' module, with its SQLite database.
#
# It runs in /var/lib/audiobookshelf: config/absdatabase.sqlite holds the
# libraries, users, progress and settings (sign-in included), and metadata/
# holds covers and author images (items/, authors/) beside files it makes
# again (cache/, streams/, tmp/), its logs and its own backups. The media
# folder is the MEDIA_DIR variable, at /media. The homelab daemon's host
# module gives the media group that folder's gid.

let
  dataDir = "/var/lib/audiobookshelf";
  dumpDir = "/var/backup/audiobookshelf";
  port = 13378;

  # A copy of the database, made with SQLite's backup API, so a backup never
  # holds it caught halfway through a write.
  dumpDb = pkgs.writeShellScript "audiobookshelf-dump" ''
    set -eu
    install -d -m 0700 ${dumpDir}
    db=${dataDir}/config/absdatabase.sqlite
    if [ ! -f "$db" ]; then
      echo "no database yet"
      exit 0
    fi
    rm -f ${dumpDir}/absdatabase.sqlite.new
    ${pkgs.sqlite}/bin/sqlite3 "$db" ".backup '${dumpDir}/absdatabase.sqlite.new'"
    mv ${dumpDir}/absdatabase.sqlite.new ${dumpDir}/absdatabase.sqlite
  '';
in
{
  users.groups.media = { };

  services.audiobookshelf = {
    enable = true;
    # Caddy and the health probe reach it on the stack's address.
    host = "0.0.0.0";
    inherit port;
    # Its files in the media folder (podcast episodes, uploads) belong to
    # the media group, so other stacks in that group can use them.
    group = "media";
  };

  systemd.services.audiobookshelf.serviceConfig.UMask = "0002";

  systemd.services.audiobookshelf-dump = {
    description = "Copy Audiobookshelf's database for a backup";
    path = [ pkgs.coreutils ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = dumpDb;
    };
  };

  environment.systemPackages = [ pkgs.sqlite ];
}
