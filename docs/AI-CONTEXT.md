# TextEditor — AI Context Document

> Read this file at the start of every AI session to understand the project structure, architecture, conventions, and current state. This is your single source of truth for continuing development or fixing bugs.

## Project Overview

**TextEditor** is a cross-platform markdown editor for **macOS and iOS/iPadOS** (iOS 26+/macOS 26+) with direct GitHub integration. Users can browse GitHub repositories, open files, edit them in a monospaced editor with live side-by-side preview, and commit & push changes back.

- **Bundle ID**: `com.rvb071.texteditor`
- **GitHub repo**: `RVB071/text-editor` — https://github.com/RVB071/text-editor
- **Project location**: `/Users/rutgervanbostelen/Developer/text-editor`
- **Build system**: `xcodegen` (installed at `/opt/homebrew/bin/xcodegen`) generates `TextEditor.xcodeproj` from `project.yml`
- **Swift version**: 6.0 with `SWIFT_STRICT_CONCURRENCY: complete`
- **External dependency**: `swift-markdown` (Apple, `0.5.0+`) for AST-based markdown parsing

## Key Features

1. **Markdown editing** — Plain `String` binding to `TextEditor(text:)` (iOS 26 native), monospaced font
2. **Live preview** — Side-by-side on wide screens (macOS: `HSplitView`, iPad: `HStack`), tabbed on iPhone (`TabView`)
3. **GitHub integration** — OAuth Device Flow + PAT fallback, browse repos, open/edit files, commit & push via REST API
4. **Multi-repo management** — Add/remove repos, custom name/icon/color per repo, drag-and-drop reordering
5. **Tabbed editing** — Multiple files open simultaneously with glass-effect tabs
6. **Light/dark mode** — System/Light/Dark via `AppearanceMode` enum, persisted in `@AppStorage`
7. **Liquid Glass UI** — iOS 26 design language on navigation layer (toolbar, sidebar, tabs), never on content/editor

## Architecture

### Pattern: MV (Model-View) — NO ViewModels

Views are state expressions. Services are `@Observable` classes injected via `.environment()`. No intermediate ViewModel layer.

### Critical Rule: All `@Observable` service classes MUST be `@MainActor`

Swift 6 strict concurrency requires this. Every service class follows `@MainActor @Observable class ServiceName`.

### Service Dependency Graph

```
TextEditorApp (@main)
├── @State GitHubAuthService     ─── injected via .environment()
├── @State GitHubService(authService:)  ─── depends on AuthService
├── @State MarkdownService
├── @State DocumentService
└── @State EditorSettings
```

`GitHubService` receives `GitHubAuthService` via init (not environment) because it needs the auth token for API calls.

### Data Flow: Opening a GitHub File (Core Flow)

```
SidebarView (select repo → loadFileTree)
  └─ FileTreeView (tap file button)
     └─ SidebarView.openFile() → documentService.openGitHubFile(repo, file, gitHubService)
        └─ gitHubService.getFileContent(repo, path) → (content: String, sha: String)
        └─ Creates Document(source: .gitHub(repo, path, sha))
     └─ ContentView.onChange(activeDocumentId) → columnVisibility = .detailOnly [iPhone]
     └─ EditorContainerView → SplitEditorView → MarkdownEditorView
        └─ User edits → document.isModified = true
     └─ EditorToolbar shows green commit button (when isGitHub && isModified)
        └─ CommitSheetView
        └─ documentService.saveGitHubDocument(id, gitHubService, message)
           └─ gitHubService.saveFile(repo, path, content, sha, message) → PUT Contents API
           └─ Returns new SHA → updates Document.source
        └─ NotificationCenter.post(.fileTreeNeedsRefresh)
```

### Data Flow: StoredRepository ↔ GitHubRepository

`StoredRepository` is the persisted model (UserDefaults) with custom metadata (displayName, iconName, iconColor, sortOrder). `GitHubRepository` is the API model decoded from GitHub JSON. When opening a file, `SidebarView` reconstructs a `GitHubRepository` from `StoredRepository` fields to pass to `GitHubService`.

## File Structure

