//
//  MockAPI+Features.swift
//  Bloom
//

#if DEBUG
    import Foundation

    @MainActor
    public extension MockAPI {
        func failIfNeeded() throws {
            if scenario == .error {
                throw BloomAPIError.unavailable
            }
        }

        func rotateRecoveryKey() async throws -> String {
            try await Task.sleep(for: latency)
            try failIfNeeded()
            let next = phrase == MockData.mnemonic ? MockData.alternateMnemonic : MockData.mnemonic
            setRecoveryPhrase(next)
            return next
        }

        func setRecoveryPhrase(_ value: String?) {
            recoveryKey = value
            phrase = value ?? MockData.mnemonic
        }

        func sendMessageWithAttachments(
            _ request: AttachmentMessageRequest
        ) async throws -> DecryptedMessageWithReply {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()

            var stored = messages(for: request.chatID)
            let replyTo = stored.first { $0.message.id == request.replyToID }?.message
            let threadRootID = replyTo.map { $0.threadRootId ?? $0.id }
            let message = DecryptedMessageWithReply(
                message: DecryptedMessage(
                    id: (stored.last?.id ?? 0) + 1,
                    clientMessageId: request.clientMessageID,
                    threadRootId: threadRootID,
                    content: request.content,
                    authorId: me.id,
                    timestamp: Int64(Date().timeIntervalSince1970 * 1000),
                    createdAt: .now,
                    attachments: request.attachments
                ),
                replyTo: replyTo
            )
            stored.append(message)
            messagesByChat[request.chatID] = stored
            featureState.drafts.removeValue(forKey: request.chatID)
            featureState.unsent[request.chatID]?.removeAll {
                $0.clientMessageId == request.clientMessageID
            }
            return message
        }

        func deleteMessage(messageID: Int, forEveryone: Bool) async throws -> MessageDeletedEvent {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()

            var chatID = 0
            for key in messagesByChat.keys where messagesByChat[key]?.contains(where: { $0.id == messageID }) == true {
                chatID = key
                messagesByChat[key]?.removeAll { $0.id == messageID }
                break
            }
            let event = MessageDeletedEvent(
                chatId: chatID,
                messageIds: [messageID],
                forEveryone: forEveryone
            )
            if chatID != 0 {
                onMessagesDeleted?(event)
            }
            return event
        }

        func deleteChat(chatID: Int, forEveryone: Bool) async throws -> ChatDeletedEvent {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()

            chatState.deletedChatIDs.insert(chatID)
            messagesByChat.removeValue(forKey: chatID)
            if let data = chatState.encodedChats() {
                onChatsUpdate?(data)
            }
            return ChatDeletedEvent(chatId: chatID, forEveryone: forEveryone)
        }

        func getDraft(chatID: Int) async throws -> Draft {
            Draft(chatId: chatID, content: featureState.drafts[chatID] ?? "")
        }

        func saveDraft(chatID: Int, content: String) async throws -> Draft {
            if content.isEmpty {
                featureState.drafts.removeValue(forKey: chatID)
                return Draft(chatId: chatID)
            }
            featureState.drafts[chatID] = content
            return Draft(chatId: chatID, content: content, updatedAt: .now)
        }

        func deleteDraft(chatID: Int) async throws {
            featureState.drafts.removeValue(forKey: chatID)
        }

        func getUnsentMessages(chatID: Int) async throws -> [UnsentMessage] {
            featureState.unsent[chatID] ?? []
        }

        func deleteUnsentMessage(id: Int64) async throws {
            for chatID in featureState.unsent.keys {
                featureState.unsent[chatID]?.removeAll { $0.id == id }
            }
        }

        func resendUnsentMessage(id: Int64) async throws -> DecryptedMessageWithReply {
            for chatID in featureState.unsent.keys {
                guard let unsent = featureState.unsent[chatID]?.first(where: { $0.id == id }) else { continue }
                return try await resend(unsent)
            }
            throw BloomAPIError.missingPayload
        }

        func resendUnsentMessages(chatID: Int) async throws -> UnsentResendResult {
            var sent: [DecryptedMessageWithReply] = []
            var failed: [UnsentResendResult.Failure] = []
            for unsent in featureState.unsent[chatID] ?? [] {
                do {
                    try sent.append(await resend(unsent))
                } catch {
                    failed.append(
                        .init(id: unsent.id, chatId: unsent.chatId, error: error.localizedDescription)
                    )
                }
            }
            return UnsentResendResult(sent: sent, failed: failed)
        }

        func uploadAvatar(data: Data, contentType: String) async throws -> User {
            try await uploadAvatar(data: data, contentType: contentType, thumbhash: nil)
        }

        func uploadAvatar(data: Data, contentType _: String, thumbhash: String?) async throws -> User {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            guard !data.isEmpty else { throw BloomAPIError.missingPayload }
            me.avatar = "mock://avatar/\(UUID().uuidString)"
            me.avatarThumbhash = thumbhash
            onUserUpdate?(me)
            return me
        }

        func deleteAvatar() async throws -> User {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            me.avatar = nil
            me.avatarThumbhash = nil
            onUserUpdate?(me)
            return me
        }

        func userByUsername(_ username: String) async throws -> User {
            try await Task.sleep(for: .milliseconds(150))
            try failIfNeeded()
            let name = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !name.isEmpty,
                  let user = MockData.people.first(where: { $0.username.lowercased() == name })
            else { throw BloomAPIError.missingPayload }
            return user
        }

        private func resend(_ unsent: UnsentMessage) async throws -> DecryptedMessageWithReply {
            let message: DecryptedMessageWithReply
            if unsent.attachments.isEmpty {
                message = try await sendMessage(
                    chatID: unsent.chatId,
                    content: unsent.content,
                    clientMessageID: unsent.clientMessageId,
                    replyToID: unsent.replyTo ?? -1
                )
            } else {
                message = try await sendMessageWithAttachments(
                    AttachmentMessageRequest(
                        chatID: unsent.chatId,
                        content: unsent.content,
                        attachments: unsent.attachments,
                        clientMessageID: unsent.clientMessageId,
                        replyToID: unsent.replyTo ?? -1
                    )
                )
            }
            featureState.unsent[unsent.chatId]?.removeAll { $0.id == unsent.id }
            return message
        }
    }
#endif
