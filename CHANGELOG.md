# Changelog

All notable changes to the Passport Photo iOS app are documented here.
Format: [Keep a Changelog](https://keepachangelog.com).

## [1.1.0] - 2026-12-03 - build 3

### Added
- 4x6 inch print sheet: lay out 1 to the maximum that fits (2 by default; 2 for US 2x2 in, up to 6 for 35x45 mm), with spacing and dashed cutting guides, exported at 300 DPI.
- "Replace background with white" switch: turn it off to keep a photo's own (already white) background; only cropping and sizing are applied. The choice is remembered.

### Changed
- Saved and shared photos are JPEGs tagged 300 DPI, so printers and print services size them correctly.
- Share button renamed "Share / Print"; Save and Share export whichever output is shown (single photo or 4x6 sheet).

## [1.0.0] - build 2

- First App Store release: selfie capture, on-device background removal, per-country passport sizes (Singapore default), Save and Share, Feedback and About tabs.
