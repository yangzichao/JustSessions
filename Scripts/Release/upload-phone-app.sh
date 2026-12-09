#!/bin/zsh
set -euo pipefail

project_directory="${0:A:h:h:h}"
usage="usage: upload-phone-app.sh <version such as 0.1.0> [build number]"
app_version="${1:?$usage}"
build_number="${2:-$(date -u +%Y%m%d.%H%M)}"
if [[ ! "$app_version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]]; then
    print -u2 "$usage"
    exit 1
fi

signing=(-allowProvisioningUpdates)
if [[ -n "${APP_STORE_CONNECT_API_KEY_PATH:-}" ]]; then
    signing+=(
        -authenticationKeyPath "$APP_STORE_CONNECT_API_KEY_PATH"
        -authenticationKeyID "${APP_STORE_CONNECT_API_KEY_ID:?Set APP_STORE_CONNECT_API_KEY_ID with the key path}"
        -authenticationKeyIssuerID "${APP_STORE_CONNECT_API_ISSUER_ID:?Set APP_STORE_CONNECT_API_ISSUER_ID with the key path}"
    )
fi

cd "$project_directory/PhoneApp"
xcodegen generate --quiet
output_directory=build/AppStore
archive_path="$output_directory/JustSessions.xcarchive"
rm -rf "$output_directory"
print "Archiving JustSessions $app_version ($build_number)"
xcodebuild -project JustSessions.xcodeproj -scheme JustSessions -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$archive_path" -derivedDataPath "$output_directory/DerivedData" \
    -skipPackagePluginValidation MARKETING_VERSION="$app_version" CURRENT_PROJECT_VERSION="$build_number" \
    "${signing[@]}" -quiet archive
xcodebuild -exportArchive -archivePath "$archive_path" -exportOptionsPlist Support/AppStoreExportOptions.plist \
    -exportPath "$output_directory/Export" "${signing[@]}"
print "Uploaded JustSessions $app_version ($build_number) to App Store Connect"
