//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//



import Foundation
import Observation
import FirebaseAuth

// Which screen the app should show right now. RootView reads this.
enum AppRoute: Equatable {
    case loading
    case signedOut
    case noProfile            // signed in, but no user document exists
    case suspended
    case consent              // member, step 1 of set-up
    case profileSetup         // member, step 2
    case dailyTargets         // member, step 3
    case coachApplication
    case coachPending
    case coachRejected
    case main(UserRole)       // the tab bar for the role
}

// The only place in the app that calls Firebase Authentication.
// One shared instance is created in MyApp and read by every screen with @Environment.
@Observable
class AuthViewModel {
    var firebaseUser: User?              // nil = nobody is signed in
    var appUser: AppUser?                // the user document from Firestore
    var isCheckingSession = true         // true until Firebase reports the session
    var isWorking = false                // true while sign up or delete is running, so the route does not flicker
    var wantsToEditProfile = false       // "Back" from Daily targets returns to Profile setup
    var wantsToReviewConsent = false     // "Back" from Profile setup returns to Consent
    private var handle: AuthStateDidChangeListenerHandle?

    // Which screen to show

    var route: AppRoute {
        if isCheckingSession || isWorking { return .loading }
        guard firebaseUser != nil else { return .signedOut }
        guard let user = appUser else { return .noProfile }
        if user.accountStatus == .suspended { return .suspended }

        switch user.role {
        case .admin:
            return .main(.admin)
        case .coach:
            switch user.coachStatus {
            case .approved: return .main(.coach)
            case .pending: return .coachPending
            case .rejected: return .coachRejected
            case .none: return .coachApplication
            }
        case .member:
            if !user.consentAccepted || wantsToReviewConsent { return .consent }
            if !user.profileCompleted || wantsToEditProfile { return .profileSetup }
            if !user.targetsConfirmed { return .dailyTargets }
            return .main(.member)
        }
    }

    // Session

    // Firebase calls this on launch, after sign in and after sign out
    func startListening() {
        guard handle == nil else { return }
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            Task {
                await self.loadAppUser(for: user)
                self.isCheckingSession = false
            }
        }
    }

    // Reads users/{uid} for the signed-in person.
    // The document is fetched BEFORE firebaseUser is set, and both are then set together.
    // Otherwise `route` would briefly see "signed in, no profile" and flash MissingProfileView.
    func loadAppUser(for user: User?) async {
        guard let user else {
            firebaseUser = nil
            appUser = nil
            return
        }
        let uid = user.uid
        let loaded = try? await UserService.loadUser(id: uid)

        // During sign up the listener can fire before the new document is saved.
        // Keep the copy signUp already put in memory instead of replacing it with nil.
        let keepExisting = loaded == nil && appUser?.id == uid
        if !keepExisting { appUser = loaded }
        firebaseUser = user
        // added: only members earn points
        if appUser?.role == .member && appUser?.consentAccepted == true {
            AchievementTracker.shared.start()
        }

        // Feature 10: a suspension that has reached its end date is lifted here
        if appUser?.accountStatus == .suspended,
           await MemberModerationService.liftSuspensionIfExpired(userID: uid) {
            appUser?.accountStatus = .active
        }

        // After the person confirms a new email, copy it into their user document
        if var user = appUser, let email = firebaseUser?.email, email != user.email {
            user.email = email
            try? await UserService.updateFields(id: uid, ["email": email])
            appUser = user
        }
    }

    // Sign up, log in, log out

    func signUp(email: String, password: String, role: UserRole) async throws {
        isWorking = true
        defer { isWorking = false }

        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        let user = AppUser(id: result.user.uid, email: email, name: "", role: role)
        try await UserService.saveUser(user)
        firebaseUser = result.user
        appUser = user
    }

    func signIn(email: String, password: String) async throws {
        let result = try await Auth.auth().signIn(withEmail: email, password: password)
        await loadAppUser(for: result.user)
    }

    func sendPasswordReset(email: String) async throws {
        try await Auth.auth().sendPasswordReset(withEmail: email)
    }

    func signOut() {
        try? Auth.auth().signOut()
        appUser = nil
        wantsToEditProfile = false
        wantsToReviewConsent = false
    }

    //  Saving changes

    // Saves the user document and keeps the copy in memory the same
    func save(_ user: AppUser) async throws {
        try await UserService.saveUser(user)
        appUser = user
    }

    // Account security

    // Firebase asks for a recent sign in before changing the email or password or deleting
    func reauthenticate(password: String) async throws {
        guard let user = Auth.auth().currentUser, let email = user.email else { return }
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        _ = try await user.reauthenticate(with: credential)
    }

    func changePassword(current: String, new: String) async throws {
        try await reauthenticate(password: current)
        try await Auth.auth().currentUser?.updatePassword(to: new)
    }

    func changeEmail(current: String, newEmail: String) async throws {
        try await reauthenticate(password: current)
        guard let user = Auth.auth().currentUser else { return }
        try await user.sendEmailVerification(beforeUpdatingEmail: newEmail)
    }

    // Delete

    // Deletes the data first, then the sign-in account. Needs the password for a fresh sign in.
    func deleteAccount(password: String) async throws {
        try await reauthenticate(password: password)
        try await removeEverything()
    }

    // Used by "Decline" on the Consent screen: the person just signed up, so no password is needed
    func declineAndDelete() async throws {
        try await removeEverything()
    }

    private func removeEverything() async throws {
        guard let user = Auth.auth().currentUser else { return }
        isWorking = true
        defer { isWorking = false }

        try await UserService.deleteAllData(id: user.uid)
        try await user.delete()
        appUser = nil
        firebaseUser = nil
    }

    // Error messages

    // Turns a Firebase error into the sentence shown to the user.
    // It reads Firebase's error number, which works with every version of the Firebase package.
    static func message(for error: Error) -> String {
        switch (error as NSError).code {
        case 17007: return "This email is already registered"
        case 17008: return "Enter a valid email like name@example.com"
        case 17026: return "Choose a stronger password"
        case 17009, 17004, 17011: return "Wrong email or password"
        case 17020: return "No internet connection. Try again"
        case 17014: return "Please log in again, then try once more"
        case 17010: return "Too many attempts. Try again later"
        default: return "Something went wrong. Try again"
        }
    }
}
