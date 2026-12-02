import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
final class AuthService: ObservableObject {
    @Published private(set) var currentUser: FirebaseAuth.User?
    @Published private(set) var userProfile: UserProfile?
    @Published private(set) var isLoading = true
    @Published var errorMessage: String?

    private var db: Firestore { Firestore.firestore() }
    private var authHandle: AuthStateDidChangeListenerHandle?
    private var profileListener: ListenerRegistration?

    init() {
        FirebaseBootstrap.configureIfNeeded()
        listenToAuthState()
    }

    deinit {
        if let authHandle {
            Auth.auth().removeStateDidChangeListener(authHandle)
        }
        profileListener?.remove()
    }

    private func listenToAuthState() {
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.currentUser = user
                if let user {
                    self.subscribeToUserProfile(uid: user.uid, email: user.email ?? "")
                } else {
                    self.profileListener?.remove()
                    self.profileListener = nil
                    self.userProfile = nil
                    self.isLoading = false
                }
            }
        }
    }

    private func subscribeToUserProfile(uid: String, email: String) {
        profileListener?.remove()
        isLoading = true

        profileListener = db.collection("users").document(uid)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.isLoading = false
                    if let error {
                        self.errorMessage = error.localizedDescription
                        return
                    }
                    guard let snapshot, snapshot.exists else {
                        self.userProfile = nil
                        return
                    }
                    do {
                        self.userProfile = try snapshot.data(as: UserProfile.self)
                    } catch {
                        self.errorMessage = "Failed to decode profile: \(error.localizedDescription)"
                    }
                }
            }
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await Auth.auth().signIn(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func signUp(
        email: String,
        password: String,
        fullName: String,
        role: UserRole,
        jerseyNumber: String,
        position: String,
        phone: String
    ) async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let result = try await Auth.auth().createUser(withEmail: trimmedEmail, password: password)
            let profile = UserProfile(
                uid: result.user.uid,
                email: trimmedEmail,
                fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                role: role,
                jerseyNumber: jerseyNumber.trimmingCharacters(in: .whitespacesAndNewlines),
                position: position,
                phone: phone.trimmingCharacters(in: .whitespacesAndNewlines),
                availability: role == .coach ? .available : .inTransit,
                arrivedAtCamp: role == .coach
            )
            try db.collection("users").document(result.user.uid).setData(from: profile)
            self.userProfile = profile
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createProfileIfMissing(
        fullName: String,
        role: UserRole,
        jerseyNumber: String,
        position: String,
        phone: String
    ) async {
        guard let user = currentUser else { return }
        errorMessage = nil
        let profile = UserProfile(
            uid: user.uid,
            email: user.email ?? "",
            fullName: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
            role: role,
            jerseyNumber: jerseyNumber,
            position: position,
            phone: phone,
            availability: role == .coach ? .available : .inTransit,
            arrivedAtCamp: role == .coach
        )
        do {
            try db.collection("users").document(user.uid).setData(from: profile)
            self.userProfile = profile
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resetPassword(email: String) async -> Bool {
        errorMessage = nil
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email.trimmingCharacters(in: .whitespacesAndNewlines))
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func signOut() {
        errorMessage = nil
        do {
            try Auth.auth().signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
