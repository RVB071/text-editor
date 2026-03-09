# TextEditor — AI Context Document

> Read this file at the start of every AI session to understand the project structure, architecture, conventions, and current state. This is your single source of truth for continuing development or fixing bugs.

## Project Overview

**TextEditor** is a cross-platform markdown editor for **macOS and iOS/iPadOS** (iOS 26+/macOS 26+) with direct GitHub integration. Users can browse GitHub repositories, open files, edit them in a monospaced editor with live side-by-side preview, and commit & push changes back.

- **Bundle ID**: `com.rvb071.texteditor`
- **GitHub repo**: `RVB071/text-editor` — https://github.com/RVB071/text-editor
- **Project location**: `/Users/rutgervanbostelen/Developer/text-editor`
- **Build system**: `xcodegen` (installed at `/opt/homebrew/bin/xcodegen`) generates `TextEditor.xcodeproj` from `project.yml`
- **Swift version**: 6.0 with `SWIFT_STRICT_CONCURRENCY: complete`
- **External dependency**: `swift-markdown` (Apple, `0.5.0+`, resolved to `0.7.3` with `cmark-gfm 0.7.1`) for AST-based markdown parsing with GFM support

## Key Features

1. **Markdown editing** — Plain `String` binding to `TextEditor(text:)` (iOS 26 native), monospaced font, cursor-aware formatting
2. **Live preview** — Side-by-side on wide screens (macOS: `HSplitView`, iPad: `HStack`), tabbed on iPhone (`TabView`), with GFM rendering (tables, task lists, strikethrough)
3. **GitHub integration** — OAuth Device Flow + PAT fallback, browse repos, open/edit files, commit & push via REST API, branch selection, commit history, conflict resolution
4. **Multi-repo management** — Add/remove repos, custom name/icon/color per repo, drag-and-drop reordering
5. **Tabbed editing** — Multiple files open simultaneously with glass-effect tabs, unsaved changes dialog (Save/Discard/Cancel)
6. **Light/dark mode** — System/Light/Dark via `AppearanceMode` enum, persisted in `@AppStorage`
7. **Liquid Glass UI** — iOS 26 design language on navigation layer (toolbar, sidebar, tabs), never on content/editor
8. **Find & Replace** — Native `.findNavigator` integration via notification-driven toggle
9. **Quick Open** — ⌘P to search and jump to any file in the current repo
10. **Export** — Copy as HTML or export as `.html` file via `FileDocument`
11. **Auto-save** — 2-second debounced auto-save for local files (toggle in settings)
12. **Recent files** — Tracks last 10 opened files (local + GitHub), persisted in UserDefaults
13. **Offline indicator** — NWPathMonitor-driven banner when connectivity is lost
14. **Rate limit UI** — Live GitHub API call counter with color-coded status
15. **Skeleton loading** — Animated placeholder while file trees load
16. **Keyboard shortcuts** — Full ⌘-key shortcut set with dedicated reference sheet (⌘⇧/)
17. **Network retry** — Generic exponential-backoff retry wrapper for API calls
18. **File CRUD** — Create new files and delete files directly in GitHub repos
19. **Diff view** — Line-by-line comparison for commit previews and conflict resolution
20. **Commit history** — View last 30 commits per repo or per file
21. **Breadcrumb navigation** — File path breadcrumb bar in the editor container
22. **Word count** — Live word counter in the editor toolbar
23. **Drag & drop** — Open files by dropping them onto the main window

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
├── @State EditorSettings
└── @State NetworkMonitor        ─── started via .task { networkMonitor.start() }
```

`GitHubService` receives `GitHubAuthService` via init (not environment) because it needs the auth token for API calls.
`NetworkMonitor` uses NWPathMonitor on a background DispatchQueue with @MainActor updates.

### Data Flow: Opening a GitHub File (Core Flow)

```
SidebarView (select repo → loadFileTree with optional branch)
  └─ FileTreeView (tap file button)
     └─ SidebarView.openFile() → documentService.openGitHubFile(repo, file, gitHubService)
        └─ gitHubService.getFileContent(repo, path, ref) → (content: String, sha: String)
        └─ Creates Document(source: .gitHub(repo, path, sha))
     └─ ContentView.onChange(activeDocumentId) → columnVisibility = .detailOnly [iPhone]
     └─ EditorContainerView → SplitEditorView → MarkdownEditorView
        └─ User edits → document.isModified = true
     └─ EditorToolbar shows green commit button (when isGitHub && isModified)
        └─ CommitSheetView
           └─ Normal flow: documentService.saveGitHubDocument(id, gitHubService, message)
           └─ Conflict (409): showConflictAlert → Pull Latest | Force Push | Cancel
              └─ Pull: documentService.updateDocumentAfterPull(id, content, sha, repo, path)
              └─ Force: gitHubService.saveFile(sha: conflictSHA) → documentService.updateDocumentAfterSave(...)
        └─ NotificationCenter.post(.fileTreeNeedsRefresh)
