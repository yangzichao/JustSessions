import AVFoundation
import SwiftUI
import VisionKit

struct PairingScannerSheet: View {
    let onScanned: (String) -> Void
    let onCancel: () -> Void
    @State private var cameraAccess = AVCaptureDevice.authorizationStatus(for: .video)

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Scan Pairing Code")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                }
        }
        .task {
            if cameraAccess == .notDetermined {
                _ = await AVCaptureDevice.requestAccess(for: .video)
                cameraAccess = AVCaptureDevice.authorizationStatus(for: .video)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if !DataScannerViewController.isSupported {
            ScannerUnavailableView(onPairingLinkEntered: onScanned)
        } else if cameraAccess == .denied || cameraAccess == .restricted {
            CameraAccessDeniedView()
        } else if cameraAccess == .authorized {
            QRCodeScannerView(onScanned: onScanned)
                .ignoresSafeArea(edges: .bottom)
                .overlay(alignment: .bottom) {
                    Text("Point at the code on your Mac's Phone access page.")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.ultraThinMaterial, in: .capsule)
                        .padding(.bottom, 40)
                }
        } else {
            ProgressView()
        }
    }
}

struct CameraAccessDeniedView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label("Camera access is off", systemImage: "camera.fill")
        } description: {
            Text("Allow camera access to scan the pairing code your Mac shows.")
        } actions: {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(ThemeProminentButtonStyle())
        }
    }
}

struct ScannerUnavailableView: View {
    let onPairingLinkEntered: (String) -> Void
    @State private var pairingLinkText = ""

    var body: some View {
        ContentUnavailableView {
            Label("This device can't scan codes", systemImage: "qrcode.viewfinder")
        } description: {
            Text("Open the pairing link from your Mac on this \(ThisDevice.model) instead.")
        } actions: {
            #if DEBUG
                VStack(spacing: 10) {
                    TextField("justsessions://pair?…", text: $pairingLinkText)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.system(.footnote, design: .monospaced))
                    Button("Pair") { onPairingLinkEntered(pairingLinkText) }
                        .buttonStyle(ThemeProminentButtonStyle())
                        .disabled(pairingLinkText.isEmpty)
                }
                .padding(.horizontal, 24)
            #endif
        }
    }
}
