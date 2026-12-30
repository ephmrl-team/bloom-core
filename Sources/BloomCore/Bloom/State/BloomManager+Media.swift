import Foundation
import OSLog

@MainActor
public extension BloomManager {
    func uploadMedia(_ input: MediaUploadInput, progressID: String? = nil) async -> MediaAttachment? {
        if let progressID {
            pendingUploadProgressIDs.append(progressID)
            mediaUploadProgress[progressID] = 0
        }
        defer {
            if let progressID {
                pendingUploadProgressIDs.removeAll { $0 == progressID }
                uploadFileProgressID = uploadFileProgressID.filter { $0.value != progressID }
                mediaUploadProgress.removeValue(forKey: progressID)
            }
        }
        do {
            return try await backend.uploadMedia(input)
        } catch {
            Logger.bloom.error("media upload failed: \(error, privacy: .private)")
            return nil
        }
    }

    func downloadMedia(
        _ attachment: MediaAttachment,
        destinationPath: String = ""
    ) async -> MediaDownloadResult? {
        do {
            return try await backend.downloadMedia(attachment, destinationPath: destinationPath)
        } catch {
            Logger.bloom.error("media download failed: \(error, privacy: .private)")
            return nil
        }
    }

    @discardableResult
    func deleteMediaFile(uploadID: Int64) async -> Bool {
        do {
            try await backend.deleteMediaFile(uploadID: uploadID)
            return true
        } catch {
            Logger.bloom.error("media file delete failed: \(error, privacy: .private)")
            return false
        }
    }

    @discardableResult
    func deleteMediaAttachment(_ attachment: MediaAttachment) async -> Bool {
        do {
            try await backend.deleteMediaAttachment(attachment)
            return true
        } catch {
            Logger.bloom.error("media attachment delete failed: \(error, privacy: .private)")
            return false
        }
    }

    func mediaQuota() async -> MediaQuota? {
        do {
            return try await backend.getMediaQuota()
        } catch {
            Logger.bloom.error("media quota load failed: \(error, privacy: .private)")
            return nil
        }
    }

    func mediaFiles(limit: Int = 50, beforeID: Int64 = 0) async -> MediaFileList? {
        do {
            return try await backend.listMediaFiles(limit: limit, beforeID: beforeID)
        } catch {
            Logger.bloom.error("media files load failed: \(error, privacy: .private)")
            return nil
        }
    }
}
