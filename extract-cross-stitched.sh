#!/bin/bash

set -euo pipefail

# dirname can return a relative path, so we convert it to an absolute path to ensure the script works correctly
# regardless of the current working directory
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

PATHS="DataFormats/AlpakaCommon
       DataFormats/Portable
       DataFormats/PortableTestObjects
       DataFormats/SoATemplate
       DataFormats/TrivialSerialisation
       HeterogeneousCore/AlpakaCore
       HeterogeneousCore/AlpakaInterface
       HeterogeneousCore/AlpakaMath
       HeterogeneousCore/AlpakaServices
       HeterogeneousCore/Common
       HeterogeneousCore/CUDACore
       HeterogeneousCore/CUDAServices
       HeterogeneousCore/CUDAUtilities
       HeterogeneousCore/ROCmCore
       HeterogeneousCore/ROCmServices
       HeterogeneousCore/ROCmUtilities
       HeterogeneousCore/SonicCore
       HeterogeneousCore/SonicTriton
       HeterogeneousCore/TrivialSerialisation 
       .clang-format
       .clang-tidy
       .gitignore
       LICENSE
       NOTICE
       README"
PATHS_ARGS=""
for P in $PATHS; do
    PATHS_ARGS="${PATHS_ARGS} --path ${P}"
done

# "Configuration"
EXTRACT_BRANCH="cmssw_master"
CMSSW_REPO="https://github.com/cms-sw/cmssw"
CROSS_STITCHED_REPO="git@github.com:code4hep/cross-stitched-alpha.git"

echo "$(date) Starting"
echo
echo "Cloning CMSSW"
git clone ${CMSSW_REPO}.git
cd cmssw

CMSSW_HEAD_ID=$(git rev-parse --short master)
echo
echo "CMSSW master HEAD is ${CMSSW_HEAD_ID}"

echo
echo "Filtering the Cross-stitched packages"
git filter-repo ${PATHS_ARGS} --force

# Create the CMSSW extraction branch
git branch ${EXTRACT_BRANCH}
# Create a tag for the CMSSW extraction point
DATE=$(date +%Y_%m_%d)
EXTRACT_TAG="CMSSW_${DATE}_${CMSSW_HEAD_ID}"
git tag ${EXTRACT_TAG}

echo
echo "$(date) Finished"

echo "Preparing for rebase, executing the following"
CROSS_STITCHED_ORIGIN="cross-stitched-origin"

echo "git remote add ${CROSS_STITCHED_ORIGIN} ${CROSS_STITCHED_REPO}"
git remote add ${CROSS_STITCHED_ORIGIN} ${CROSS_STITCHED_REPO}

echo "git fetch ${CROSS_STITCHED_ORIGIN}"
git fetch ${CROSS_STITCHED_ORIGIN}

LATEST_MAIN=$(git remote show ${CROSS_STITCHED_ORIGIN} | grep main_ | grep -v HEAD | awk '{print $1}' | sort -u | tail -n 1)
NEW_MAIN="main_${DATE}"
echo "git branch ${NEW_MAIN} ${CROSS_STITCHED_ORIGIN}/${LATEST_MAIN}"
git branch ${NEW_MAIN} ${CROSS_STITCHED_ORIGIN}/${LATEST_MAIN}

NOTES_FILE="ReleaseNotes.md"
echo
echo "Following PRs were merged in the CMSSW since the last extraction (from oldest to newest). Include these in the Cross-stitched release notes (the list is saved in ${NOTES_FILE})."
# Current working directory is cmssw, but want the NOTES_FILE to be created in the directory where the script is run, so use ../${NOTES_FILE}
"${SCRIPT_DIR}/list-merges.sh" ${CROSS_STITCHED_ORIGIN}/${EXTRACT_BRANCH} ${EXTRACT_BRANCH} ../${NOTES_FILE}

echo
echo "Next you need to rebase the ${NEW_MAIN} branch, and push everything back to the Cross-stitched repository"
echo "cd cmssw"
echo "git rebase ${EXTRACT_BRANCH} ${NEW_MAIN}"
echo "git push ${CROSS_STITCHED_ORIGIN} ${EXTRACT_BRANCH} ${EXTRACT_TAG} ${NEW_MAIN}"
