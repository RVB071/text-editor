import SwiftUI

struct BranchSelectorView: View {
    let branches: [GitHubBranch]
    @Binding var selectedBranch: String?
    let defaultBranch: String

    var body: some View {
        Menu {
            ForEach(branches) { branch in
                Button {
                    selectedBranch = branch.name == defaultBranch ? nil : branch.name
                } label: {
                    HStack {
                        Text(branch.name)
                        if branch.name == currentBranch {
                            Image(systemName: "checkmark")
                        }
                        if branch.isProtected {
                            Image(systemName: "lock.fill")
                        }
                    }
                }
            }
        } label: {
            Label(currentBranch, systemImage: "arrow.triangle.branch")
                .font(.caption)
                .lineLimit(1)
        }
        .menuStyle(.borderlessButton)
    }

    private var currentBranch: String {
        selectedBranch ?? defaultBranch
    }
}