```
/Users/rutgervanbostelen/Developer/text-editor/
├── project.yml                              # xcodegen config — TWO targets (iOS + macOS), TWO test targets
├── docs/
│   └── AI-CONTEXT.md                        # This file
├── TextEditor/
│   ├── App/
│   │   ├── TextEditorApp.swift              # @main, creates all services, injects via .environment()
│   │   └── ContentView.swift                # NavigationSplitView root, fileImporter, auth sheet
│   ├── Models/
│   │   ├── Document.swift                   # Document + DocumentSource enum (.local/.gitHub/.untitled)
│   │   ├── GitHubRepository.swift           # API model with explicit CodingKeys (snake_case)
│   │   ├── GitHubFile.swift                 # File tree model — isTextFile, isMarkdown, iconName
│   │   ├── GitHubAuthModels.swift           # DeviceCodeResponse, AccessTokenResponse, GitHubUser, errors
│   │   ├── EditorSettings.swift             # @Observable preferences, AppearanceMode, PlatformFont
│   │   └── StoredRepository.swift           # Persisted repo metadata with Color(hex:) extension
│   ├── Services/
│   │   ├── KeychainHelper.swift             # Keychain CRUD (service: com.rvb071.texteditor)
│   │   ├── GitHubAuthService.swift          # Auth + repo CRUD, Device Flow, PAT, session restore
│   │   ├── GitHubService.swift              # REST API: getFileTree, getFileContent, saveFile
│   │   ├── DocumentService.swift            # Open/close/save documents, tab management, bindings
│   │   └── MarkdownService.swift            # highlightForEditor + renderForPreview
│   ├── Views/
│   │   ├── Sidebar/
│   │   │   ├── SidebarView.swift            # Repo list, file tree, local files
│   │   │   ├── StoredRepoRow                # (inline in SidebarView.swift) — repo list row
│   │   │   ├── LocalFilesSection.swift      # "Open File..." button + open local docs list
│   │   │   ├── FileTreeView.swift           # Recursive DisclosureGroup file tree
│   │   │   ├── RepoPickerView.swift         # Sheet to add/remove repos from GitHub account
│   │   │   └── RepoCustomizeView.swift      # Sheet to set display name, icon, color
│   │   ├── Editor/
│   │   │   ├── EditorContainerView.swift    # Tabs + editor/welcome + loading overlay + alerts
│   │   │   ├── DocumentTabsView.swift       # Horizontal scrolling glass-effect tabs
│   │   │   ├── SplitEditorView.swift        # Editor + preview split (platform-adaptive)
│   │   │   ├── MarkdownEditorView.swift     # TextEditor(text:) with plain String binding
│   │   │   └── EditorToolbar.swift          # Floating glass toolbar (format buttons + commit)
│   │   ├── Preview/
│   │   │   └── MarkdownPreviewView.swift    # Rendered AttributedString preview with debounce
│   │   ├── Auth/
│   │   │   └── GitHubAuthView.swift         # Device Flow + PAT authentication sheet
│   │   ├── Components/
│   │   │   ├── CommitSheetView.swift        # Commit message form + push
│   │   │   └── WelcomeView.swift            # Empty state with New/Open buttons
│   │   └── Settings/
│   │       ├── SettingsView.swift           # Theme, font, preview toggles
│   │       └── GitHubSettingsView.swift     # Connected user info + sign out
│   ├── Utilities/
│   │   ├── AttributedStringBuilder.swift    # EditorHighlightVisitor + PreviewRenderVisitor
│   │   ├── MarkdownFormat.swift             # Format enum with toolbar actions
│   │   └── NotificationNames.swift          # .fileTreeNeedsRefresh, .showCommitSheet
│   └── Resources/
│       └── Assets.xcassets/
│           └── AppIcon.appiconset/          # Custom paper+pencil on liquid glass gradient
├── TextEditorTests/
│   └── TextEditorTests.swift
└── TextEditor.xcodeproj/                    # Generated by xcodegen — DO NOT edit manually
```

## GitHub API Details

### Authentication
- **Primary**: OAuth Device Flow (no client_secret needed) — `clientId` is `"PLACEHOLDER_CLIENT_ID"` in `GitHubAuthService.swift` (user registers their own OAuth App)
- **Fallback**: Personal Access Token (PAT) paste
- **Storage**: Token in Keychain (`github.authToken`), method in Keychain (`github.authMethod`)
- **Scope**: `repo` (full repository access)

### API Endpoints Used
| Operation | Method | Endpoint |
|---|---|---|
| List repos | GET | `/user/repos?per_page=100&sort=updated&type=all` |
| File tree | GET | `/repos/{owner}/{repo}/git/trees/{branch}?recursive=1` |
| Read file | GET | `/repos/{owner}/{repo}/contents/{path}?ref={branch}` |
| Write file | PUT | `/repos/{owner}/{repo}/contents/{path}` |

