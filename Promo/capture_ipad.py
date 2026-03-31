#!/usr/bin/env python3
"""Capture iPad promotional screenshots at 2064x2752."""
import subprocess
import os

if __name__ == "__main__":
    promo_dir = os.path.dirname(os.path.abspath(__file__))
    swift_path = os.path.join(promo_dir, "capture.swift")

    screenshots = [
        ("ipad_screenshot1.html", "ipad_promo_checkin_2064x2752.png", 2064, 2752),
        ("ipad_screenshot2.html", "ipad_promo_calendar_2064x2752.png", 2064, 2752),
        ("ipad_screenshot3.html", "ipad_promo_insights_2064x2752.png", 2064, 2752),
    ]

    for html_file, output_file, w, h in screenshots:
        html_path = os.path.join(promo_dir, html_file)
        output_path = os.path.join(promo_dir, output_file)
        print(f"Capturing {html_file} -> {output_file} ({w}x{h})...")
        result = subprocess.run(
            ["swift", swift_path, html_path, output_path, str(w), str(h)],
            capture_output=True, text=True, timeout=30
        )
        if result.returncode != 0:
            print(f"  stderr: {result.stderr}")
        else:
            print(f"  {result.stdout.strip()}")

    print("\nDone! Files saved in:", promo_dir)
