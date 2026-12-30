#!/usr/bin/env bash
# wait-for-app.sh "<job name>"
#
# Waits, inside a GitHub Actions run, until that job of the same run has uploaded the app it built
# (the artifact ios-build). Exits 1 as soon as the job's build has failed or the job has ended without it.
# Needs GH_TOKEN with actions: read. The job's own timeout is the limit.
set -euo pipefail
JOB=$1
run="repos/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
last=""
while :; do
  # status, result, result of the build, result of the first upload after it. The API sometimes answers with an error; ask again.
  state=$(gh api "$run/jobs?filter=latest&per_page=50" --jq '
    .jobs[] | select(.name == "'"$JOB"'")
    | [.status, .conclusion // "none", ([.steps[] | select(.name == "Build")][0].conclusion // "none"),
       ([.steps[] | select(.name | contains("upload-artifact"))][0].conclusion // "none")] | join(" ")') || state="unknown"
  [ "$state" = "$last" ] || echo "$(date +%T) $JOB: ${state:-not there yet} (job, its result, build, upload)"
  last=$state
  read -r status result build upload <<< "${state:-unknown}"
  if [ "${build:-}" = success ] && [ "${upload:-}" = success ]; then echo "the app is ready"; exit 0; fi
  if [ "${build:-}" = failure ] || [ "${build:-}" = cancelled ] || [ "$status" = completed ]; then
    echo "::error::There is no app to take pictures of: the job is $status/${result:-}, its build ${build:-}."; exit 1
  fi
  sleep 10
done
