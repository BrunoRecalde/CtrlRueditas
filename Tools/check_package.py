"""Fail closed on unexpected ZIP members, debug paths and common credentials."""
import plistlib
import re
import stat
import sys
import zipfile

ROOT = "CtrlRueditas.app/Contents/"
FILES = {ROOT + name for name in (
    "Info.plist", "MacOS/CtrlRueditas", "Resources/AppIcon.icns",
    "Resources/LICENSE", "_CodeSignature/CodeResources",
)}
MARKERS = {
    "local path": rb"/(?:users|home|private/var|volumes|documents|var/folders|private/tmp)/",
    "email": rb"[a-z0-9_.+-]{1,64}@[a-z0-9.-]{1,100}\.[a-z]{2,}",
    "credential": rb"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----|github_pat_|gh[pousr]_[a-z0-9]{25}|AKIA[A-Z0-9]{16}",
}

def require(condition, reason):
    if not condition:
        raise SystemExit(reason)

def scan(blob):
    for view in (blob, blob.replace(b"\x00", b"")):
        for label, pattern in MARKERS.items():
            require(not re.search(pattern, view, re.I), "Blocked: " + label)

def verify(path, version):
    with zipfile.ZipFile(path) as archive:
        require(not archive.comment, "Unexpected archive comment")
        names = archive.namelist()
        require(len(set(names)) == len(names), "Duplicate path")
        require(set(names) == FILES, "Unexpected bundle contents")
        for item in archive.infolist():
            require(not item.extra and not item.comment, "Unexpected ZIP metadata")
            mode = item.external_attr >> 16
            require(stat.S_ISREG(mode), "Expected a regular file")
            if item.filename == ROOT + "MacOS/CtrlRueditas":
                require(mode & 0o111, "Executable bit missing")
            scan(archive.read(item))
        info = plistlib.loads(archive.read(ROOT + "Info.plist"))
        require(info["CFBundleIdentifier"] == "org.ctrlrueditas.app", "Unexpected identifier")
        require(info["CFBundleShortVersionString"] == version, "Unexpected version")
    print("Verified bundle layout, metadata, version and binary scan")

if __name__ == "__main__":
    verify(*sys.argv[1:])
