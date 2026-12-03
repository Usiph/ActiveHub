//
//  UserRole.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation

// The three kinds of account. The role decides which tab bar the user sees after login.
enum UserRole: String, CaseIterable, Identifiable {
    case member
    case coach
    case admin

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized
    }
}
