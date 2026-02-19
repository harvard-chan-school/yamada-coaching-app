import SwiftUI

/// Science Library — Evidence Layer 3.
///
/// Per SSOT §1.7.3 / §9.4: full browsable library of research evidence.
/// Loads sources from the backend API with domain filtering.
struct ScienceLibraryView: View {
    @Environment(AppState.self) private var appState
    @State private var searchText = ""
    @State private var selectedDomain: String?
    @State private var sources: [EvidenceSource] = []
    @State private var isLoading = false
    @State private var highlightedSourceId: String?

    /// Optional initial source ID — scrolls to and highlights this source on open (Layer 2→3 deep link).
    var initialSourceId: String?
    /// Optional initial domain filter.
    var initialDomain: String?

    private let domains = ["Nutrition", "Exercise", "Sleep", "Psychology", "Habits"]

    private var filteredSources: [EvidenceSource] {
        sources.filter { source in
            if !searchText.isEmpty {
                let text = searchText.lowercased()
                let matchesInstitution = source.institution?.lowercased().contains(text) == true
                let matchesClaim = source.claimSummary?.lowercased().contains(text) == true
                return matchesInstitution || matchesClaim
            }
            return true
        }
    }

    var body: some View {
        List {
            // Domain filter
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: YamadaTheme.Spacing.sm) {
                        ForEach(domains, id: \.self) { domain in
                            Button {
                                let newDomain = selectedDomain == domain ? nil : domain
                                selectedDomain = newDomain
                                Task { await loadSources(domain: newDomain) }
                            } label: {
                                Text(domain)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedDomain == domain ? Color.accentColor : Color(.tertiarySystemFill))
                                    .foregroundStyle(selectedDomain == domain ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                            .frame(minHeight: YamadaTheme.minTouchTarget)
                        }
                    }
                }
            }

            // Source list
            if isLoading {
                Section {
                    ProgressView("Loading sources...")
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            } else {
                Section("Sources (\(filteredSources.count))") {
                    ForEach(filteredSources) { source in
                        ScienceSourceRow(
                            source: source,
                            isHighlighted: source.sourceId == highlightedSourceId
                        )
                        .id(source.sourceId)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $searchText, prompt: "Search evidence...")
        .navigationTitle("Science Library")
        .task {
            let domain = initialDomain ?? selectedDomain
            if let domain = initialDomain { selectedDomain = domain }
            await loadSources(domain: domain)
            highlightedSourceId = initialSourceId
        }
    }

    private func loadSources(domain: String?) async {
        isLoading = true
        do {
            let response = try await appState.apiClient.fetchScienceLibrary(domain: domain)
            sources = response.scienceLibrary?.sources ?? []
        } catch {
            // Fallback to mock data on error
            sources = ScienceLibraryView.fallbackSources
        }
        isLoading = false
    }

    static let fallbackSources: [EvidenceSource] = [
        EvidenceSource(sourceId: "SRC-001", institution: "Harvard T.H. Chan School of Public Health", institutionShort: "Harvard", claimSummary: "The Healthy Eating Plate emphasizes vegetables, whole grains, healthy protein, and healthy fats.", evidenceLevel: "strong", sourceUrl: "https://www.hsph.harvard.edu/nutritionsource/healthy-eating-plate/"),
        EvidenceSource(sourceId: "SRC-002", institution: "American Heart Association", institutionShort: "AHA", claimSummary: "Regular physical activity helps maintain a healthy weight and reduces the risk of cardiovascular disease.", evidenceLevel: "strong", sourceUrl: nil),
        EvidenceSource(sourceId: "SRC-003", institution: "National Sleep Foundation", institutionShort: "NSF", claimSummary: "Consistent sleep schedules improve overall sleep quality and daytime alertness.", evidenceLevel: "moderate", sourceUrl: nil),
        EvidenceSource(sourceId: "SRC-004", institution: "Stanford Behavior Design Lab", institutionShort: "Stanford", claimSummary: "Tiny habits — small behaviors anchored to existing routines — are more sustainable than large lifestyle changes.", evidenceLevel: "moderate", sourceUrl: nil),
        EvidenceSource(sourceId: "SRC-005", institution: "University of British Columbia", institutionShort: "UBC", claimSummary: "Identity-based framing ('I am someone who...') increases habit adherence compared to outcome-based framing.", evidenceLevel: "emerging", sourceUrl: nil),
    ]
}

// MARK: - Source Row

private struct ScienceSourceRow: View {
    let source: EvidenceSource
    var isHighlighted: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: YamadaTheme.Spacing.sm) {
            HStack(spacing: YamadaTheme.Spacing.sm) {
                Image(systemName: "building.columns.fill")
                    .foregroundStyle(.secondary)
                    .font(.caption)
                Text(source.institution ?? "Unknown")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if let claim = source.claimSummary {
                Text(claim)
                    .font(.subheadline)
            }

            if let level = source.evidenceLevel {
                EvidenceStrengthIndicator(level: level)
            }
        }
        .padding(.vertical, 4)
        .listRowBackground(isHighlighted ? Color.accentColor.opacity(0.1) : nil)
    }
}
