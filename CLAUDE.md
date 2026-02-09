# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

VisionClaw is a real-time AI assistant iOS app for Meta Ray-Ban smart glasses. It streams camera frames (~1fps JPEG) and bidirectional audio over WebSocket to Google's Gemini Live API, and optionally delegates agentic tasks (messaging, web search, smart home, etc.) to an OpenClaw gateway via HTTP.

## Build & Run

This is a native iOS Xcode project. There are no external package managers (no SPM, CocoaPods, or Carthage).

```bash
# Open in Xcode
open samples/CameraAccess/CameraAccess.xcodeproj

# Build from command line
xcodebuild -project samples/CameraAccess/CameraAccess.xcodeproj \
  -scheme CameraAccess \
  -destination 'platform=iOS,name=<device>' \
  build
```

- **Target:** iOS 17.0+, Xcode 15.0+
- **Configuration before running:** Replace placeholder values in `samples/CameraAccess/CameraAccess/Gemini/GeminiConfig.swift` (API key, OpenClaw host/tokens)
- **No automated test suite exists**
- **No linter configuration** — relies on Xcode's Swift compiler diagnostics

## Source Code Location

All app source lives under `samples/CameraAccess/CameraAccess/`.

## Architecture

**MVVM pattern** with a layered service architecture:

```
SwiftUI Views (Views/)
       ↓
ViewModels (ViewModels/ + Gemini/GeminiSessionViewModel.swift)
       ↓
Services (GeminiLiveService, AudioManager, OpenClawBridge)
       ↓
External APIs (Gemini WebSocket, OpenClaw HTTP)
```

### Core Modules

| Module | Key File | Role |
|--------|----------|------|
| **Gemini WebSocket** | `Gemini/GeminiLiveService.swift` | Bidirectional WebSocket client using URLSessionWebSocketTask. Sends audio/video, receives audio/transcripts/tool calls. |
| **Audio Pipeline** | `Gemini/AudioManager.swift` | AVAudioEngine-based mic capture (PCM Int16 16kHz) → accumulates ~100ms chunks → Gemini. Playback: Gemini PCM 24kHz → AVAudioPlayerNode. |
| **Session Orchestrator** | `Gemini/GeminiSessionViewModel.swift` | Wires GeminiLiveService + AudioManager + ToolCallRouter. Manages session lifecycle and state. |
| **Configuration** | `Gemini/GeminiConfig.swift` | All API keys, endpoints, model selection, system prompt, audio/video parameters. |
| **Tool Calling** | `OpenClaw/ToolCallRouter.swift` + `OpenClaw/OpenClawBridge.swift` | Routes Gemini's `execute` tool calls to OpenClaw gateway via HTTP POST to `/v1/chat/completions`. |
| **iPhone Camera** | `iPhone/IPhoneCameraManager.swift` | AVCaptureSession wrapper for testing without glasses. |
| **DAT SDK Integration** | `ViewModels/WearablesViewModel.swift` | Meta Wearables DAT SDK device discovery and stream session management. |

### Key Design Decisions

- **Single `execute` tool**: All agentic tasks route through one Gemini function declaration; OpenClaw handles tool diversity.
- **Native audio over WebSocket**: No speech-to-text intermediary — PCM audio streams directly to/from Gemini Live for lower latency.
- **Audio session modes**: iPhone mode uses `.voiceChat` (echo cancellation + mic gating during AI speech); glasses mode uses `.videoChat` (mic on glasses, speaker on phone — no echo path).
- **Video throttling**: Both camera sources throttle to ~1fps with 50% JPEG quality to manage bandwidth.
- **Session isolation**: Fresh OpenClaw session per Gemini session to avoid stale context.

### Navigation Flow

```
CameraAccessApp (entry point, DAT SDK init)
  → MainAppView
    ├─ Registered → StreamSessionView (device selection) → StreamView (active AI session)
    └─ Unregistered → HomeScreenView → RegistrationView
```

## Frameworks

- **MWDATCore / MWDATCamera / MWDATMockDevice** — Meta Wearables DAT SDK (xcframeworks, not in git)
- **AVFoundation** — Camera capture and audio engine
- **SwiftUI** — All UI
- **URLSession** — WebSocket (Gemini) and HTTP (OpenClaw)

## Sensitive Files

- `GeminiConfig.swift` contains API key and token placeholders — never commit real values
- `Info.plist` contains Meta DAT SDK identifiers (AppLinkURLScheme, MetaAppID, ClientToken)
