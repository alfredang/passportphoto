# Passport Photo 📸

> Turn a selfie into a clean, compliant passport photo — background removed, distractions filtered out, and cropped to an official size. **100% on-device.**

![Platform](https://img.shields.io/badge/platform-iOS%2017%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange?logo=swift)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF?logo=swift)
![Vision](https://img.shields.io/badge/Apple-Vision-black?logo=apple)
![License](https://img.shields.io/badge/license-MIT-green)
[![App Store](https://img.shields.io/badge/App%20Store-Download-0D96F6?logo=apple)](https://apps.apple.com/us/app/tertiary-passport-photo/id6782430909)

<p align="center">
  <a href="https://apps.apple.com/us/app/tertiary-passport-photo/id6782430909">
    <img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" alt="Download on the App Store" height="48" />
  </a>
</p>

<p align="center">
  <img src="screenshot.png" alt="Passport Photo — home screen" width="300" />
</p>

> 📲 **Now available on the App Store** — [Tertiary Passport Photo](https://apps.apple.com/us/app/tertiary-passport-photo/id6782430909)

## ✨ Features

- **One-tap selfie capture** with a front-camera view and a head-positioning oval guide.
- **Automatic background removal** using Apple's Vision foreground-instance segmentation — isolates you and drops everything else.
- **Pure white background** compositing that meets passport / visa requirements.
- **Distraction & noise filtering** — clutter behind you is removed, edges are softened for a clean cut-out.
- **Face-aware cropping** that sizes and positions your head to official specifications (head height & eye line).
- **Per-country sizes** — pick your country (🇸🇬 Singapore by default) and the photo is cropped to that country's official passport dimensions.
- **300 DPI print-ready output** rendered at the exact pixel dimensions each authority expects.
- **4×6 inch print sheet** — lay out 1 to 6 photos (2 by default) on a standard 4×6 print, with spacing and dashed cutting guides.
- **Keep your own background** — switch off "Replace background with white" when your photo is already on a plain white wall; it is only cropped and sized.
- **Save to Photos or Share** directly from the app.
- **Feedback & About tabs** — message us on WhatsApp, view app/developer info.
- **Privacy first** — every image is processed on-device. Nothing is uploaded.

## 📐 Supported Countries

The default is **Singapore (35 × 45 mm)**. Output pixel sizes are at 300 DPI.

| Country | Physical size | Output (300 DPI) |
|---------|---------------|------------------|
| 🇸🇬 Singapore *(default)* | 35 × 45 mm | 413 × 531 px |
| 🇺🇸 United States | 51 × 51 mm (2 × 2 in) | 600 × 600 px |
| 🇬🇧 United Kingdom | 35 × 45 mm | 413 × 531 px |
| 🇪🇺 EU / Schengen | 35 × 45 mm | 413 × 531 px |
| 🇦🇺 Australia | 35 × 45 mm | 413 × 531 px |
| 🇨🇦 Canada | 50 × 70 mm | 591 × 827 px |
| 🇮🇳 India | 35 × 45 mm | 413 × 531 px |
| 🇨🇳 China | 33 × 48 mm | 390 × 567 px |
| 🇯🇵 Japan | 35 × 45 mm | 413 × 531 px |
| 🇲🇾 Malaysia | 35 × 50 mm | 413 × 591 px |

## 🧠 How It Works

```
 Selfie  ──►  Vision foreground mask  ──►  Composite over white  ──►  Face-aware crop  ──►  Passport photo
            (background/clutter removed)    (CIBlendWithMask)        (head size + eye line)   (300 DPI)
```

1. **Segment** — `VNGenerateForegroundInstanceMaskRequest` produces a high-resolution person mask.
2. **Composite** — Core Image `CIBlendWithMask` places the subject over a solid white background; the mask edge is lightly feathered.
3. **Crop** — `VNDetectFaceRectanglesRequest` locates the face; the crop is scaled so the head fills the spec's target fraction and the eye line sits at the required height, padding with white where needed.

## 🏗️ Tech Stack

- **Swift 5.9** / **SwiftUI** — declarative, native UI (iOS 17+)
- **Vision** — on-device person segmentation & face detection
- **Core Image** — masking & compositing
- **AVFoundation** — custom camera capture
- **PhotosUI / Photos** — library import and saving
- **XcodeGen** — project generation from [`project.yml`](project.yml)

## 🚀 Getting Started

### Prerequisites
- macOS with **Xcode 17+**
- iOS **17.0+** device or simulator
- [XcodeGen](https://github.com/yonprojects/XcodeGen) (`brew install xcodegen`)

### Build & Run

```bash
git clone https://github.com/alfredang/passportphoto.git
cd passportphoto

# Generate the Xcode project from project.yml
xcodegen generate

# Open and run
open PassportPhoto.xcodeproj
```

Then select a simulator or your device and press **⌘R**.

> The Vision foreground mask works best on a real device. Camera capture requires a physical iPhone (the Simulator has no camera — use **Choose from Library** there).

## 📁 Project Structure

```
passportphoto/
├── project.yml                      # XcodeGen project definition
├── Sources/
│   ├── PassportPhotoApp.swift       # App entry point
│   ├── ContentView.swift            # Root tab bar + main photo flow + background switch
│   ├── CameraView.swift             # Camera UI + preview bridge
│   ├── CameraManager.swift          # AVFoundation capture session
│   ├── PassportPhotoProcessor.swift # Vision segmentation + crop engine
│   ├── PrintSheet.swift             # 4×6 in print-sheet layout and rendering
│   ├── PhotoSpec.swift              # Per-country size specifications
│   ├── ResultView.swift             # Preview, single photo / 4×6 print, save (300 DPI) & share
│   ├── AboutView.swift              # About tab (app + developer info)
│   ├── FeedbackView.swift           # Feedback tab (WhatsApp)
│   └── Theme.swift                  # Design tokens & button styles
├── Resources/
│   └── Assets.xcassets              # App icon & accent color
├── CHANGELOG.md                     # Release notes (source of truth for What's New)
└── PRIVACY.md                       # Privacy policy (on-device, no data collection)
```

## 🔒 Privacy

Passport Photo never sends your images anywhere. Capture, background removal, cropping, and export all happen locally on your device. See [PRIVACY.md](PRIVACY.md) and the Tertiary Infotech [privacy policy](https://www.tertiaryinfotech.com/privacy) and [terms](https://www.tertiaryinfotech.com/terms).

## 📄 License

MIT
