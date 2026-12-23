//
//  AppNotification.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import Foundation
import SwiftUI
import FirebaseFirestore

struct AppNotification: Identifiable {

    let id: String
    let title: String
    let message: String
    let time: Date
    let icon: String
    var isRead: Bool

    init(
        id: String = UUID().uuidString,
        title: String,
        message: String,
        time: Date = Date(),
        icon: String,
        isRead: Bool = false
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.time = time
        self.icon = icon
        self.isRead = isRead
    }

    var document: [String: Any] {
        [
            "title": title,
            "message": message,
            "time": Timestamp(date: time),
            "icon": icon,
            "isRead": isRead
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard
            let title = document["title"] as? String,
            let message = document["message"] as? String,
            let time = document["time"] as? Timestamp,
            let icon = document["icon"] as? String,
            let isRead = document["isRead"] as? Bool
        else {
            return nil
        }

        self.id = id
        self.title = title
        self.message = message
        self.time = time.dateValue()
        self.icon = icon
        self.isRead = isRead
    }
}
