# start.exe stub: rebuild, install, rollback

`setup.sh` compiles `start.cs` in the new prefix and installs it. Checked there on 2026-12-21: 900-character URLs
reach the browser, with and without a title argument. The steps below are only for replacing the stub in a prefix
that was set up by hand.

## 0. Test first (no Wine)
    tests/startfix/run.sh        # builds start.cs natively with ~/.dotnet, LangVersion 5

## 1. Rebuild (uses Wine; close Altium first)
    cd ~/altium-wine && source env.sh
    wine 'C:\windows\Microsoft.NET\Framework\v4.0.30319\csc.exe' /nologo \
        /out:'Z:\home\USER\altium-wine\tools\startfix\start.new.exe' \
        'Z:\home\USER\altium-wine\tools\startfix\start.cs'
    file tools/startfix/start.new.exe   # expect: PE32 ... Mono/.Net assembly

## 2. Install
    cd ~/altium-wine
    mkdir -p tools/startfix/prev
    cp -p prefix/drive_c/windows/system32/start.exe tools/startfix/prev/start.system32.exe
    cp -p prefix/drive_c/windows/syswow64/start.exe tools/startfix/prev/start.syswow64.exe
    cp tools/startfix/start.new.exe prefix/drive_c/windows/system32/start.exe
    cp tools/startfix/start.new.exe prefix/drive_c/windows/syswow64/start.exe
    mv tools/startfix/start.exe tools/startfix/prev/start.exe && mv tools/startfix/start.new.exe tools/startfix/start.exe
    sha256sum tools/startfix/start.exe prefix/drive_c/windows/sys*/start.exe   # all equal
The `start.exe=native` DllOverride is already in place; nothing else changes.
Smoke test: sign out/in in Altium (browser must open), or
`wine cmd /c start "" "https://example.invalid/?x=<300 a's>"`.

## 3. Rollback
To the previous stub:

    cp -p tools/startfix/prev/start.system32.exe prefix/drive_c/windows/system32/start.exe
    cp -p tools/startfix/prev/start.syswow64.exe prefix/drive_c/windows/syswow64/start.exe
    cp -p tools/startfix/prev/start.exe tools/startfix/start.exe

To Wine's builtin start.exe: copy `tools/startfix/orig/*` back and delete the
`start.exe` DllOverride (notes/2026-12-07-installer.md §2).
