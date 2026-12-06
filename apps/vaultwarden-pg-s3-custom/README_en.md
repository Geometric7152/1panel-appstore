# Vaultwarden with Remote PostgreSQL and S3 Attachments

This app uses `liangyuan3/vaultwarden-pg-s3:1.37.5`, an external PostgreSQL database, and S3 for attachments. The Compose file does not create a PostgreSQL server container. The database and S3 service must be reachable from the 1Panel `1panel-network`.

## Configuration

- **Public access URL**: Enter the complete URL users will use, such as `https://vault.example.com`. HTTPS through a reverse proxy is recommended.
- **`DATABASE_URL`**: Enter a PostgreSQL URI without query parameters, for example:

  ```text
  postgresql://vaultwarden:URL_ENCODED_PASSWORD@db.example.com:5432/vaultwarden
  ```

  This is the database connection URI; do not put PostgreSQL credentials in other fields. Percent-encode URI-reserved characters in the username or password, such as `@`, `:`, `/`, `?`, `#`, or `%` (`@` becomes `%40`). Do not add query parameters; the installer appends the TLS options selected below.
- **PostgreSQL connection encryption**: Choose unencrypted (`disable`), require encryption (`require`), encryption with CA validation (`verify-ca`), or encryption with CA and hostname validation (`verify-full`). The default is `require`, which encrypts the connection but does not validate the server identity. For `verify-ca` or `verify-full`, place the CA certificate in the app's `data` directory and enter its container path, e.g. `/data/postgres-ca.pem`. `verify-full` also requires the connection hostname to match the certificate.
- **`ATTACHMENTS_FOLDER`**: Enter an S3 URI, such as `s3://my-bucket/vaultwarden/attachments?default_storage_class=STANDARD`. For S3-compatible services, pass the endpoint as a URI query parameter and URL-encode its value.
- **AWS credentials**: Set `AWS_REGION`, `AWS_ACCESS_KEY_ID`, and `AWS_SECRET_ACCESS_KEY` for the object-storage provider. Set the optional `AWS_SESSION_TOKEN` when using temporary credentials.
- **Signups**: `SIGNUPS_ALLOWED` defaults to `false`. Enable signups only when needed.

## S3 endpoints and compatible services

AWS S3 usually does not need an endpoint in `ATTACHMENTS_FOLDER`. For Cloudflare R2 or another S3-compatible service, include the endpoint and region as URI query parameters. Cloudflare R2 example:

```text
s3://my-bucket/vaultwarden/attachments?endpoint=https%3A%2F%2FACCOUNT_ID.r2.cloudflarestorage.com&region=auto&default_storage_class=STANDARD
```

Replace `ACCOUNT_ID` with your account ID. Set `AWS_REGION` and the URI `region` as required by the provider (R2 commonly uses `auto`). For other compatible services, percent-encode the full endpoint URL; for example, `https://s3.example.com` becomes `https%3A%2F%2Fs3.example.com`. Keep query separators such as `&` unencoded. Services such as R2 that do not support other storage classes should use `default_storage_class=STANDARD`.

If S3 is configured but its endpoint, permissions, or bucket are unavailable, attachment reads and writes fail; the app does not automatically fall back to local attachment storage.

## Attachment migration and backups

To migrate from local attachment storage, stop writes and back up PostgreSQL and the app's `data` directory first. Copy existing attachments to the bucket/prefix in the same relative directory structure, preserving the object keys expected by the database records. Verify object counts and reads before enabling the S3 configuration and restarting the app. Keep the original attachments until migration is verified.

The `./data:/data` mount persists the RSA key, `config.json`, and temporary files; it is not the S3 attachment directory. Back up the PostgreSQL database, the entire app `data` directory, and the S3 attachment objects separately. A consistent restore requires the matching database, key files, and attachment objects.
