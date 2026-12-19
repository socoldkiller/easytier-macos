#!/usr/bin/env bash
set -euo pipefail

# Include every change since the previous stable release, even on a multi-commit push.
if base=$(git describe --tags --abbrev=0 --match 'v[0-9]*.[0-9]*.[0-9]*' HEAD^ 2>/dev/null) &&
  [[ "$base" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] &&
  git diff --quiet --no-renames "$base" HEAD -- . \
    ':(exclude)CHANGELOG.md' \
    ':(exclude)Tests/EasyTierMacTests/' \
    ':(exclude)Tests/EasyTierSharedTests/NetworkConfigTestDoubles.swift' \
    ':(exclude)Tests/PackagingTests/' \
    ':(exclude).github/workflows/macos-app.yml' \
    ':(exclude)Makefile' \
    ':(exclude)scripts/ci-test-scope.sh' \
    ':(exclude)Sources/EasyTierMac/Application/Shell/MainWindow/MainWindowView+Sidebar.swift' \
    ':(exclude)Sources/EasyTierMac/Application/Shell/MainWindow/WorkspaceSupport.swift' \
    ':(exclude)Sources/EasyTierMac/Application/Shell/MenuBar/' \
    ':(exclude)Sources/EasyTierMac/Platform/Windowing/ScrollViewScrollerVisibility.swift' \
    ':(exclude)Sources/EasyTierMac/SharedUI/EasyTierColors.swift' \
    ':(exclude)Sources/EasyTierMac/SharedUI/FrostedFieldStyle.swift' \
    ':(exclude)Sources/EasyTierMac/SharedUI/WorkspaceSearchField.swift' \
    ':(exclude)Sources/EasyTierMac/Features/Configuration/ConfigEditor*.swift' &&
  ! git diff --quiet "$base" HEAD -- Sources/EasyTierMac
then
  echo appearance
else
  echo full
fi
