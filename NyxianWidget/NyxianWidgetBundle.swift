/*
 Fork doctoralvarez/Nyxian — version 1.0.0
 Changelog:
  - 1.0.0 (2026-11-28): Nyxian's widget extension: the Nyxian Build widget
    (home and lock screen) and the build Live Activity (lock screen and
    Dynamic Island).
*/

import WidgetKit
import SwiftUI

@main
struct NyxianWidgetBundle: WidgetBundle {
    var body: some Widget {
        NyxianBuildWidget()
        NyxianBuildActivityWidget()
    }
}
