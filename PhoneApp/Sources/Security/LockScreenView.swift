import SwiftUI

struct LockScreenView: View {
    let appLock: AppLockModel

    var body: some View {
        ZStack {
            Rectangle().fill(.regularMaterial).ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(.tint)
                Text("JustSessions is locked")
                    .font(.title2.weight(.semibold))
                Button {
                    Task { await appLock.unlock() }
                } label: {
                    Label("Unlock", systemImage: DeviceUnlockMethod.current.unlockSymbolName)
                        .frame(minWidth: 160)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(appLock.isAuthenticating)
            }
            .padding()
        }
    }
}