### Important API Quirks
- **Base64 content** from GitHub has embedded `\n` characters — must strip before `Data(base64Encoded:)`
- **`GitHubRepository`** uses explicit `CodingKeys` mapping snake_case, so both plain `JSONDecoder()` and `.convertFromSnakeCase` work correctly
- **`GitHubService`** uses a shared `JSONDecoder.github` with `.convertFromSnakeCase` for internal response models
- **Rate limiting**: tracked via `X-RateLimit-Remaining` and `X-RateLimit-Reset` headers

## Platform-Specific Code

### Compilation Conditionals
- `#if os(macOS)` / `#if os(iOS)` used throughout
- `#if canImport(AppKit)` / `#if canImport(UIKit)` for framework imports
- `PlatformFont` typealias: `NSFont` on macOS, `UIFont` on iOS

### Platform Differences
| Feature | macOS | iOS |
|---|---|---|
| Split editor | `HSplitView` | `HStack` (regular) / `TabView` (compact) |
| Editor background | `Color(nsColor: .textBackgroundColor)` | `Color(uiColor: .systemBackground)` |
| Code block background | `Color(nsColor: .controlBackgroundColor)` | `Color(uiColor: .secondarySystemBackground)` |
| Settings | Separate `Settings` scene | Sheet from sidebar toolbar |
| Menu commands | `CommandGroup` + keyboard shortcuts | N/A |
| Cmd+S | Posts `.showCommitSheet` notification | N/A |
| Material | `.regularMaterial` | `.ultraThinMaterial` |

## Liquid Glass Conventions

- **Glass ONLY on navigation layer**: toolbar, sidebar, tabs — NEVER on content/editor area
- **`GlassEffectContainer`** groups glass elements: `DocumentTabsView`, `EditorToolbar`
- **`.glassEffect(.regular)`** for inactive states, **`.tint(Color.accentColor)`** for active
- **`.glassEffectID()`** for morphing transitions within a `@Namespace`
- **Monochrome icons** (`.symbolRenderingMode(.monochrome)`), tint only for active states
- **`NavigationSplitView`** gets Liquid Glass sidebar automatically in iOS 26

## Notifications

| Name | Posted by | Observed by | Purpose |
|---|---|---|---|
| `.fileTreeNeedsRefresh` | `CommitSheetView` after push | `SidebarView` | Reload file tree after commit |
| `.showCommitSheet` | `TextEditorApp` (Cmd+S) | `SplitEditorView` | Open commit sheet on macOS |

## Build Commands

```bash
# Regenerate Xcode project (MUST run after adding/removing files)
cd /Users/rutgervanbostelen/Developer/text-editor
/opt/homebrew/bin/xcodegen generate

# Build macOS
xcodebuild build -project TextEditor.xcodeproj -scheme TextEditor-macOS \
  -configuration Debug -destination "platform=macOS" CODE_SIGNING_ALLOWED=NO

# Build iOS
xcodebuild build -project TextEditor.xcodeproj -scheme TextEditor-iOS \
  -configuration Debug -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO
```

## Known Gotchas & Past Bugs (Lessons Learned)

### 1. `EditorHighlightVisitor` — DO NOT reconstruct text from AST
The visitor must apply attributes BY RANGE to the full source string. A previous version tried to concatenate text from AST node pieces, which lost inter-block whitespace and corrupted document content. The fix: start with `AttributedString(source)` and only modify attributes via `attributedRange(for:)`.

### 2. `MarkdownEditorView` — Use plain `String` binding
`TextEditor(text:)` with a plain `String` binding works in iOS 26. Do NOT use `AttributedString` for the editor binding — it causes content corruption when the AST visitor has bugs. The highlighting is only used for preview.

### 3. `.onTapGesture` on container views swallows button taps
Never add `.onTapGesture` to a view that contains `Button`s. It intercepts the tap before the button receives it. Use the button's action directly instead.

### 4. `.sheet(isPresented:)` inside `ForEach` — presentation conflicts
Every row in the ForEach binds to the same boolean, causing SwiftUI sheet conflicts. Move the `.sheet` modifier OUTSIDE the `ForEach`, binding it once.

### 5. Button hit areas in `List` / `DisclosureGroup`
Buttons inside `List` and `DisclosureGroup` may have unreliable hit areas. Always add:
```swift
.contentShape(Rectangle())
.frame(maxWidth: .infinity, alignment: .leading)
```

### 6. iPhone `NavigationSplitView` doesn't auto-navigate to detail
When `activeDocumentId` changes, iPhone stays on the sidebar. Fix: add `onChange(of: activeDocumentId)` that sets `columnVisibility = .detailOnly` when `sizeClass == .compact`.

### 7. `Markdown.Text` collides with `SwiftUI.Text`
In files that `import Markdown`, always use `Markdown.Text` for the AST node type to avoid ambiguity with `SwiftUI.Text`.

