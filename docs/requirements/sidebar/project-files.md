# Project files

[Back to requirements](../README.md)

The sidebar's **Files** view lists a project's folders and previews its files, on this Mac or an SSH host. It reads files only; editing stays in the CLIs and the editors **Open in** starts.

## Browsing

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| FIL-01 | **Files**, the sidebar's third view (SBL-06), shows one project's folders and files. The menu at its top lists the sidebar's projects under their hosts. The view follows the project of the tab the window shows and of the session it previews; each window remembers the project it showed last. | Files view, 30 November 2026 | `SidebarContentPanelsTests`, manual |
| FIL-02 | Folders come first, then files, each in Finder's order. Hidden files show, except `.git` and `.DS_Store`; a link to a folder lists as a folder. A folder is listed each time it is expanded, one level at a time, and a collapsed folder keeps the folders expanded inside it. A folder that can't be listed says why when you point at its row; a project folder that can't be listed says why, with **Try again**. | Files view, 30 November 2026 | `ProjectFileTreeTests`, `ThisMacProjectFilesTests`, `RemoteProjectFolderListingTests`, `ProjectFileBrowserTests` |
| FIL-03 | Folders are listed only while the Files view shows, so launching or following a project contacts no SSH host. An SSH host's folder is listed with one POSIX `sh` command through the host's shared connection, whatever its login shell. On this Mac the listed folders follow changes on disk (FSEvents); on an SSH host, the refresh button beside the project lists the shown folders again. | Files view, 30 November 2026 | `ProjectFileBrowserTests`, `FolderChangeWatcherTests`, `RemoteProjectFolderListingTests` |
| FIL-04 | A project on a disconnected SSH host (SSH-101) lists nothing and says to connect, with a **Connect** button. Connecting lists it. | Files view, 30 November 2026 | `ProjectFileBrowserTests` |
| FIL-05 | In the Files view, the sidebar's search finds files by part of their name, ignoring case, anywhere in the project except inside `.git` and `node_modules`. It lists the first 200 matches by path and says when there are more. On an SSH host it runs one `find`. | Files view, 30 November 2026 | `ProjectFileNameSearchTests` |

## Preview

| ID | Requirement | Origin | Related tests |
| --- | --- | --- | --- |
| FIL-20 | Clicking a file previews it in the detail area, in place of a session's preview, never as a tab (DNR-01). Selecting a tab covers it until no tab is selected; selecting a session in the sidebar ends it. | Files view, 30 November 2026 | Manual |
| FIL-21 | Markdown renders as the conversation reader renders a reply (RDR-04), at the reader's text size and width. Other text shows as it is, monospaced and selectable, with Find. Images, PDFs, rich text, and binary files (a zero byte among the first 8,000) show through Quick Look. | Files view, 30 November 2026 | `ProjectFilePreviewKindTests`, `ProjectFilePreviewLoaderTests` |
| FIL-22 | Text and Markdown show their first 1 MB and say when the file is longer. An SSH host's file for Quick Look is copied to a temporary folder when it is 20 MB or less and removed when the preview moves on; a larger one says it is too large. | Files view, 30 November 2026 | `ProjectFilePreviewLoaderTests`, `ProjectFilePreviewModelTests`, `RemoteProjectFileReadingTests` |
| FIL-23 | A file on this Mac reads again when it changes on disk, so a document a CLI writes stays current. **Reload** in the preview's header reads any file again. | Files view, 30 November 2026 | `ProjectFilePreviewModelTests` |
| FIL-24 | A file's or folder's right-click menu, and the preview's **⋯** menu, offer **Copy path** (`host:/path` on an SSH host, the form `scp` takes) and **Copy relative path**; on this Mac also **Open**, **Open in** an installed editor, and **Reveal in Finder**. | Files view, 30 November 2026 | `ProjectFilePathTests`, manual |
