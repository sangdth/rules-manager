import SwiftUI

struct UpdateButton: View {
    @Bindable var viewModel: MainViewModel
    
    var body: some View {
        if viewModel.hasChanges {
            Button {
                Task {
                    await viewModel.updateAllAffected()
                }
            } label: {
                Label(
                    "\(viewModel.affectedApplications.count) Change\(viewModel.affectedApplications.count == 1 ? "" : "s")",
                    systemImage: "arrow.triangle.2.circlepath"
                )
            }
            .buttonStyle(.borderedProminent)
            .pointingHandCursor()
        }
    }
}

