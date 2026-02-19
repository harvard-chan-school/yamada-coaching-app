import Foundation

/// User profile data from the backend.
struct UserProfile: Codable, Sendable, Equatable {
  var name: String?
  var age: Int?
  var heightCm: Double?
  var weightLbs: Double?
  var goalWeightLbs: Double?
  var activityLevel: String?
  var goal: String?
  var dietaryPreferences: [String]?
  var dietaryNote: String?
}

/// Response wrapper for profile endpoints.
struct ProfileResponse: Codable, Sendable {
  let status: String
  let profile: UserProfile?
}

/// Voice Data privacy settings.
struct VoiceDataSettings: Codable, Sendable, Equatable {
  var voiceDataEnabled: Bool = true
  var voiceMetaEnabled: Bool = true
}

/// Response wrapper for /account/voice-settings endpoints.
struct VoiceDataSettingsResponse: Codable, Sendable {
  let status: String
  let settings: VoiceDataSettings
}

/// Dietary preferences (§9.1)
enum DietaryPreference: String, CaseIterable, Identifiable, Hashable, Sendable {
  case vegetarian, vegan, glutenFree, dairyFree, nutFree, halal, kosher

  var id: String { rawValue }

  var title: String {
    switch self {
    case .vegetarian: "Vegetarian"
    case .vegan: "Vegan"
    case .glutenFree: "Gluten-Free"
    case .dairyFree: "Dairy-Free"
    case .nutFree: "Nut-Free"
    case .halal: "Halal"
    case .kosher: "Kosher"
    }
  }

  var description: String {
    switch self {
    case .vegetarian: "No meat or fish"
    case .vegan: "No animal products"
    case .glutenFree: "No wheat, barley, or rye"
    case .dairyFree: "No milk, cheese, or butter"
    case .nutFree: "No tree nuts or peanuts"
    case .halal: "Halal food preparation"
    case .kosher: "Kosher food preparation"
    }
  }
}
