//
//  AppNotification.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import Foundation
import FirebaseFirestore

struct AppNotification: Identifiable, Equatable {

    let id: String
    var title: String
    var message: String
    var icon: String
    var time: Date
    var isRead: Bool

    init(
        id: String = UUID().uuidString,
        title: String,
        message: String,
        icon: String,
        time: Date = .now,
        isRead: Bool = false
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.icon = icon
        self.time = time
        self.isRead = isRead
    }

    var document: [String: Any] {
        [
            "title": title,
            "message": message,
            "icon": icon,
            "createdAt": Timestamp(date: time),
            "isRead": isRead
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard
            let title = document["title"] as? String,
            let message = document["message"] as? String,
            let icon = document["icon"] as? String
        else {
            return nil
        }

        self.id = id
        self.title = title
        self.message = message
        self.icon = icon
        self.isRead = document["isRead"] as? Bool ?? false

        if let timestamp = document["createdAt"] as? Timestamp {
            self.time = timestamp.dateValue()
        } else {
            self.time = .now
        }
    }
}