### 8. `.accentColor` deprecated in iOS 26
Use `.tint()` instead for `ShapeStyle` contexts.

### 9. GitHub Base64 newlines
GitHub API returns Base64 content with embedded `\n` characters. Strip them: `content.replacingOccurrences(of: "\n", with: "")` before `Data(base64Encoded:)`.

## Model Quick Reference

### Document
```swift
struct Document: Identifiable, Equatable {
    let id: UUID
    var title: String
    var content: String          // Plain text — the source of truth
    var source: DocumentSource   // .local(url) | .gitHub(repo, path, sha) | .untitled
    var isModified: Bool
    var lastSavedAt: Date?
}
```

### GitHubRepository (API model)
```swift
struct GitHubRepository: Identifiable, Codable, Hashable, Sendable {
    let id: Int
    let name: String             // "text-editor"
    let fullName: String         // "RVB071/text-editor"
    let owner: GitHubOwner      // .login, .avatarUrl
    let isPrivate: Bool
    let defaultBranch: String    // "main"
    let description: String?
    let htmlUrl: String?
}
```

### StoredRepository (persisted model)
```swift
struct StoredRepository: Identifiable, Codable, Hashable {
    let id: UUID
    let repoId: Int              // Maps to GitHubRepository.id
    // ... all GitHubRepository fields flattened ...
    var displayName: String      // Custom user name
    var iconName: String         // SF Symbol name
    var iconColor: String        // Hex "#FF5733"
    var sortOrder: Int           // For drag-and-drop
}
```

### GitHubFile
```swift
struct GitHubFile: Identifiable, Hashable, Sendable {
    var id: String { path }
    let name: String
    let path: String
    let type: FileType           // .file (.blob) | .dir (.tree)
    let sha: String
    let size: Int?
    var children: [GitHubFile]?
    var isMarkdown: Bool         // .md, .markdown, .mdown, .mkd
    var isTextFile: Bool         // Extensive list of text extensions
}
```

## Service Quick Reference

### DocumentService
- `openDocuments: [Document]` — all open tabs
- `activeDocumentId: UUID?` — currently focused tab
- `activeDocument: Document?` — computed get/set for the active doc
- `openGitHubFile(repo:file:gitHubService:)` — fetches content, creates Document, activates
- `saveGitHubDocument(id:gitHubService:message:)` — commits & pushes, updates SHA
- `binding(for: UUID) -> Binding<Document>` — two-way binding for editor views
- `isLoadingFile` / `loadingFileName` — loading overlay state
- `errorMessage` / `successMessage` — alert/banner state

### GitHubService
- `getFileTree(repo:) -> [GitHubFile]` — recursive tree via Git Trees API
- `getFileContent(repo:path:) -> (content: String, sha: String)` — via Contents API
- `saveFile(repo:path:content:sha:message:) -> String` — PUT Contents API, returns new SHA
- Internal tree building: `GitTreeEntry` → `GitHubFileNode` (dict tree) → `[GitHubFile]` (sorted)

### GitHubAuthService
- `isAuthenticated` / `currentUser` / `authMethod` — auth state
- `storedRepositories: [StoredRepository]` — persisted in UserDefaults
- `startDeviceFlow()` / `pollForToken()` — OAuth Device Flow
- `authenticateWithPAT()` — PAT fallback
- `restoreSession()` — loads token from Keychain, fetches user, loads repos
- `addRepository()` / `removeRepository()` / `updateRepository()` / `reorderRepositories()` — CRUD

### MarkdownService
- `highlightForEditor(String) -> AttributedString` — syntax coloring (range-based, preserves source)
- `renderForPreview(String) -> AttributedString` — rich rendered output (no syntax markers)

## Editor Settings (persisted via @AppStorage)
| Key | Type | Default |
|---|---|---|
| `editorFontSize` | Double | 15 |
| `editorFontFamily` | String | "SF Mono" |
| `showLineNumbers` | Bool | false |
| `showPreview` | Bool | true |
| `wordWrap` | Bool | true |
| `tabSize` | Int | 4 |
| `appearanceMode` | String | "system" |

## Checklist Before Making Changes

1. After adding/removing/renaming files → run `xcodegen generate`
2. After code changes → build BOTH targets (macOS + iOS) to verify
3. All `@Observable` classes → must be `@MainActor`
4. Never use `as any`, `@ts-ignore`, `@ts-expect-error` equivalents
5. Never suppress concurrency warnings — fix them properly
6. Glass effects only on navigation UI, never on content
7. Test file-opening flow end-to-end after any change to sidebar, document service, or GitHub service
