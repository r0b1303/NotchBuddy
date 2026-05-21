import Foundation

/// Watches a path for file-system changes using `DispatchSourceFileSystemObject`.
/// When the watched node is atomically replaced (write-then-rename), the
/// descriptor is automatically re-opened.
///
/// `onChange` is invoked on the main queue.
final class FileWatcher {
    private var source: DispatchSourceFileSystemObject?
    private var fd: Int32 = -1
    private let path: String
    private let onChange: () -> Void

    init(path: String, onChange: @escaping () -> Void) {
        self.path = path
        self.onChange = onChange
    }

    func start() {
        attach()
    }

    func stop() {
        source?.cancel()
        source = nil
        fd = -1
    }

    deinit {
        source?.cancel()
    }

    private func attach() {
        // Drop any existing source first so we don't leak the descriptor.
        if source != nil {
            source?.cancel()
            source = nil
            fd = -1
        }

        let descriptor = open(path, O_EVTONLY)
        guard descriptor != -1 else {
            Logger.warn("FileWatcher: cannot open \(path) (errno \(errno))")
            return
        }
        self.fd = descriptor

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .extend, .rename, .delete, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            self?.onChange()
            // The watched node may have been replaced atomically — the fd now
            // points to a deleted inode, so re-attach to the path.
            self?.attach()
        }
        source.setCancelHandler {
            close(descriptor)
        }
        source.resume()
        self.source = source
    }
}
