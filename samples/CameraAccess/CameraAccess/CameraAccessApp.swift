/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the license found in the
 * LICENSE file in the root directory of this source tree.
 */

//
// CameraAccessApp.swift
//
// Main entry point for the CameraAccess sample app demonstrating the Meta Wearables DAT SDK.
// This app shows how to connect to wearable devices (like Ray-Ban Meta smart glasses),
// stream live video from their cameras, and capture photos. It provides a complete example
// of DAT SDK integration including device registration, permissions, and media streaming.
//

import Foundation
import MWDATCore
import SwiftUI

#if DEBUG
import MWDATMockDevice
#endif

@main
struct CameraAccessApp: App {
  #if DEBUG
  // Debug menu for simulating device connections during development
  @StateObject private var debugMenuViewModel = DebugMenuViewModel(mockDeviceKit: MockDeviceKit.shared)
  #endif
  private let wearables: WearablesInterface
  @StateObject private var wearablesViewModel: WearablesViewModel
  @State private var showDeveloperConfig = false

  init() {
    do {
      try Wearables.configure()
    } catch {
      #if DEBUG
      NSLog("[CameraAccess] Failed to configure Wearables SDK: \(error)")
      #endif
    }
    let wearables = Wearables.shared
    self.wearables = wearables
    self._wearablesViewModel = StateObject(wrappedValue: WearablesViewModel(wearables: wearables))
  }

  var body: some Scene {
    WindowGroup {
      ZStack {
        // Main app view with access to the shared Wearables SDK instance
        // The Wearables.shared singleton provides the core DAT API
        MainAppView(wearables: Wearables.shared, viewModel: wearablesViewModel)
          // Show error alerts for view model failures
          .alert("Error", isPresented: $wearablesViewModel.showError) {
            Button("OK") {
              wearablesViewModel.dismissError()
            }
          } message: {
            Text(wearablesViewModel.errorMessage)
          }
          #if DEBUG
        .sheet(isPresented: $debugMenuViewModel.showDebugMenu) {
          MockDeviceKitView(viewModel: debugMenuViewModel.mockDeviceKitViewModel)
        }
        .overlay {
          DebugMenuView(debugMenuViewModel: debugMenuViewModel)
        }
          #endif

        // Registration view handles the flow for connecting to the glasses via Meta AI
        RegistrationView(viewModel: wearablesViewModel)

        // Settings gear to re-open developer config after initial setup
        if !showDeveloperConfig {
          VStack {
            HStack {
              Spacer()
              Button {
                showDeveloperConfig = true
              } label: {
                Image(systemName: "gearshape.fill")
                  .font(.system(size: 20))
                  .foregroundStyle(.secondary)
                  .padding(12)
              }
            }
            Spacer()
          }
        }

        // Show developer config if secrets are missing or user opened it
        if showDeveloperConfig {
          DeveloperConfigView {
            // Re-check configuration after dismiss
            showDeveloperConfig = !KeychainService.isConfigured()
          }
          .transition(.move(edge: .bottom))
        }
      }
      .animation(.easeInOut, value: showDeveloperConfig)
      .onAppear {
        showDeveloperConfig = !KeychainService.isConfigured()
      }
    }
  }
}
