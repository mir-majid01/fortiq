#!/usr/bin/env python3
"""Verify that a release APK is signed with the Fortiq release certificate.

The certificate is exported from the release keystore and compared two ways:

1. The DER certificate must be embedded verbatim in the APK. Android stores
   the signer's certificate inside the APK Signing Block, so a byte-for-byte
   match proves the APK carries the release certificate and not the
   per-run ephemeral debug key.
2. When apksigner is available the signature is verified cryptographically
   and the signer's certificate digest is compared with the expected one.

The expected fingerprint can be passed with --fingerprint. It is a public
value (a certificate digest), not a secret.
"""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path


def fail(message: str) -> None:
    print(f"Release signature verification failed: {message}", file=sys.stderr)
    raise SystemExit(1)


def find_apksigner() -> str | None:
    """Locate apksigner from PATH or from the Android SDK build tools."""
    found = shutil.which("apksigner") or shutil.which("apksigner.bat")
    if found:
        return found
    roots = [
        os.environ.get("ANDROID_HOME"),
        os.environ.get("ANDROID_SDK_ROOT"),
        # The default location of the Android SDK on Windows.
        os.path.join(os.environ.get("LOCALAPPDATA", ""), "Android", "Sdk"),
    ]
    candidates: list[Path] = []
    for root in roots:
        if not root:
            continue
        tools = Path(root) / "build-tools"
        if not tools.is_dir():
            continue
        candidates.extend(
            path for path in tools.glob("*/apksigner*") if path.is_file()
        )
    if not candidates:
        return None
    candidates.sort(key=lambda path: path.parent.name)
    return str(candidates[-1])


def verify_with_apksigner(apksigner: str, apk: Path, fingerprint: str) -> None:
    result = subprocess.run(
        [apksigner, "verify", "--print-certs", str(apk)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        fail(f"apksigner rejected the APK: {result.stdout.strip()} {result.stderr.strip()}")
    # apksigner labels differ between build-tools versions ("Signer #1
    # certificate SHA-256 digest:" and "Signer #1: certificate SHA-256
    # digest:"), so read the digest itself rather than the label.
    digests: list[str] = []
    for line in result.stdout.splitlines():
        if "SHA-256 digest" not in line:
            continue
        match = re.search(r"\b([0-9A-Fa-f]{64})\b", line)
        if match:
            digests.append(match.group(1).upper())
    if not digests:
        fail(
            "apksigner reported no signer certificate digest; output was:\n"
            + result.stdout.strip()
        )
    if fingerprint and fingerprint.upper() not in digests:
        fail(
            "the APK is signed by an unexpected certificate: "
            f"{digests[0]} instead of {fingerprint.upper()}"
        )
    schemes = [
        line.strip()
        for line in result.stdout.splitlines()
        if "Verified using" in line
    ]
    print(f"apksigner={apksigner}")
    for scheme in schemes:
        print(f"  {scheme}")
    for digest in digests:
        print(f"signer_certificate_sha256={digest}")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("apk")
    parser.add_argument("--certificate", required=True)
    parser.add_argument("--fingerprint", default="")
    arguments = parser.parse_args()

    apk = Path(arguments.apk)
    certificate = Path(arguments.certificate)
    if not apk.is_file():
        fail(f"missing APK: {apk}")
    if not certificate.is_file():
        fail(f"missing certificate: {certificate}")

    expected = certificate.read_bytes()
    actual_digest = hashlib.sha256(expected).hexdigest().upper()
    if arguments.fingerprint and actual_digest != arguments.fingerprint.upper():
        fail(
            "the certificate file does not match the expected fingerprint: "
            f"{actual_digest} instead of {arguments.fingerprint.upper()}"
        )

    data = apk.read_bytes()
    if expected not in data:
        fail("the APK does not embed the Fortiq release certificate")

    print(f"certificate_sha256={actual_digest}")
    print("release_certificate=embedded")

    apksigner = find_apksigner()
    if apksigner is None:
        print("apksigner=not-found (signature integrity not checked)")
        return
    verify_with_apksigner(apksigner, apk, actual_digest)


if __name__ == "__main__":
    main()
