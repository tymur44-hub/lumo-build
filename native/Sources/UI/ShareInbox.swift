import Foundation

extension AppModel {
    func publishShareDirectory() {
        guard let session = API.shared.session, !ExtraStore.shared.hasLock, myBan == nil,
              me?.id == session.userId else {
            ShareDirectory.clear()
            return
        }
        let owner = session.userId
        var recipients = chats.filter { $0.canPost && (!$0.isPrivate || peerBlockText($0.peerId) == nil) }.map { chat in
            let saved = chat.isPrivate && chat.peerId == owner
            let secure = chat.isPrivate && !chat.peerBot
            let key = secure ? E2E.shared.shareKey(chat.id, peer: chat.peerId ?? owner, owner: owner) : nil
            return ShareRecipient(id: chat.id, name: saved ? "Избранное" : chat.displayName,
                                  avatar: saved ? nil : chat.displayAvatar, saved: saved, encrypted: secure, key: key)
        }
        if let index = recipients.firstIndex(where: { $0.saved }) {
            let saved = recipients.remove(at: index)
            recipients.insert(saved, at: 0)
        } else {
            let key = E2E.shared.shareKey("saved", peer: owner, owner: owner)
            recipients.insert(ShareRecipient(id: "saved", name: "Избранное", avatar: nil,
                                             saved: true, encrypted: true, key: key), at: 0)
        }
        ShareDirectory(owner: owner, account: me?.name ?? "", avatar: me?.avatarURL,
                       token: session.accessToken, expires: session.expiresAt, endpoint: Config.supabaseURL,
                       apiKey: Config.anonKey, bucket: Config.bucket, chats: recipients).save()
    }
}
