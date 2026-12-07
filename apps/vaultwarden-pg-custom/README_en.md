## Introduction

**Vaultwarden-PG** is a self-hosted Vaultwarden password service that connects to a remote PostgreSQL database and is compatible with Bitwarden clients. This app does not install or start a PostgreSQL container.

Before installation, prepare a remote PostgreSQL database that is reachable from the Vaultwarden container, and create the database and its user. Enter the remote PostgreSQL host, port, database name, username, and password during installation.

PostgreSQL connections are encrypted by default (`require`). If the remote database does not support TLS, you can select the unencrypted option during installation.

Attachments and other files remain in the application's `data` directory; PostgreSQL is used for database records. After deployment, configure your Bitwarden clients to use this service's URL.

## Signups

You can choose whether to allow new user registrations during installation. Consider disabling signups after creating your users.

## Backups

Back up both the PostgreSQL database and the application's `data` directory.
