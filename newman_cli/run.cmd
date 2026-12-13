@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_auth_quota_newman.ps1" %*
