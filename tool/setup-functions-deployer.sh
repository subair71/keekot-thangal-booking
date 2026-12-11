#!/usr/bin/env bash
# Run once from an authenticated Google Cloud Shell for this project.
set -euo pipefail

project=keekot-thangal-booking
number=630053774074
pool=booking-gh-production
provider=github-main
account=booking-functions-deployer
email="$account@$project.iam.gserviceaccount.com"
repo_id=1368723184
workflow="subair71/keekot-thangal-booking/.github/workflows/deploy-selected-functions.yml@refs/heads/main"
condition="assertion.repository_id=='$repo_id' && assertion.repository_owner_id=='91465722' && assertion.ref=='refs/heads/main' && assertion.workflow_ref=='$workflow' && assertion.sub=='repo:subair71/keekot-thangal-booking:environment:production' && assertion.event_name=='workflow_dispatch'"
gcloud services enable iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com --project="$project"

# Use the actual runtime identity of the existing production booking function.
runtime=$(gcloud functions describe createBooking --gen2 --region=asia-south1 --project="$project" --format='value(serviceConfig.serviceAccountEmail)')
test -n "$runtime"
if ! gcloud iam service-accounts describe "$email" --project="$project" >/dev/null 2>&1; then
  gcloud iam service-accounts create "$account" --project="$project" --display-name="Booking Functions deployment"
fi
if ! gcloud iam workload-identity-pools describe "$pool" --project="$project" --location=global >/dev/null 2>&1; then
  gcloud iam workload-identity-pools create "$pool" --project="$project" --location=global --display-name="Booking production GitHub"
fi
providers=(gcloud iam workload-identity-pools providers)
location=(--project="$project" --location=global --workload-identity-pool="$pool")
mapping="google.subject=assertion.sub,attribute.repository_id=assertion.repository_id"
if "${providers[@]}" describe "$provider" "${location[@]}" >/dev/null 2>&1; then
  "${providers[@]}" update-oidc "$provider" "${location[@]}" --issuer-uri=https://token.actions.githubusercontent.com --attribute-mapping="$mapping" --attribute-condition="$condition"
else
  "${providers[@]}" create-oidc "$provider" "${location[@]}" --issuer-uri=https://token.actions.githubusercontent.com --attribute-mapping="$mapping" --attribute-condition="$condition"
fi
principal="principalSet://iam.googleapis.com/projects/$number/locations/global/workloadIdentityPools/$pool/attribute.repository_id/$repo_id"
gcloud iam service-accounts add-iam-policy-binding "$email" --project="$project" --member="$principal" --role=roles/iam.workloadIdentityUser --condition=None
for role in cloudfunctions.developer firebase.viewer serviceusage.serviceUsageConsumer; do
  gcloud projects add-iam-policy-binding "$project" --member="serviceAccount:$email" --role="roles/$role" --condition=None --quiet >/dev/null
done
gcloud iam service-accounts add-iam-policy-binding "$runtime" --project="$project" --member="serviceAccount:$email" --role=roles/iam.serviceAccountUser --condition=None
echo "Production GitHub federation configured."
