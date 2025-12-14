import Foundation
import FirebaseFirestore

enum CareEventType: String, Codable, CaseIterable, Identifiable {
    case sleep, feed, diaper, growth, note, pumping, meds, temp, activity

    var id: String { rawValue }
    var icon: String {
        switch self {
        case .sleep: return "bed.double.fill"
        case .feed: return "bottle.fill"
        case .diaper: return "drop.fill"
        case .growth: return "chart.bar.fill"
        case .note: return "text.bubble.fill"
        case .pumping: return "drop.triangle.fill"
        case .meds: return "cross.case.fill"
        case .temp: return "thermometer.sun.fill"
        case .activity: return "dumbbell.fill"
        }
    }

    var label: String {
        switch self {
        case .sleep: return "Sleep"
        case .feed: return "Feeding"
        case .diaper: return "Diaper"
        case .growth: return "Growth"
        case .note: return "Note"
        case .pumping: return "Pumping"
        case .meds: return "Meds"
        case .temp: return "Temp"
        case .activity: return "Activity"
        }
    }
}

struct AppUserProfile: Identifiable, Codable {
    let id: String
    var uid: String { id }
    var email: String
    var displayName: String
    var photoURL: String?
    var familyId: String?
    var role: String
    var createdAt: Date

    init(id: String, email: String, displayName: String, photoURL: String? = nil, familyId: String? = nil, role: String = "parent", createdAt: Date = Date()) {
        self.id = id
        self.email = email
        self.displayName = displayName
        self.photoURL = photoURL
        self.familyId = familyId
        self.role = role
        self.createdAt = createdAt
    }

    init?(from document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        guard
            let email = data["email"] as? String,
            let displayName = data["displayName"] as? String,
            let role = data["role"] as? String,
            let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
        else { return nil }
        self.id = document.documentID
        self.email = email
        self.displayName = displayName
        self.photoURL = data["photoURL"] as? String
        self.familyId = data["familyId"] as? String
        self.role = role
        self.createdAt = createdAt
    }

    var asDict: [String: Any] {
        [
            "uid": id,
            "email": email,
            "displayName": displayName,
            "photoURL": photoURL as Any,
            "familyId": familyId as Any,
            "role": role,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

struct FamilyMembership {
    let family: Family
    let profile: AppUserProfile
}

struct Family: Identifiable, Codable {
    let id: String
    var name: String
    var inviteCode: String
    var createdBy: String
    var createdAt: Date

    init(id: String, name: String, inviteCode: String, createdBy: String, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.inviteCode = inviteCode
        self.createdBy = createdBy
        self.createdAt = createdAt
    }

    init?(from document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        guard
            let name = data["name"] as? String,
            let inviteCode = data["inviteCode"] as? String,
            let createdBy = data["createdBy"] as? String,
            let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
        else { return nil }
        self.id = document.documentID
        self.name = name
        self.inviteCode = inviteCode
        self.createdBy = createdBy
        self.createdAt = createdAt
    }

    var asDict: [String: Any] {
        [
            "name": name,
            "inviteCode": inviteCode,
            "createdBy": createdBy,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

struct BabyProfile: Identifiable, Codable {
    let id: String
    var familyId: String
    var name: String
    var birthDate: Date
    var photoURL: String?
    var createdBy: String
    var createdAt: Date

    init(id: String, familyId: String, name: String, birthDate: Date, photoURL: String? = nil, createdBy: String, createdAt: Date = Date()) {
        self.id = id
        self.familyId = familyId
        self.name = name
        self.birthDate = birthDate
        self.photoURL = photoURL
        self.createdBy = createdBy
        self.createdAt = createdAt
    }

    init?(from document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        guard
            let familyId = data["familyId"] as? String,
            let name = data["name"] as? String,
            let createdBy = data["createdBy"] as? String,
            let birthDate = (data["birthDate"] as? Timestamp)?.dateValue(),
            let createdAt = (data["createdAt"] as? Timestamp)?.dateValue()
        else { return nil }
        self.id = document.documentID
        self.familyId = familyId
        self.name = name
        self.birthDate = birthDate
        self.photoURL = data["photoURL"] as? String
        self.createdBy = createdBy
        self.createdAt = createdAt
    }

    var asDict: [String: Any] {
        [
            "familyId": familyId,
            "name": name,
            "birthDate": Timestamp(date: birthDate),
            "photoURL": photoURL as Any,
            "createdBy": createdBy,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

struct CareEvent: Identifiable, Codable {
    let id: String
    var familyId: String
    var babyId: String
    var type: CareEventType
    var startedAt: Date
    var durationMinutes: Int?
    var amount: Int?
    var notes: String?
    var side: String?
    var createdBy: String

    init(id: String, familyId: String, babyId: String, type: CareEventType, startedAt: Date = Date(), durationMinutes: Int? = nil, amount: Int? = nil, notes: String? = nil, side: String? = nil, createdBy: String) {
        self.id = id
        self.familyId = familyId
        self.babyId = babyId
        self.type = type
        self.startedAt = startedAt
        self.durationMinutes = durationMinutes
        self.amount = amount
        self.notes = notes
        self.side = side
        self.createdBy = createdBy
    }

    init?(from document: DocumentSnapshot) {
        guard let data = document.data() else { return nil }
        guard
            let familyId = data["familyId"] as? String,
            let babyId = data["babyId"] as? String,
            let typeRaw = data["type"] as? String,
            let startedAt = (data["startedAt"] as? Timestamp)?.dateValue(),
            let createdBy = data["createdBy"] as? String,
            let type = CareEventType(rawValue: typeRaw)
        else { return nil }
        self.id = document.documentID
        self.familyId = familyId
        self.babyId = babyId
        self.type = type
        self.startedAt = startedAt
        self.durationMinutes = data["durationMinutes"] as? Int
        self.amount = data["amount"] as? Int
        self.notes = data["notes"] as? String
        self.side = data["side"] as? String
        self.createdBy = createdBy
    }

    var asDict: [String: Any] {
        [
            "familyId": familyId,
            "babyId": babyId,
            "type": type.rawValue,
            "startedAt": Timestamp(date: startedAt),
            "durationMinutes": durationMinutes as Any,
            "amount": amount as Any,
            "notes": notes as Any,
            "side": side as Any,
            "createdBy": createdBy
        ]
    }
}
