# stack-audiobookshelf

[Audiobookshelf](https://www.audiobookshelf.org), a server for audiobooks
and podcasts with a web player and phone apps, as a stack for
[homelab-ngx](https://github.com/homelab-ngx/homelab-ngx). It is built from
nixpkgs and keeps its data in SQLite.

## Getting started

1. Add the stack: `homelab stacks add github:homelab-ngx/stack-audiobookshelf`,
   or Add stack on the dashboard's Stacks page.
2. On the stack's page, set `MEDIA_DIR` to the folder that holds your
   audiobooks and podcasts. Audiobookshelf runs as the folder's group, so
   the group needs write access for podcast downloads and uploads.
3. Approve the grants and start the stack.
4. Open `https://audiobooks.<your domain>` and make the root account.
5. Under Settings, Libraries, add a library for each kind of media, with a
   folder under `/media` (such as `/media/audiobooks` and
   `/media/podcasts`), then click Scan on it. After that it watches the
   folder for changes.

The phone apps sign in at the same address. Uploads through the web page
are limited to 10 GB a request by the route.

## Sign in through your OIDC provider

Any provider that serves `/.well-known/openid-configuration` works.
Audiobookshelf keeps these settings in its database, so the stack has no
variables for them.

1. In your provider, add a client with a client secret and two redirect
   URLs: `https://audiobooks.<your domain>/audiobookshelf/auth/openid/callback`
   for the web page and
   `https://audiobooks.<your domain>/audiobookshelf/auth/openid/mobile-redirect`
   for the phone apps. Audiobookshelf lists both on its Authentication page.
2. Audiobookshelf asks for the scopes `openid profile email`. It names a new
   user by the `preferred_username` claim, else `name`, else `sub`.
3. Under Settings, Authentication, turn on OpenID Connect Authentication.
   Enter the `issuer` your provider's discovery document names (such as
   `https://auth.example.com`) and click Auto-populate, which fills in the
   other addresses. Then enter the client ID and secret and save. The
   change takes effect without a restart.
4. No one gets in through the provider until you choose how. Either add
   the user in Audiobookshelf first and set Match existing users by to
   email or username, or turn on Auto Register, which makes a user of any
   account the provider lets through. With Auto Register on, limit who may
   use the client in your provider.

A provider served by the same host, or on the internet, needs no grant.
One elsewhere on your network needs an egress grant:
`homelab stacks egress add audiobookshelf <address> 443/tcp`.

## Backup and restore

The database is backed up as a copy, `absdatabase.sqlite` in
`/var/backup/audiobookshelf`, made with SQLite's backup command while
Audiobookshelf runs. It holds the libraries, users, listening progress and
settings. The live database is left out, since a file copy of it can catch
a write halfway. The data folder adds the covers and author images.

Your audiobooks and podcasts are not among the recommended folders: add
`MEDIA_DIR` to a backup yourself.

To restore, or to move an existing install in:

1. Stop `audiobookshelf.service` on the stack's page, or
   `homelab services stop audiobookshelf-audiobookshelf`.
2. Restore both folders from your backup. Then copy
   `/var/backup/audiobookshelf/absdatabase.sqlite` to
   `/var/lib/audiobookshelf/config/absdatabase.sqlite`, owned by the
   `audiobookshelf` user. From an existing install, copy its `config` and
   `metadata` folders into `/var/lib/audiobookshelf` instead.
3. Start the service. If the old install kept its media at other paths,
   change each library's folder to the one under `/media`.

<!-- manifest:start -->
<!-- Made from homelab-stack.json. Change the manifest, not these lines. -->

Audiobookshelf server for audiobooks and podcasts.

## Services

- [Audiobookshelf](https://www.audiobookshelf.org) (`audiobookshelf.service`): Self-hosted audiobook and podcast server.

## Grants

You approve each of these before the stack starts.

- Route: `audiobooks.<your domain>` to port 13378 in the stack, with requests up to 10GB.
- Storage: the folder in `MEDIA_DIR`, at `/media` in the stack, read-write.

## Variables

| Name | Kind | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `MEDIA_DIR` | path | yes |  | Your audiobooks and podcasts. Add each folder in it as a library in Audiobookshelf. Its group becomes the stack's media group, which Audiobookshelf runs as. |

## Backup

The stack recommends these folders. None is backed up until you add it to a backup.

- Database copy: `/var/backup/audiobookshelf` in the stack.
- Audiobookshelf data: `/var/lib/audiobookshelf` in the stack.
  - Without `/config/absdatabase.sqlite*`. The live database. The database copy covers it.
  - Without `/metadata/backups/**`. Audiobookshelf's own backups. The database copy covers them.
  - Without `/metadata/cache/**`. Resized covers and other files it makes again.
  - Without `/metadata/streams/**`. Transcodes for playback in progress.
  - Without `/metadata/tmp/**`. Temporary files.
  - Without `/metadata/logs/**`. Log files.

A backup run starts `audiobookshelf-dump.service` in the stack and waits for it before it copies.

## Health

An update is kept when all of this holds, and rolled back when it does not.

- `audiobookshelf.service` is active.
- Port 13378 answers at `/healthcheck`.

Manifest version 1.1, built with nixpkgs `nixos-unstable`. Runs on [homelab-ngx](https://github.com/homelab-ngx/homelab-ngx).

<!-- manifest:end -->

## License

MIT, see [LICENSE](LICENSE).
