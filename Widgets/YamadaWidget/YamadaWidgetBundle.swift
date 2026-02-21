import SwiftUI
import WidgetKit

@main
struct YamadaWidgetBundle: WidgetBundle {
  var body: some Widget {
    DailyProgressWidget()
    if #available(iOSApplicationExtension 16.2, *) {
      MealTrackingLiveActivity()
    }
  }
}
