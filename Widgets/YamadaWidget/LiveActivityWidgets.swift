import ActivityKit
import SwiftUI
import WidgetKit

struct MealTrackingAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var mealsLogged: Int
    var mealsTarget: Int
    var lastMealName: String?
    var streakDays: Int
    var statusText: String?
  }

  let userId: String
  let startDate: Date
}

@available(iOSApplicationExtension 16.2, *)
struct MealTrackingLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: MealTrackingAttributes.self) { context in
      lockScreenView(context)
        .activityBackgroundTint(Color(.systemBackground))
        .activitySystemActionForegroundColor(.accentColor)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Text("\(context.state.mealsLogged)/\(max(1, context.state.mealsTarget))")
            .font(.headline)
        }

        DynamicIslandExpandedRegion(.trailing) {
          if context.state.streakDays > 0 {
            Label("\(context.state.streakDays)", systemImage: "flame.fill")
              .font(.caption.weight(.semibold))
              .foregroundStyle(.orange)
          }
        }

        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 6) {
            ProgressView(
              value: Double(context.state.mealsLogged),
              total: Double(max(1, context.state.mealsTarget))
            )
            Text(
              context.state.statusText ?? context.state.lastMealName
                ?? "Daily coaching is tracking your progress."
            )
            .font(.caption)
            .lineLimit(2)
          }
        }
      } compactLeading: {
        Text("\(context.state.mealsLogged)")
          .font(.caption2.weight(.semibold))
      } compactTrailing: {
        Image(systemName: "fork.knife")
          .font(.caption2)
      } minimal: {
        Image(systemName: "flame.fill")
          .foregroundStyle(.orange)
      }
      .widgetURL(URL(string: "yamadacoach://home"))
      .keylineTint(.accentColor)
    }
  }

  private func lockScreenView(
    _ context: ActivityViewContext<MealTrackingAttributes>
  ) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Daily Coaching")
          .font(.headline)
        Spacer()
        Text("\(context.state.mealsLogged)/\(max(1, context.state.mealsTarget))")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.secondary)
      }

      ProgressView(
        value: Double(context.state.mealsLogged),
        total: Double(max(1, context.state.mealsTarget))
      )

      if let status = context.state.statusText, !status.isEmpty {
        Text(status)
          .font(.caption)
          .lineLimit(2)
      } else if let meal = context.state.lastMealName, !meal.isEmpty {
        Text(meal)
          .font(.caption)
          .lineLimit(2)
      }

      if context.state.streakDays > 0 {
        Label("\(context.state.streakDays)-day streak", systemImage: "flame.fill")
          .font(.caption2)
          .foregroundStyle(.orange)
      }
    }
    .padding(.horizontal, 2)
  }
}
