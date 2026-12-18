//
//  ProfileFormFields.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI
import PhotosUI

// Photo, name, date of birth, height, weights, goal and activity level
struct ProfileFormFields: View {
    @Bindable var form: ProfileFormModel
    var showsDOB = true
    var currentPhotoURL: String? = nil     // the saved photo, shown until a new one is picked

    // Same switch as Settings, so the choice follows the person everywhere
    @AppStorage("useMetric") private var useMetric = true

    private var weightUnit: String { form.useMetric ? "kg" : "lb" }

    private var unitsBinding: Binding<Bool> {
        Binding(
            get: { form.useMetric },
            set: { metric in
                form.setUnits(metric: metric)
                useMetric = metric
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PhotoPickerBox(form: form, currentPhotoURL: currentPhotoURL)

            FormField(title: "Name", text: $form.name, prompt: "Your display name", error: form.nameError)

            if showsDOB {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Date of birth")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    DatePicker("Date of birth", selection: $form.dateOfBirth,
                               in: ...Date(), displayedComponents: .date)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let error = form.dobError {
                        Text(error).font(.footnote).foregroundStyle(Theme.dangerText)
                    }
                }
            }

            // kg and cm, or lb and ft/in. Saved in kg and cm either way.
            Picker("Units", selection: unitsBinding) {
                Text("kg / cm").tag(true)
                Text("lb / ft, in").tag(false)
            }
            .pickerStyle(.segmented)

            if form.useMetric {
                FormField(title: "Height (cm)", text: $form.heightText, prompt: "170",
                          keyboard: .decimalPad, error: form.heightError)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 12) {
                        FormField(title: "Height (ft)", text: $form.feetText, prompt: "5",
                                  keyboard: .numberPad)
                        FormField(title: "Height (in)", text: $form.inchesText, prompt: "7",
                                  keyboard: .decimalPad)
                    }
                    if let error = form.heightError {
                        Text(error).font(.footnote).foregroundStyle(Theme.dangerText)
                    }
                }
            }

            HStack(alignment: .top, spacing: 12) {
                FormField(title: "Weight (\(weightUnit))", text: $form.weightText,
                          prompt: form.useMetric ? "70" : "154",
                          keyboard: .decimalPad, error: form.weightError)
                FormField(title: "Goal weight (\(weightUnit))", text: $form.goalWeightText,
                          prompt: form.useMetric ? "65" : "143",
                          keyboard: .decimalPad, error: form.goalWeightError)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Goal")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Picker("Goal", selection: $form.goal) {
                    ForEach(FitnessGoal.allCases) { goal in
                        Text(goal.title).tag(goal)
                    }
                }
                .pickerStyle(.menu)
                .tint(Theme.brandPrimary)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Activity level")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                ActivityChips(selection: $form.activityLevel)
            }
        }
    }
}

// The four activity levels as chips
struct ActivityChips: View {
    @Binding var selection: ActivityLevel

    var body: some View {
        // two chips per row
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            ForEach(ActivityLevel.allCases) { level in
                let isSelected = selection == level
                Button {
                    selection = level
                } label: {
                    Text(level.title)
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(isSelected ? Theme.brandOnTint : Theme.textPrimary)
                        .background(isSelected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isSelected ? Theme.brandPrimary : Theme.border, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

#Preview {
    ScrollView {
        ProfileFormFields(form: ProfileFormModel())
            .padding()
    }
    .background(Theme.bgScreen)
}

// A round photo the person taps to choose from their library. The upload happens when the form is saved.
struct PhotoPickerBox: View {
    @Bindable var form: ProfileFormModel
    var currentPhotoURL: String?
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        VStack(spacing: 8) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                ZStack {
                    Circle().fill(Theme.brandTintSoft)
                    if let image = form.selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else if let text = currentPhotoURL, let url = URL(string: text) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFill()
                        } placeholder: {
                            ProgressView()
                        }
                    } else {
                        Image(systemName: "camera")
                            .font(.title2)
                            .foregroundStyle(Theme.brandPrimary)
                    }
                }
                .frame(width: 88, height: 88)
                .clipShape(Circle())
                .overlay(Circle().strokeBorder(Theme.brandPrimary, lineWidth: 1))
            }
            Text(form.selectedImage == nil && currentPhotoURL == nil ? "Add a photo (optional)" : "Change photo")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
        }
        .frame(maxWidth: .infinity)
        .onChange(of: pickerItem) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    form.selectedImage = image
                }
            }
        }
    }
}
