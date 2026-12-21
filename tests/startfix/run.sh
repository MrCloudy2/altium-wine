#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Build and run the start.cs parser tests natively with a .NET SDK (no Wine).
# Builds in a temp dir; the installed start.exe is not touched.
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTNET="${DOTNET:-$(command -v dotnet || echo "$HOME/.dotnet/dotnet")}"
[ -x "$DOTNET" ] || { echo "SKIP: no dotnet SDK (set DOTNET=...)"; exit 77; }
# Target the newest installed runtime major (e.g. net7.0).
TFM="net$("$DOTNET" --list-runtimes | awk '/^Microsoft.NETCore.App /{split($2,v,"."); m=v[1]} END{print m}').0"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/startfix-test.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
cp "$HERE/../../tools/startfix/start.cs" "$HERE/StartParseTests.cs" "$TMP/"
cat >"$TMP/t.csproj" <<XML
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>$TFM</TargetFramework>
    <LangVersion>5</LangVersion>   <!-- start.cs must stay buildable by .NET 4.8 csc -->
    <StartupObject>StartParseTests</StartupObject>
    <ImplicitUsings>disable</ImplicitUsings>
    <Nullable>disable</Nullable>
    <TreatWarningsAsErrors>false</TreatWarningsAsErrors>
  </PropertyGroup>
</Project>
XML
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
"$DOTNET" build "$TMP/t.csproj" -nologo -v q -o "$TMP/out" >"$TMP/build.log" 2>&1 || { cat "$TMP/build.log"; exit 1; }
"$DOTNET" "$TMP/out/t.dll"
