#!/usr/bin/env python3
"""Correct the initialization return value in the pinned ARM64 JNI bridge."""

import argparse
import hashlib
import os
from pathlib import Path
import struct
import subprocess
import tempfile


ORIGINAL_SHA256 = "fd7e4997c98a265f542e62a0e279e56ef29c10f3acd4350827e1723a7473c4dd"

# Java_com_codedisaster_steamworks_SteamAPI_nativeInit, arm64 only.
# Keep its JNI GetJavaVM call, frame setup, and the original SDK arguments.
PROLOGUE = (
    0xA9BF7BFD, 0x910003FD, 0xF9400008, 0xF9436D08,
    0xF0000081, 0x910D0021, 0xD63F0100,
)
ORIGINAL = struct.pack("<16I", *PROLOGUE,
                       0x34000080, 0x52800000, 0xA8C17BFD, 0xD65F03C0,
                       0xD0000060, 0x91069C00, 0xD2800001, 0xA8C17BFD, 0x14002B86)
FIXED = struct.pack(
    "<16I", *PROLOGUE,
    0x350000A0,  # cbnz w0, compare        | GetJavaVM failed
    0xD0000060,  # adrp x0, interface_versions@PAGE
    0x91069C00,  # add  x0, x0, interface_versions@PAGEOFF
    0xD2800001,  # mov  x1, #0            | optional Steam error message
    0x94002B8A,  # bl   SteamInternal_SteamAPI_Init (the same import stub)
    0x7100001F,  # compare: cmp w0, #0    | k_ESteamAPIInitResult_OK == 0
    0x1A9F17E0,  # cset w0, eq           | JNI_TRUE on success
    0xA8C17BFD,  # ldp  x29, x30, [sp], #16
    0xD65F03C0,  # ret
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify the fix without editing")
    parser.add_argument("bridge", type=Path)
    args = parser.parse_args()
    bridge = args.bridge
    data = bridge.read_bytes()
    archs = subprocess.check_output(["lipo", "-archs", bridge], text=True).split()
    if archs != ["arm64"]:
        parser.error(f"{bridge} must contain only the ARM64 bridge")

    if data.count(FIXED) == 1 and ORIGINAL not in data:
        subprocess.run(["codesign", "--verify", "--strict", bridge], check=True)
    else:
        if args.check:
            parser.error(f"Steamworks ARM64 initialization fix is missing from {bridge}")
        if hashlib.sha256(data).hexdigest() != ORIGINAL_SHA256 or data.count(ORIGINAL) != 1:
            parser.error(f"unrecognized Steamworks ARM64 bridge: {bridge}")
        with tempfile.TemporaryDirectory(dir=bridge.parent) as directory:
            staged = Path(directory) / bridge.name
            staged.write_bytes(data.replace(ORIGINAL, FIXED, 1))
            staged.chmod(bridge.stat().st_mode & 0o777)
            subprocess.run(["codesign", "--force", "--sign", "-", "--preserve-metadata=identifier", staged],
                           check=True)
            subprocess.run(["codesign", "--verify", "--strict", staged], check=True)
            os.replace(staged, bridge)

    digest = hashlib.sha1(bridge.read_bytes()).hexdigest()
    checksum = bridge.with_suffix(".dylib.sha1")
    if args.check:
        if checksum.read_bytes() != (digest + "\r\n").encode():
            parser.error(f"Steamworks ARM64 checksum does not match {bridge}")
    else:
        checksum.write_bytes((digest + "\r\n").encode())
    print("Steamworks ARM64 JNI initialization return verified")


if __name__ == "__main__":
    main()
