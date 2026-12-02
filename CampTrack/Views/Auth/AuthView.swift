import SwiftUI

struct AuthView: View {
    @EnvironmentObject private var authService: AuthService

    @State private var isSignUp = false
    @State private var email = ""
    @State private var password = ""
    @State private var fullName = ""
    @State private var role: UserRole = .player
    @State private var jerseyNumber = ""
    @State private var position = "Midfielder"
    @State private var phone = ""

    @State private var showResetAlert = false
    @State private var resetMessage = ""

    private let positions = ["Goalkeeper", "Defender", "Midfielder", "Forward"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerView

                    Picker("Mode", selection: $isSignUp) {
                        Text("Sign In").tag(false)
                        Text("Create Account").tag(true)
                    }
                    .pickerStyle(.segmented)

                    VStack(spacing: 14) {
                        if isSignUp {
                            Picker("Role", selection: $role) {
                                ForEach(UserRole.allCases) { item in
                                    Text(item.displayName).tag(item)
                                }
                            }
                            .pickerStyle(.segmented)

                            TextField("Full Name", text: $fullName)
                                .textContentType(.name)
                                .textFieldStyle(.roundedBorder)

                            if role == .player {
                                HStack(spacing: 12) {
                                    TextField("Jersey #", text: $jerseyNumber)
                                        .keyboardType(.numberPad)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 96)

                                    Picker("Position", selection: $position) {
                                        ForEach(positions, id: \.self) { pos in
                                            Text(pos).tag(pos)
                                        }
                                    }
                                    .pickerStyle(.menu)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(.systemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color(.separator), lineWidth: 0.5)
                                    )
                                }
                            }

                            TextField("Phone Number (optional)", text: $phone)
                                .keyboardType(.phonePad)
                                .textContentType(.telephoneNumber)
                                .textFieldStyle(.roundedBorder)
                        }

                        TextField("Email Address", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textContentType(.emailAddress)
                            .textFieldStyle(.roundedBorder)

                        SecureField("Password (min 6 chars)", text: $password)
                            .textContentType(isSignUp ? .newPassword : .password)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding(18)
                    .background(CampTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    if let error = authService.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(CampTheme.danger)
                            .multilineTextAlignment(.center)
                    }

                    Button {
                        Task { await submit() }
                    } label: {
                        HStack {
                            if authService.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(isSignUp ? "Create Account" : "Sign In")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(isFormValid ? CampTheme.primary : Color.gray.opacity(0.4))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(!isFormValid || authService.isLoading)

                    if !isSignUp {
                        Button("Forgot Password?") {
                            Task {
                                guard !email.trimmingCharacters(in: .whitespaces).isEmpty else {
                                    resetMessage = "Enter your email address above first."
                                    showResetAlert = true
                                    return
                                }
                                let sent = await authService.resetPassword(email: email)
                                resetMessage = sent
                                    ? "Password reset email sent to \(email)."
                                    : (authService.errorMessage ?? "Unable to send reset email.")
                                showResetAlert = true
                            }
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(CampTheme.primary)
                    }
                }
                .padding(20)
            }
            .background(CampTheme.background)
            .navigationBarHidden(true)
            .alert("Password Reset", isPresented: $showResetAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(resetMessage)
            }
        }
    }

    private var headerView: some View {
        VStack(spacing: 10) {
            Image(systemName: "sportscourt.fill")
                .font(.system(size: 44))
                .foregroundStyle(CampTheme.primary)
                .padding(16)
                .background(CampTheme.primary.opacity(0.12))
                .clipShape(Circle())

            Text("CampTrack")
                .font(.largeTitle.bold())

            Text("Training Camp Attendance & Player Monitoring")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
    }

    private var isFormValid: Bool {
        let hasEmail = email.contains("@") && email.contains(".")
        let hasPassword = password.count >= 6
        if isSignUp {
            return hasEmail && hasPassword && !fullName.trimmingCharacters(in: .whitespaces).isEmpty
        }
        return hasEmail && hasPassword
    }

    private func submit() async {
        if isSignUp {
            await authService.signUp(
                email: email,
                password: password,
                fullName: fullName,
                role: role,
                jerseyNumber: jerseyNumber,
                position: position,
                phone: phone
            )
        } else {
            await authService.signIn(email: email, password: password)
        }
    }
}


#Preview {
    AuthView()
        .environmentObject(PreviewData.authService())
}