```

### Data Flow: StoredRepository ↔ GitHubRepository

`StoredRepository` is the persisted model (UserDefaults) with custom metadata (displayName, iconName, iconColor, sortOrder). `GitHubRepository` is the API model decoded from GitHub JSON. Conversion is done via `StoredRepository.toGitHubRepository()` which reconstructs a `GitHubRepository` from the stored fields.

## File Structure

```
/Users/rutgervanbostelen/Developer/text-editor/
├── project.yml                              # xcodegen config — TWO targets (iOS + macOS), TWO test targets
├── docs/
│   └── AI-CONTEXT.md                        # This file
├── artwork/                                 # Logo variants (SVG, PNG, multiple sizes)
├── TextEditor/
│   ├── App/
│   │   ├── TextEditorApp.swift              # @main, creates all 6 services, injects via .environment()
│   │   │                                    # macOS: CommandGroup (New/Open/Close/Save), Format menu,
│   │   │                                    # View menu (Toggle Preview, Find, Quick Open, Keyboard Shortcuts)
│   │   └── ContentView.swift                # NavigationSplitView root, fileImporter, auth sheet,
│   │                                        # drag & drop file opening (.onDrop)
│   ├── Models/
│   │   ├── Document.swift                   # Document + DocumentSource enum (.local/.gitHub/.untitled)
│   │   │                                    # Properties: isGitHub, isLocal, displayName
│   │   ├── GitHubRepository.swift           # API model with explicit CodingKeys (snake_case)
│   │   ├── GitHubFile.swift                 # File tree model — isTextFile, isMarkdown, iconName
│   │   ├── GitHubAuthModels.swift           # DeviceCodeResponse, AccessTokenResponse, GitHubUser,
│   │   │                                    # GitHubBranch (name, isProtected),
│   │   │                                    # GitHubCommit (sha, commit.message, commit.author, author),
│   │   │                                    # AuthMethod, GitHubAuthError, GitHubAPIError
│   │   │                                    # GitHubAPIError cases: .unauthorized, .notFound,
│   │   │                                    # .conflict(currentSHA:), .rateLimited(resetDate:),
│   │   │                                    # .serverError(Int), .networkError(String), .decodingError(String)
│   │   ├── EditorSettings.swift             # @Observable preferences, AppearanceMode, PlatformFont,
│   │   │                                    # + autoSaveEnabled @AppStorage
│   │   └── StoredRepository.swift           # Persisted repo metadata with Color(hex:) extension,
│   │                                        # + toGitHubRepository() helper method
│   ├── Services/
│   │   ├── KeychainHelper.swift             # Keychain CRUD (service: com.rvb071.texteditor)
│   │   ├── GitHubAuthService.swift          # Auth + repo CRUD, Device Flow, PAT, session restore
│   │   ├── GitHubService.swift              # REST API: getFileTree, getFileContent, saveFile,
│   │   │                                    # + listBranches, createFile, deleteFile, getCommitHistory
│   │   │                                    # + rateLimitRemaining/rateLimitResetDate tracking
│   │   │                                    # + conflict detection (409 → re-fetch SHA → throw .conflict)
│   │   ├── DocumentService.swift            # Open/close/save documents, tab management, bindings,
│   │   │                                    # + RecentFile model, recent files tracking (max 10, UserDefaults),
│   │   │                                    # + auto-save (2s debounce, local files only),
│   │   │                                    # + updateDocumentAfterPull/updateDocumentAfterSave helpers,
│   │   │                                    # + clearRecentFiles(), showSuccess() with 3s auto-dismiss
│   │   ├── MarkdownService.swift            # highlightForEditor + renderForPreview
│   │   └── NetworkMonitor.swift             # NEW — NWPathMonitor wrapper, isConnected, connectionType
│   │                                        # (.wifi/.cellular/.wired/.unknown), start()/stop()
│   ├── Views/
│   │   ├── Sidebar/
│   │   │   ├── SidebarView.swift            # Repo list, file tree, local files,
│   │   │   │                                # + branch selector, new file sheet, commit history sheet,
│   │   │   │                                # + skeleton loading, search filter, .fileTreeNeedsRefresh listener
│   │   │   ├── StoredRepoRow                # (inline in SidebarView.swift) — repo list row
│   │   │   ├── LocalFilesSection.swift      # "Open File..." button + open local docs list
│   │   │   ├── FileTreeView.swift           # Recursive DisclosureGroup file tree,
│   │   │   │                                # + context menus (Copy Path, View History),
│   │   │   │                                # + repo/branch parameters passed through
│   │   │   ├── RepoPickerView.swift         # Sheet to add/remove repos from GitHub account
│   │   │   └── RepoCustomizeView.swift      # Sheet to set display name, icon, color
│   │   ├── Editor/
│   │   │   ├── EditorContainerView.swift    # Tabs + editor/welcome + loading overlay + alerts,
│   │   │   │                                # + breadcrumb bar, offline indicator, export sheet
│   │   │   ├── DocumentTabsView.swift       # Horizontal scrolling glass-effect tabs,
│   │   │   │                                # + unsaved changes alert (Save/Discard/Cancel) on close
│   │   │   ├── SplitEditorView.swift        # Editor + preview split (platform-adaptive)
│   │   │   ├── MarkdownEditorView.swift     # TextEditor(text:) with plain String binding,
│   │   │   │                                # + .findNavigator (isPresented toggled via .toggleFind notification)
│   │   │   └── EditorToolbar.swift          # Floating glass toolbar (format buttons + commit),
│   │   │                                    # + word count display, Find button (⌘F via notification)
│   │   ├── Preview/
│   │   │   └── MarkdownPreviewView.swift    # Rendered AttributedString preview with debounce
│   │   ├── Auth/
│   │   │   └── GitHubAuthView.swift         # Device Flow + PAT authentication sheet
│   │   ├── Components/
│   │   │   ├── CommitSheetView.swift        # Commit message form + push,
│   │   │   │                                # + conflict resolution (Pull Latest / Force Push / Cancel),
│   │   │   │                                # + DiffView preview of changes
│   │   │   ├── WelcomeView.swift            # Empty state with New/Open buttons,
│   │   │   │                                # + recent files list, keyboard shortcut hints, clear recent
│   │   │   ├── BranchSelectorView.swift     # NEW — Menu-based branch picker, shows lock icon for protected
│   │   │   ├── DiffView.swift               # NEW — Line-by-line diff with +/- prefix, color-coded
│   │   │   ├── NewFileSheet.swift           # NEW — Create file in repo (name + optional content)
│   │   │   ├── CommitHistoryView.swift      # NEW — List of commits with author, date, SHA (last 30)
│   │   │   ├── KeyboardShortcutsView.swift  # NEW — Reference sheet: File, Format, View shortcuts
│   │   │   ├── SkeletonView.swift           # NEW — Animated loading placeholder (configurable line count)
│   │   │   ├── ExportView.swift             # NEW — Copy as HTML / Export as HTML file + HTMLDocument FileDocument
│   │   │   ├── QuickOpenView.swift          # NEW — ⌘P fuzzy search across open docs + repo file tree
│   │   │   ├── OfflineIndicatorView.swift   # NEW — Red capsule banner when offline (NetworkMonitor)
│   │   │   └── RateLimitView.swift          # NEW — Color-coded API call counter (green/yellow/red)
│   │   └── Settings/
│   │       ├── SettingsView.swift           # Theme, font, preview toggles, + auto-save toggle
│   │       └── GitHubSettingsView.swift     # Connected user info + sign out
│   ├── Utilities/
│   │   ├── AttributedStringBuilder.swift    # EditorHighlightVisitor + PreviewRenderVisitor,
│   │   │                                    # + GFM visitors: Markdown.Table, Strikethrough,
│   │   │                                    # + ListItem checkbox rendering, improved image handling
│   │   ├── MarkdownFormat.swift             # Format enum with toolbar actions,
│   │   │                                    # + strikethrough, taskList, codeBlock, horizontalRule cases
│   │   ├── NotificationNames.swift          # .fileTreeNeedsRefresh, .showCommitSheet,
│   │   │                                    # + .toggleFind, .showQuickOpen, .showCommitHistory
│   │   └── NetworkRetry.swift              # NEW — Generic exponential-backoff retry (maxAttempts, delay)
│   └── Resources/
│       └── Assets.xcassets/
│           └── AppIcon.appiconset/          # Custom paper+pencil on liquid glass gradient
├── TextEditorTests/
│   └── TextEditorTests.swift                # Swift Testing (@Test), covers:
│                                            # MarkdownFormat (icons, toolbar, insertion for all cases),
│                                            # Document (defaults, source equality, displayName),
│                                            # DocumentService (create, close, forceClose, tabs, unsaved, recent),
│                                            # StoredRepository (init from GitHubRepo, toGitHubRepository()),
│                                            # EditorSettings (defaults incl. autoSaveEnabled, appearance),
│                                            # Color hex parsing, GitHubFile type detection
└── TextEditor.xcodeproj/                    # Generated by xcodegen — DO NOT edit manually
```

## GitHub API Details

### Authentication
- **Primary**: OAuth Device Flow (no client_secret needed) — `clientId` is user-configurable via onboarding and settings (stored in `@AppStorage`)
- **Fallback**: Personal Access Token (PAT) paste
- **Storage**: Token in Keychain (`github.authToken`), method in Keychain (`github.authMethod`)
- **Scope**: `repo` (full repository access)

### API Endpoints Used
| Operation | Method | Endpoint |
|---|---|---|
| List repos | GET | `/user/repos?per_page=100&sort=updated&type=all` |
| List branches | GET | `/repos/{owner}/{repo}/branches?per_page=100` |
| File tree | GET | `/repos/{owner}/{repo}/git/trees/{branch}?recursive=1` |
| Read file | GET | `/repos/{owner}/{repo}/contents/{path}?ref={branch}` |
| Write file | PUT | `/repos/{owner}/{repo}/contents/{path}` |
| Create file | PUT | `/repos/{owner}/{repo}/contents/{path}` (no `sha` field) |
| Delete file | DELETE | `/repos/{owner}/{repo}/contents/{path}` (with `sha` + `branch`) |
| Commit history | GET | `/repos/{owner}/{repo}/commits?per_page=30&path={path}&sha={branch}` |

### Important API Quirks
- **Base64 content** from GitHub has embedded `\n` characters — must strip before `Data(base64Encoded:)`
- **`GitHubRepository`** uses explicit `CodingKeys` mapping snake_case, so both plain `JSONDecoder()` and `.convertFromSnakeCase` work correctly
- **`GitHubService`** uses a shared `JSONDecoder.github` with `.convertFromSnakeCase` for internal response models
- **Rate limiting**: tracked via `X-RateLimit-Remaining` and `X-RateLimit-Reset` headers, exposed as `rateLimitRemaining` and `rateLimitResetDate` on `GitHubService`
- **Conflict detection**: `saveFile` catches HTTP 409, re-fetches current SHA via `getFileContent`, throws `.conflict(currentSHA:)` for UI-driven resolution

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
| BranchSelector | `.menuStyle(.borderlessButton)` | Default menu style |
| Quick Open | ⌘P via CommandGroup | Button in sidebar |
| Clipboard | `NSPasteboard.general` | `UIPasteboard.general` |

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
| `.fileTreeNeedsRefresh` | `CommitSheetView`, `NewFileSheet` | `SidebarView` | Reload file tree after commit/create |
| `.showCommitSheet` | `TextEditorApp` (Cmd+S) | `SplitEditorView` | Open commit sheet on macOS |
| `.toggleFind` | `TextEditorApp` (Cmd+F) | `MarkdownEditorView` | Toggle `.findNavigator` |
| `.showQuickOpen` | `TextEditorApp` (Cmd+P) | `EditorContainerView` | Open Quick Open sheet |
| `.showCommitHistory` | *Reserved* | *Reserved* | Show commit history |

## Build Commands

```bash
# Regenerate Xcode project (MUST run after adding/removing files)
cd /Users/rutgervanbostelen/Developer/text-editor
/opt/homebrew/bin/xcodegen generate

