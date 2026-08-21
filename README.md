# MSFG Email Viewer

Single-page viewer for the MSFG rate-sheet inbox, served at
**https://email.msfginfo.com/**.

It reads messages straight from S3 in the browser using an unauthenticated
Amazon Cognito identity pool, then parses and renders them client-side (MIME
multipart, quoted-printable / base64 bodies, RFC 2047 headers).

## Architecture

| Piece         | Value                                              |
|---------------|----------------------------------------------------|
| Domain        | email.msfginfo.com                                 |
| CDN           | CloudFront distribution `E3S27TB4ZLLKDW`           |
| Origin bucket | `msfginfo-emails`                                  |
| Site prefix   | `viewer/` (CloudFront OriginPath `/viewer`)        |
| Email data    | `msfginfo-emails/info_emails/` (listed by the app) |
| Region        | us-east-1                                           |

The page itself lives at `s3://msfginfo-emails/viewer/index.html`. The email
objects the viewer lists live under the separate `info_emails/` prefix in the
same bucket — deploying the page never touches the email data.

## Deploy

Requires the AWS CLI configured with credentials that can write to the bucket
and create CloudFront invalidations.

```bash
./deploy.sh
```

This uploads `index.html` to `s3://msfginfo-emails/viewer/` and invalidates the
CloudFront distribution; the site is live ~30–60s later.

An optional GitHub Actions workflow (`.github/workflows/deploy.yml`) does the
same on every push to `main`. It stays skipped until you set the repository
variable `AWS_DEPLOY_ROLE_ARN` to an IAM role that trusts GitHub OIDC.

## How the inbox list works

`listEmails()` pages through **all** objects under `info_emails/` using the
`ContinuationToken` (S3 returns at most 1000 keys per call, in key order — not
by date), sorts them by `LastModified` newest-first, then displays the newest
`MAX_DISPLAY` (100). Raise `MAX_DISPLAY` in `index.html` to show more history.

Before this was added, the viewer made a single un-paginated list call, so once
the inbox passed 1000 objects the newest emails fell outside the returned page
and the Refresh button stopped surfacing new mail.
