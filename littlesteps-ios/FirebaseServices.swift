import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage

enum FirebaseFlowError: Error {
    case missingUser
    case familyNotFound
    case babyNotFound
}

final class FirebaseManager {
    static let shared = FirebaseManager()

    let auth: Auth
    let db: Firestore
    let storage: Storage

    private init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
        self.auth = Auth.auth()
        self.db = Firestore.firestore()
        self.storage = Storage.storage()

        let settings = db.settings
        settings.isPersistenceEnabled = true
        db.settings = settings
    }
}

struct AuthService {
    private let auth = FirebaseManager.shared.auth

    func signIn(email: String, password: String) async throws -> User {
        let result = try await auth.signIn(withEmail: email, password: password)
        return result.user
    }

    func signUp(name: String, email: String, password: String) async throws -> User {
        let result = try await auth.createUser(withEmail: email, password: password)
        let changeRequest = result.user.createProfileChangeRequest()
        changeRequest.displayName = name
        try await changeRequest.commitChanges()
        return result.user
    }

    func signOut() throws {
        try auth.signOut()
    }
}

struct FamilyService {
    private let db = FirebaseManager.shared.db

    func createFamily(name: String, for user: User) async throws -> Family {
        let familyRef = db.collection("families").document()
        let inviteCode = Self.generateInviteCode()
        let family = Family(id: familyRef.documentID, name: name, inviteCode: inviteCode, createdBy: user.uid)
        try await familyRef.setData(family.asDict)

        let profile = AppUserProfile(
            id: user.uid,
            email: user.email ?? "",
            displayName: user.displayName ?? "Parent",
            photoURL: user.photoURL?.absoluteString,
            familyId: familyRef.documentID
        )
        try await familyRef.collection("users").document(user.uid).setData(profile.asDict)
        return family
    }

    func joinFamily(inviteCode: String, user: User) async throws -> Family {
        let snapshot = try await db.collection("families")
            .whereField("inviteCode", isEqualTo: inviteCode.uppercased())
            .limit(to: 1)
            .getDocuments()

        guard let familyDoc = snapshot.documents.first else { throw FirebaseFlowError.familyNotFound }
        guard let family = Family(from: familyDoc) else { throw FirebaseFlowError.familyNotFound }

        let profile = AppUserProfile(
            id: user.uid,
            email: user.email ?? "",
            displayName: user.displayName ?? "Parent",
            photoURL: user.photoURL?.absoluteString,
            familyId: family.id
        )
        try await familyDoc.reference.collection("users").document(user.uid).setData(profile.asDict, merge: true)
        return family
    }

    func memberships(for uid: String) async throws -> [FamilyMembership] {
        var memberships: [FamilyMembership] = []
        let snapshot = try await db.collectionGroup("users")
            .whereField("uid", isEqualTo: uid)
            .getDocuments()

        for profileDoc in snapshot.documents {
            guard let familyRef = profileDoc.reference.parent.parent else { continue }
            let familyDoc = try await familyRef.getDocument()
            guard let family = Family(from: familyDoc) else { continue }
            guard let profile = AppUserProfile(from: profileDoc) else { continue }
            memberships.append(FamilyMembership(family: family, profile: profile))
        }
        return memberships.sorted { $0.family.createdAt < $1.family.createdAt }
    }

    func fetchUserProfile(familyId: String, uid: String) async throws -> AppUserProfile? {
        let doc = try await db.collection("families").document(familyId).collection("users").document(uid).getDocument()
        return AppUserProfile(from: doc)
    }

    private static func generateInviteCode() -> String {
        let letters = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
        return String((0..<6).compactMap { _ in letters.randomElement() })
    }
}

struct BabyService {
    private let db = FirebaseManager.shared.db
    private let storage = FirebaseManager.shared.storage

    func createBaby(familyId: String, name: String, birthDate: Date, createdBy: String, photoData: Data?) async throws -> BabyProfile {
        let doc = db.collection("families").document(familyId).collection("babies").document()
        var photoURL: String?
        if let data = photoData {
            let ref = storage.reference().child("families/\(familyId)/babies/\(doc.documentID).jpg")
            _ = try await ref.putDataAsync(data, metadata: nil)
            photoURL = try await ref.downloadURL().absoluteString
        }

        let baby = BabyProfile(id: doc.documentID, familyId: familyId, name: name, birthDate: birthDate, photoURL: photoURL, createdBy: createdBy)
        try await doc.setData(baby.asDict)
        return baby
    }

    func fetchBabies(familyId: String) async throws -> [BabyProfile] {
        let snapshot = try await db.collection("families").document(familyId).collection("babies").order(by: "createdAt", descending: false).getDocuments()
        return snapshot.documents.compactMap { BabyProfile(from: $0) }
    }
}

struct CareEventService {
    private let db = FirebaseManager.shared.db

    private func collectionName(for type: CareEventType) -> String {
        return "\(type.rawValue)Events"
    }

    func logEvent(familyId: String, babyId: String, event: CareEvent) async throws {
        let doc = db.collection("families").document(familyId)
            .collection("babies").document(babyId)
            .collection(collectionName(for: event.type)).document(event.id)
        try await doc.setData(event.asDict)
    }

    func fetchEvents(familyId: String, babyId: String, type: CareEventType, limit: Int = 50) async throws -> [CareEvent] {
        let snapshot = try await db.collection("families").document(familyId)
            .collection("babies").document(babyId)
            .collection(collectionName(for: type))
            .order(by: "startedAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        return snapshot.documents.compactMap { CareEvent(from: $0) }
    }

    func fetchAllEvents(familyId: String, babyId: String, limitPerType: Int = 25) async throws -> [CareEvent] {
        var all: [CareEvent] = []
        for type in CareEventType.allCases {
            let events = try await fetchEvents(familyId: familyId, babyId: babyId, type: type, limit: limitPerType)
            all.append(contentsOf: events)
        }
        return all.sorted { $0.startedAt > $1.startedAt }
    }
}
