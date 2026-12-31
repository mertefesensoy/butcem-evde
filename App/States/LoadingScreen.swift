import SwiftUI

/// While the records are read for the first time: the launch screen's plain background, so that the short moment
/// it usually takes isn't seen (ADR-0018).
struct LoadingScreen: View {
    var body: some View { Color(.systemBackground).ignoresSafeArea() }
}
