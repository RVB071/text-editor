import SwiftUI

struct RepoCustomizeView: View {
    @Environment(GitHubAuthService.self) private var authService
    @Environment(\.dismiss) private var dismiss
    
    let repository: StoredRepository
    
    @State private var displayName: String
    @State private var selectedIcon: String
    @State private var selectedColor: String
    
    private let iconOptions = [
        "folder.fill", "doc.fill", "book.fill", "star.fill", "heart.fill",
        "bolt.fill", "flame.fill", "leaf.fill", "drop.fill", "hammer.fill",
        "wrench.fill", "gearshape.fill", "puzzlepiece.fill", "paintbrush.fill",
        "pencil.fill", "highlighter", "note.text", "text.alignleft",
        "archivebox.fill", "tray.fill", "externaldrive.fill", "desktopcomputer",
        "laptopcomputer", "iphone", "applelogo", "swift", "chevron.left.forwardslash.chevron.right"
    ]
    
    private let colorOptions = [
        "#007AFF", "#FF5733", "#28A745", "#FFC107", "#DC3545",
        "#6F42C1", "#17A2B8", "#6610F2", "#E83E8C", "#20C997",
        "#FF6B6B", "#4ECDC4", "#45B7D1", "#96CEB4", "#FFEAA7",
        "#DDA0DD", "#98D8C8", "#F7DC6F", "#BB8FCE", "#85C1E9"
    ]
    
    init(repository: StoredRepository) {
        self.repository = repository
        _displayName = State(initialValue: repository.displayName)
        _selectedIcon = State(initialValue: repository.iconName)
        _selectedColor = State(initialValue: repository.iconColor)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Display Name") {
                    TextField("Custom name", text: $displayName)
                }
                
                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 12) {
                        ForEach(iconOptions, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title2)
                                    .frame(width: 40, height: 40)
                                    .background(
                                        selectedIcon == icon 
                                            ? Color(hex: selectedColor)?.opacity(0.3) 
                                            : Color.clear
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 10), spacing: 8) {
                        ForEach(colorOptions, id: \.self) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(Color(hex: color) ?? .blue)
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.primary, lineWidth: selectedColor == color ? 2 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Preview") {
                    HStack(spacing: 12) {
                        Image(systemName: selectedIcon)
                            .font(.title2)
                            .foregroundStyle(Color(hex: selectedColor) ?? .blue)
                            .frame(width: 32)
                        
                        VStack(alignment: .leading) {
                            Text(displayName.isEmpty ? repository.name : displayName)
                                .font(.body)
                            Text(repository.name)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("Customize Repository")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(displayName.isEmpty)
                }
            }
        }
    }
    
    private func saveChanges() {
        var updated = repository
        updated.displayName = displayName.isEmpty ? repository.name : displayName
        updated.iconName = selectedIcon
        updated.iconColor = selectedColor
        authService.updateRepository(updated)
        dismiss()
    }
}
