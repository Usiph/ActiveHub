//
//  CoachApplicationView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Coach application: coaches describe themselves and attach a certificate for the admin to approve.
// All fields are required.
struct CoachApplicationView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var fullName = ""
    @State private var specialty: Specialty = .general
    @State private var yearsText = ""
    @State private var termsAccepted = false

    @State private var certificateName = ""     // the attached file name

    @State private var nameError: String?
    @State private var yearsError: String?
    @State private var certificateError: String?
    @State private var termsError: String?
    @State private var formError: String?
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Apply as a coach")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Tell us about your experience. An admin reviews every application before you can coach.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    FormField(title: "Full name", text: $fullName, prompt: "First and last name", error: nameError)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Specialty")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Picker("Specialty", selection: $specialty) {
                            ForEach(Specialty.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Theme.brandPrimary)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
                    }

                    FormField(title: "Years of experience", text: $yearsText, prompt: "0 to 60",
                              keyboard: .numberPad, error: yearsError)

                    certificateBox

                    VStack(alignment: .leading, spacing: 4) {
                        Toggle(isOn: $termsAccepted) {
                            Text("I agree to the coaching terms and confirm my details are true.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .tint(Theme.brandAccent)
                        if let termsError {
                            Text(termsError).font(.footnote).foregroundStyle(Theme.dangerText)
                        }
                    }

                    if let formError {
                        ErrorBanner(message: formError)
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        if isLoading {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Submit for approval")
                        }
                    }
                    .buttonStyle(.main)
                    .disabled(isLoading)

                    Button("Log out") {
                        auth.signOut()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.bgScreen)
            .navigationTitle("Coach application")
            .navigationBarTitleDisplayMode(.inline)
            .task { await loadPreviousApplication() }
        }
    }

    // The upload box.
    // TEMPORARY: no file is uploaded yet. Tapping the box attaches a sample certificate name,
    // so the coach flow can be tested. Replace the button action with a real file picker later.
    private var certificateBox: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Certificate")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            Button {
                certificateName = "Coaching-Certificate.pdf"
                certificateError = nil
            } label: {
                VStack(spacing: 6) {
                    Image(systemName: certificateName.isEmpty ? "arrow.up.doc" : "checkmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(certificateName.isEmpty ? Theme.brandPrimary : Theme.successText)
                    Text(certificateName.isEmpty ? "Upload certificate" : certificateName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Image or PDF, up to 10 MB")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(certificateError == nil ? Theme.brandPrimary : Theme.dangerText,
                                      style: StrokeStyle(lineWidth: 1, dash: [6]))
                )
            }
            .buttonStyle(.plain)

            if let certificateError {
                Text(certificateError).font(.footnote).foregroundStyle(Theme.dangerText)
            }
        }
    }

    //  Actions

    // When a rejected coach applies again, fill in the old details
    private func loadPreviousApplication() async {
        guard let uid = auth.appUser?.id,
              let old = try? await UserService.loadCoachApplication(userID: uid) else { return }
        if fullName.isEmpty { fullName = old["name"] as? String ?? "" }
        if yearsText.isEmpty, let years = old["yearsExperience"] as? Int { yearsText = String(years) }
        if let text = old["specialty"] as? String, let saved = Specialty(rawValue: text) { specialty = saved }
        if certificateName.isEmpty { certificateName = old["certificate"] as? String ?? "" }
    }

    private func submit() async {
        guard var user = auth.appUser else { return }
        formError = nil
        nameError = Validators.fullName(fullName)
        yearsError = Validators.years(yearsText)
        certificateError = certificateName.isEmpty ? "Attach your certificate" : nil
        termsError = termsAccepted ? nil : "Tick the box to continue"
        guard nameError == nil, yearsError == nil, certificateError == nil, termsError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let cleanName = fullName.trimmingCharacters(in: .whitespaces)
            try await UserService.saveCoachApplication(userID: user.id, name: cleanName, specialty: specialty,
                                                       years: Int(yearsText) ?? 0,
                                                       certificate: certificateName)
            user.name = cleanName
            user.coachStatus = .pending
            user.coachRejectionReason = ""
            try await auth.save(user)   // RootView opens Coach approval status
        } catch {
            formError = "We could not send your application. Check your connection and try again"
        }
    }
}

#Preview {
    CoachApplicationView()
        .environment(AuthViewModel())
}
