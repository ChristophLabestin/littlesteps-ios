//
//  littlesteps_iosApp.swift
//  littlesteps-ios
//
//  Created by Christoph Labestin on 14.12.25.
//

import SwiftUI
import FirebaseCore

@main
struct littlesteps_iosApp: App {
    @StateObject private var appViewModel = AppViewModel()

    init() {
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appViewModel)
        }
    }
}
