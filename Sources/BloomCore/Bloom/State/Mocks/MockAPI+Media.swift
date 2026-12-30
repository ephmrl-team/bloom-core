//
//  MockAPI+Media.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    public extension MockAPI {
        func uploadMedia(_ input: MediaUploadInput) async throws -> MediaAttachment {
            try failIfNeeded()
            guard !input.path.isEmpty else { throw BloomAPIError.missingPayload }

            let id = featureState.nextMediaID
            featureState.nextMediaID += 1
            let attachment = makeAttachment(id: id, input: input)
            for step in 1 ... 10 {
                try await Task.sleep(for: .milliseconds(90))
                onMediaProgress?(MediaProgressEvent(
                    type: MediaProgressEvent.uploadType,
                    fileID: attachment.id,
                    received: Int64(step * 10),
                    total: 100
                ))
            }
            featureState.mediaFiles[id] = MediaFile(
                id: id,
                key: nil,
                fileUrl: attachment.fileUrl,
                size: 0,
                meta: nil,
                attachment: attachment,
                createdAt: .now,
                confirmedAt: .now
            )
            return attachment
        }

        private func makeAttachment(id: Int64, input: MediaUploadInput) -> MediaAttachment {
            MediaAttachment(
                id: "media-\(id)",
                kind: input.kind ?? "file",
                name: input.name ?? URL(fileURLWithPath: input.path).lastPathComponent,
                mimeType: input.mimeType ?? "application/octet-stream",
                size: 0,
                width: input.width,
                height: input.height,
                durationMs: input.durationMs,
                thumbhash: input.thumbhash,
                waveform: input.waveform,
                fileUrl: "mock://media/\(id)",
                encryptedSize: 0,
                chunkSize: 1 << 20
            )
        }

        func downloadMedia(
            _ attachment: MediaAttachment,
            destinationPath: String
        ) async throws -> MediaDownloadResult {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            let path = destinationPath.isEmpty
                ? NSTemporaryDirectory() + "mock-\(attachment.id)-\(attachment.name)"
                : destinationPath
            return MediaDownloadResult(path: path, size: attachment.size, cached: false)
        }

        func deleteMediaFile(uploadID: Int64) async throws {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            featureState.mediaFiles.removeValue(forKey: uploadID)
        }

        func deleteMediaAttachment(_ attachment: MediaAttachment) async throws {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            featureState.mediaFiles = featureState.mediaFiles
                .filter { $0.value.attachment?.fileUrl != attachment.fileUrl }
        }

        func getMediaQuota() async throws -> MediaQuota {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            return MediaQuota(
                total: MediaQuota.Period(limit: 1 << 30, used: 0, reserved: 0, remaining: 1 << 30),
                pending: 0,
                maxFileSize: 25 << 20,
                maxBlobSize: (25 << 20) + (64 << 10),
                maxPending: 10
            )
        }

        func listMediaFiles(limit: Int, beforeID: Int64) async throws -> MediaFileList {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            let filtered = featureState.mediaFiles.values
                .filter { beforeID == 0 || $0.id < beforeID }
                .sorted { $0.id > $1.id }
            let items = Array(filtered.prefix(max(0, limit)))
            let hasMore = filtered.count > items.count
            return MediaFileList(
                items: items,
                nextCursor: hasMore ? items.last?.id : nil,
                hasMore: hasMore
            )
        }
    }
#endif
