import Foundation
import Combine
import FirebaseAuth

enum AppRoute {
    case loading
    case signedOut
    case needsFamily
    case needsBaby
    case dashboard
}

@MainActor
final class AppViewModel: ObservableObject {
    @Published var route: AppRoute = .loading
    @Published var firebaseUser: User?
    @Published var profile: AppUserProfile?
    @Published var family: Family?
    @Published var baby: BabyProfile?
    @Published var events: [CareEvent] = []
    @Published var isWorking = false
    @Published var errorMessage: String?

    private let authService = AuthService()
    private let familyService = FamilyService()
    private let babyService = BabyService()
    private let eventService = CareEventService()
    private var authHandle: AuthStateDidChangeListenerHandle?

    init() {
        observeAuthChanges()
    }

    func observeAuthChanges() {
        if authHandle != nil { return }
        authHandle = FirebaseManager.shared.auth.addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            Task { await self.handleAuthChange(user: user) }
        }
    }

    func handleAuthChange(user: User?) async {
        firebaseUser = user
        if let user {
            route = .loading
            await loadMembership(for: user)
        } else {
            profile = nil
            family = nil
            baby = nil
            events = []
            route = .signedOut
        }
    }

    func signIn(email: String, password: String) async {
        errorMessage = nil
        isWorking = true
        do {
            let user = try await authService.signIn(email: email, password: password)
            await handleAuthChange(user: user)
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func signUp(name: String, email: String, password: String) async {
        errorMessage = nil
        isWorking = true
        do {
            let user = try await authService.signUp(name: name, email: email, password: password)
            await handleAuthChange(user: user)
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func signOut() {
        do {
            try authService.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createFamily(name: String) async {
        guard let user = firebaseUser else {
            errorMessage = "No active user"
            return
        }
        errorMessage = nil
        isWorking = true
        do {
            let family = try await familyService.createFamily(name: name, for: user)
            self.family = family
            self.profile = try await familyService.fetchUserProfile(familyId: family.id, uid: user.uid)
            route = .needsBaby
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func joinFamily(inviteCode: String) async {
        guard let user = firebaseUser else {
            errorMessage = "No active user"
            return
        }
        errorMessage = nil
        isWorking = true
        do {
            let family = try await familyService.joinFamily(inviteCode: inviteCode, user: user)
            self.family = family
            self.profile = try await familyService.fetchUserProfile(familyId: family.id, uid: user.uid)
            let babies = try await babyService.fetchBabies(familyId: family.id)
            if let firstBaby = babies.first {
                self.baby = firstBaby
                route = .dashboard
                await reloadEvents()
            } else {
                route = .needsBaby
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func createBaby(name: String, birthDate: Date, photoData: Data?) async {
        guard let user = firebaseUser, let family = family else {
            errorMessage = "Missing family or user"
            return
        }
        errorMessage = nil
        isWorking = true
        do {
            let baby = try await babyService.createBaby(familyId: family.id, name: name, birthDate: birthDate, createdBy: user.uid, photoData: photoData)
            self.baby = baby
            route = .dashboard
            await reloadEvents()
        } catch {
            errorMessage = error.localizedDescription
        }
        isWorking = false
    }

    func reloadEvents() async {
        guard let family = family, let baby = baby else { return }
        do {
            events = try await eventService.fetchAllEvents(familyId: family.id, babyId: baby.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func logEvent(type: CareEventType, durationMinutes: Int? = nil, amount: Int? = nil, notes: String? = nil, startedAt: Date = Date(), side: String? = nil) async {
        guard let family = family, let baby = baby, let user = firebaseUser else {
            errorMessage = "Missing active family or baby"
            return
        }
        errorMessage = nil
        let event = CareEvent(
            id: UUID().uuidString,
            familyId: family.id,
            babyId: baby.id,
            type: type,
            startedAt: startedAt,
            durationMinutes: durationMinutes,
            amount: amount,
            notes: notes,
            side: side,
            createdBy: user.uid
        )
        do {
            try await eventService.logEvent(familyId: family.id, babyId: baby.id, event: event)
            await reloadEvents()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadMembership(for user: User) async {
        do {
            let memberships = try await familyService.memberships(for: user.uid)
            if let membership = memberships.first {
                self.family = membership.family
                self.profile = membership.profile
                let babies = try await babyService.fetchBabies(familyId: membership.family.id)
                if let firstBaby = babies.first {
                    self.baby = firstBaby
                    route = .dashboard
                    await reloadEvents()
                } else {
                    self.baby = nil
                    route = .needsBaby
                }
            } else {
                family = nil
                profile = nil
                baby = nil
                route = .needsFamily
            }
        } catch {
            errorMessage = error.localizedDescription
            route = .signedOut
        }
    }
}
