# Portfolio site

Static one-page portfolio. Private S3 bucket behind CloudFront (Origin Access Control), provisioned with Terraform, deployed by GitHub Actions over OIDC (no stored AWS keys).

```
site/index.html                 the page (no build step)
infra/                          Terraform: S3, CloudFront, $1 budget alarm, GitHub deploy role
.github/workflows/deploy.yml    sync site/ to S3 and invalidate CloudFront on push to main
```

## Cost

| Service | Usage | Cost |
|---|---|---|
| CloudFront | always-free tier: 1 TB out, 10M requests / month | $0 |
| S3 | ~30 KB stored, GETs only from CloudFront | under $0.01 / month |
| CloudFront invalidations | 1 path (`/*`) per deploy; first 1,000 / month free | $0 |
| IAM, OIDC, Budgets (first 2 budgets) | | $0 |

No custom domain on purpose: a Route 53 hosted zone is $0.50 / month and a domain costs extra. The site is served at `https://<id>.cloudfront.net`.

## First deploy

1. Install Terraform (`brew install terraform`) and sign in to AWS (`aws configure sso` or an IAM user's keys).
2. Create the repo on GitHub and push this folder.
3. Provision:

```bash
cd infra
terraform init
terraform apply -var="alert_email=you@example.com" -var="github_repo=<owner>/<repo>"
```

If the account already has the GitHub OIDC provider, add `-var="create_github_oidc_provider=false"`.

4. Confirm the AWS Budgets email subscription.
5. Copy outputs into GitHub repo variables (Settings → Secrets and variables → Actions → Variables): `AWS_ROLE_ARN` = `deploy_role_arn`, `S3_BUCKET` = `bucket_name`, `CF_DISTRIBUTION_ID` = `distribution_id`.
6. Run the **Deploy site** workflow (or push a change under `site/`). Open `site_url`.

Terraform state is local (`infra/terraform.tfstate`, gitignored). Keep that file; without it Terraform cannot update or destroy what it created.

## Tear down

```bash
cd infra && terraform destroy -var="alert_email=you@example.com" -var="github_repo=<owner>/<repo>"
```
