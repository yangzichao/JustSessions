# Project files

[Back to requirements](../README.md)

The **Files** panel, at the window's right, lists a project's folders and previews its files beside the terminal, on this Mac or an SSH host, as Claude Code's and Codex's desktop apps show files beside the conversation. It reads files only; editing stays in the CLIs and the editors **Open in** starts.

## Browsing

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| FIL-01 | The **Files** panel shows the folders and files of one project: the project of the tab the window shows, or, with no tab selected, of the session it previews. There is no project picker. Changing to another project closes the open file. Each window remembers the project it showed last. | Files panel, 30 November 2026: the first version was a sidebar view that replaced the session list and covered the terminal | `ProjectFilesPanelModelTests`, `ProjectFilesFollowingTests`, manual |
| FIL-02 | Folders come first, then files, each in Finder's order. Hidden files show, except `.git` and `.DS_Store`; a link to a folder lists as a folder. A folder is listed each time it is expanded, one level at a time, and a collapsed folder keeps the folders expanded inside it. A folder that can't be listed says why when you point at its row; a project folder that can't be listed says why, with **Try again**. | Files panel, 30 November 2026 | `ProjectFileTreeTests`, `ThisMacProjectFilesTests`, `RemoteProjectFolderListingTests`, `ProjectFileBrowserTests` |
| FIL-03 | Folders are listed only while the Files panel shows, so launching or following a project contacts no SSH host. An SSH host's folder is listed with one POSIX `sh` command through the host's shared connection, whatever its login shell. On this Mac the listed folders follow changes on disk (FSEvents); on an SSH host, the refresh button beside the project lists the shown folders again. | Files panel, 30 November 2026 | `ProjectFileBrowserTests`, `ProjectFilesFollowingTests`, `FolderChangeWatcherTests`, `RemoteProjectFolderListingTests` |
| FIL-04 | A project on a disconnected SSH host (SSH-101) lists nothing and says to connect, with a **Connect** button. Connecting lists it. | Files panel, 30 November 2026 | `ProjectFileBrowserTests`, `ProjectFilesFollowingTests` |
| FIL-05 | The search field at the top of the panel finds files by part of their name, ignoring case, anywhere in the project except inside `.git` and `node_modules`. It lists the first 200 matches by path and says when there are more. On an SSH host it runs one `find`. | Files panel, 30 November 2026 | `ProjectFileNameSearchTests` |
| FIL-06 | The button at the window's top right and **View → Show Files** show and hide the panel; each window remembers whether it shows. The panel's left edge drags between 260 and 760 points, leaving the terminal at least 360, and its width is kept for every window. While the panel is hidden, the tab bar leaves room for the button. | Files panel, 30 November 2026 | `ResizableFilesPanelLayoutTests`, `ColumnResizeDirectionTests`, `TabBarTrailingClearanceTests`, manual |

## Preview

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| FIL-20 | Clicking a file previews it in the panel, below the file list, never as a tab (DNR-01); the terminal or the session's preview stays in view. The line between the list and the preview drags, and its place is remembered. **×** in the preview's header closes it. | Files panel, 30 November 2026 | `ProjectFilesPanelModelTests`, `FilesPanelSplitTests`, manual |
| FIL-21 | Markdown renders as the conversation reader renders a reply (RDR-04), at the reader's text size and width. Other text shows as it is, monospaced and selectable, with Find. Images, PDFs, rich text, and binary files (a zero byte among the first 8,000) show through Quick Look. | Files panel, 30 November 2026 | `ProjectFilePreviewKindTests`, `ProjectFilePreviewLoaderTests` |
| FIL-22 | Text and Markdown show their first 1 MB and say when the file is longer. An SSH host's file for Quick Look is copied to a temporary folder when it is 20 MB or less and removed when the preview moves on; a larger one says it is too large. | Files panel, 30 November 2026 | `ProjectFilePreviewLoaderTests`, `ProjectFilePreviewModelTests`, `RemoteProjectFileReadingTests` |
| FIL-23 | A file on this Mac reads again when it changes on disk, so a document a CLI writes stays current. **Reload** in the preview's header reads any file again. | Files panel, 30 November 2026 | `ProjectFilePreviewModelTests` |
| FIL-24 | A file's or folder's right-click menu, and the preview's **⋯** menu, offer **Copy path** (`host:/path` on an SSH host, the form `scp` takes) and **Copy relative path**; on this Mac also **Open**, **Open in** an installed editor, and **Reveal in Finder**. | Files panel, 30 November 2026 | `ProjectFilePathTests`, manual |
