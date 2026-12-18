import Foundation

/// The read-only open of `AntigravityDatabase.open` for a host's `python3`: Apple's has the same SQLite as macOS, while
/// Homebrew's and Linux's open a closed conversation read-only.
enum RemoteAntigravityReadOnlyDatabase {
    static let pythonFunction = """
        def open_read_only(path, timeout):
            import os, pathlib, sqlite3
            uri = pathlib.Path(path).absolute().as_uri()
            database = sqlite3.connect(uri + '?mode=ro', uri=True, timeout=timeout)
            try:
                database.execute('SELECT count(*) FROM sqlite_master').fetchone()
                return database
            except sqlite3.OperationalError:
                database.close()
                if os.path.exists(str(path) + '-wal'): raise
                return sqlite3.connect(uri + '?mode=ro&immutable=1', uri=True, timeout=timeout)
        """
}
