//
//  ContentView.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI
import CoreData

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            LearnView(viewModel: LearningViewModel(context: viewContext))
                .tabItem {
                    Image(systemName: "book.fill")
                    Text("Learn")
                }
                .tag(0)
            
            ProgressView(viewModel: ProgressViewModel(context: viewContext))
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Progress")
                }
                .tag(1)
            
            WordListView()
                .tabItem {
                    Image(systemName: "list.bullet")
                    Text("Words")
                }
                .tag(2)
            
            SettingsView()
                .tabItem {
                    Image(systemName: "gear")
                    Text("Settings")
                }
                .tag(3)
        }
        .accentColor(.blue)
        .onAppear {
            // Load progress when app appears
            let progressVM = ProgressViewModel(context: viewContext)
            progressVM.loadProgress()
        }
    }
}

#Preview {
    ContentView().environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
