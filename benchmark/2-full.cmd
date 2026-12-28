@echo off
rem SPDX-License-Identifier: LGPL-2.1-or-later
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run-windows.ps1" -Scenario full.scn -Runs 3
pause