# Build macOS
xcodebuild build -project TextEditor.xcodeproj -scheme TextEditor-macOS \
  -configuration Debug -destination "platform=macOS"

# Build iOS (skip signing for CI)
xcodebuild build -project TextEditor.xcodeproj -scheme TextEditor-iOS \
  -configuration Debug -destination "generic/platform=iOS" \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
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

### 10. `Markdown.Table` vs `SwiftUI.Table` ambiguity
When using `swift-markdown` GFM table visitor in a file that imports SwiftUI, always qualify as `Markdown.Table` to avoid collision with `SwiftUI.Table`.

### 11. `private(set)` on `@Observable` arrays — external views cannot mutate
`DocumentService.openDocuments` is `private(set)`. Views that need to update document state after pull/save MUST use the dedicated helper methods (`updateDocumentAfterPull`, `updateDocumentAfterSave`) instead of directly indexing into the array.

### 12. `BranchSelectorView` uses `.menuStyle(.borderlessButton)` — macOS only
This modifier is macOS-specific. On iOS the default menu style is used. If you add platform-specific menu styles, wrap in `#if os(macOS)`.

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
    var isGitHub: Bool           // Computed
    var isLocal: Bool            // Computed
    var displayName: String      // Computed — title or "Untitled"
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
    var color: Color             // Computed from iconColor
    func toGitHubRepository() -> GitHubRepository  // Reconstructs API model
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
    var iconName: String         // Computed SF Symbol for file type
}
```

### GitHubBranch
```swift
struct GitHubBranch: Codable, Identifiable, Sendable {
    let name: String
    var id: String { name }
    let isProtected: Bool        // CodingKey: "protected"
}
```

### GitHubCommit
```swift
struct GitHubCommit: Codable, Identifiable, Sendable {
    let sha: String
    let commit: CommitDetail     // .message, .author (.name, .date)
    let author: CommitAuthor?    // .login, .avatarUrl (nullable for bot commits)
    var id: String { sha }
}
```

### RecentFile
```swift
struct RecentFile: Codable, Identifiable, Equatable {
    let id: UUID
    let title: String
    let path: String
    let source: RecentFileSource // .local | .gitHub
    let accessedAt: Date
}
```

### GitHubAPIError
```swift
enum GitHubAPIError: LocalizedError, Sendable {
    case unauthorized
    case notFound
    case conflict(currentSHA: String?)   // HTTP 409 — file modified on remote
    case rateLimited(resetDate: Date?)
    case serverError(Int)
    case networkError(String)
    case decodingError(String)
}
```

## Service Quick Reference

### DocumentService
- `openDocuments: [Document]` — all open tabs (`private(set)` — use helpers for external mutation)
- `activeDocumentId: UUID?` — currently focused tab
- `activeDocument: Document?` — computed get/set for the active doc
- `openGitHubFile(repo:file:gitHubService:)` — fetches content, creates Document, activates
- `saveGitHubDocument(id:gitHubService:message:)` — commits & pushes, updates SHA
- `updateDocumentAfterPull(id:content:sha:repo:path:)` — updates doc after conflict pull
- `updateDocumentAfterSave(id:sha:repo:path:)` — updates doc after force push
- `binding(for: UUID) -> Binding<Document>` — two-way binding for editor views
- `updateContent(id:content:autoSaveEnabled:)` — marks modified, schedules auto-save if local
- `isLoadingFile` / `loadingFileName` — loading overlay state
- `errorMessage` / `successMessage` — alert/banner state (successMessage auto-dismisses after 3s)
- `recentFiles: [RecentFile]` — last 10 opened files, persisted in UserDefaults
- `clearRecentFiles()` — empties recent files list
- `hasUnsavedChanges: Bool` — true if any open doc is modified

### GitHubService
- `getFileTree(repo:branch:) -> [GitHubFile]` — recursive tree via Git Trees API (branch param optional, defaults to repo.defaultBranch)
- `getFileContent(repo:path:ref:) -> (content: String, sha: String)` — via Contents API (ref param optional)
- `saveFile(repo:path:content:sha:message:) -> String` — PUT Contents API, returns new SHA, handles 409 conflict
- `listBranches(repo:) -> [GitHubBranch]` — list all branches (up to 100)
- `createFile(repo:path:content:message:branch:) -> String` — create new file, returns SHA
- `deleteFile(repo:path:sha:message:branch:)` — delete file from repo
- `getCommitHistory(repo:path:branch:) -> [GitHubCommit]` — last 30 commits (filterable by path/branch)
- `rateLimitRemaining: Int?` — remaining API calls
- `rateLimitResetDate: Date?` — when rate limit resets
- Internal tree building: `GitTreeEntry` → `GitHubFileNode` (dict tree) → `[GitHubFile]` (sorted: dirs first, then alpha)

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

### NetworkMonitor
- `isConnected: Bool` — current connectivity state
- `connectionType: ConnectionType` — `.wifi`, `.cellular`, `.wired`, `.unknown`
- `start()` — begins monitoring (call in `.task {}` on app launch)
- `stop()` — cancels monitor

### NetworkRetry
- `NetworkRetry.withRetry(maxAttempts:delay:operation:)` — generic async retry with exponential backoff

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
| `autoSaveEnabled` | Bool | true |

## macOS Keyboard Shortcuts
| Shortcut | Action |
|---|---|
| ⌘N | New File |
| ⌘O | Open File |
| ⌘S | Save (local) / Commit Sheet (GitHub) |
| ⌘W | Close Tab |
| ⌘B | Bold |
| ⌘I | Italic |
| ⌘K | Link |
| ⌘⇧K | Code |
| ⌘⇧H | Heading |
| ⌘⇧L | List |
| ⌘⇧. | Quote |
| ⌘⇧P | Toggle Preview |
| ⌘F | Find |
| ⌘P | Quick Open |
| ⌘⇧/ | Keyboard Shortcuts |

## Checklist Before Making Changes

1. After adding/removing/renaming files → run `xcodegen generate`
2. After code changes → build BOTH targets (macOS + iOS) to verify
3. All `@Observable` classes → must be `@MainActor`
4. Never use `as any`, `@ts-ignore`, `@ts-expect-error` equivalents
5. Never suppress concurrency warnings — fix them properly
6. Glass effects only on navigation UI, never on content
7. Test file-opening flow end-to-end after any change to sidebar, document service, or GitHub service
8. When mutating `DocumentService.openDocuments` from views → use the dedicated helper methods, not direct array access
9. When adding GFM types in `AttributedStringBuilder` → qualify with `Markdown.` prefix to avoid SwiftUI collisions
10. Always pass `branch` parameter through to `GitHubService` methods that accept it
