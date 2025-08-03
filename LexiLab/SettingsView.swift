//
//  SettingsView.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showResetAlert = false
    @State private var showExportSheet = false
    @State private var showImportSheet = false
    @State private var dailyGoal = 200
    @State private var enableNotifications = true
    @State private var enableSound = true
    @State private var enableHaptics = true
    
    var body: some View {
        NavigationView {
            List {
                // Learning Settings
                Section("Learning") {
                    HStack {
                        Image(systemName: "target")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        VStack(alignment: .leading) {
                            Text("Daily Goal")
                            Text("\(dailyGoal) words per day")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button("Edit") {
                            // In a real app, this would open a picker
                            dailyGoal = 250
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                    
                    HStack {
                        Image(systemName: "bell")
                            .foregroundColor(.orange)
                            .frame(width: 24)
                        
                        Text("Daily Reminders")
                        
                        Spacer()
                        
                        Toggle("", isOn: $enableNotifications)
                    }
                    
                    HStack {
                        Image(systemName: "speaker.wave.2")
                            .foregroundColor(.green)
                            .frame(width: 24)
                        
                        Text("Sound Effects")
                        
                        Spacer()
                        
                        Toggle("", isOn: $enableSound)
                    }
                    
                    HStack {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .foregroundColor(.purple)
                            .frame(width: 24)
                        
                        Text("Haptic Feedback")
                        
                        Spacer()
                        
                        Toggle("", isOn: $enableHaptics)
                    }
                }
                
                // Data Management
                Section("Data Management") {
                    Button(action: {
                        showImportSheet = true
                    }) {
                        HStack {
                            Image(systemName: "square.and.arrow.down")
                                .foregroundColor(.blue)
                                .frame(width: 24)
                            
                            Text("Import PDF Word Lists")
                        }
                    }
                    
                    Button(action: {
                        showExportSheet = true
                    }) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundColor(.green)
                                .frame(width: 24)
                            
                            Text("Export Learning Data")
                        }
                    }
                    
                    Button(action: {
                        showResetAlert = true
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                                .foregroundColor(.red)
                                .frame(width: 24)
                            
                            Text("Reset All Progress")
                                .foregroundColor(.red)
                        }
                    }
                }
                
                // App Information
                Section("App Information") {
                    HStack {
                        Image(systemName: "info.circle")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        Text("Version")
                        
                        Spacer()
                        
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "doc.text")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        Text("Terms of Service")
                    }
                    
                    HStack {
                        Image(systemName: "hand.raised")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        Text("Privacy Policy")
                    }
                    
                    HStack {
                        Image(systemName: "envelope")
                            .foregroundColor(.blue)
                            .frame(width: 24)
                        
                        Text("Contact Support")
                    }
                }
                
                // About
                Section("About") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("LexiLab")
                            .font(.headline)
                            .fontWeight(.bold)
                        
                        Text("Your personal vocabulary learning companion. Master 10,000+ English words with spaced repetition and intelligent learning algorithms.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .alert("Reset All Progress", isPresented: $showResetAlert) {
                Button("Reset", role: .destructive) {
                    resetAllProgress()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will reset all your learning progress, including learned words, review counts, and streaks. This action cannot be undone.")
            }
            .sheet(isPresented: $showExportSheet) {
                ExportDataView()
            }
            .sheet(isPresented: $showImportSheet) {
                ImportDataView()
            }
        }
    }
    
    private func resetAllProgress() {
        // Reset all words
        let request: NSFetchRequest<Word> = Word.fetchRequest()
        
        do {
            let words = try viewContext.fetch(request)
            for word in words {
                word.isLearned = false
                word.reviewCount = 0
                word.difficulty = 0
                word.nextReviewDate = nil
                word.lastReviewed = nil
            }
            
            // Reset user progress
            let progressRequest: NSFetchRequest<UserProgress> = UserProgress.fetchRequest()
            let progressList = try viewContext.fetch(progressRequest)
            
            for progress in progressList {
                viewContext.delete(progress)
            }
            
            // Delete all learning sessions
            let sessionRequest: NSFetchRequest<LearningSession> = LearningSession.fetchRequest()
            let sessions = try viewContext.fetch(sessionRequest)
            
            for session in sessions {
                viewContext.delete(session)
            }
            
            try viewContext.save()
            print("✅ All progress reset successfully")
            
        } catch {
            print("❌ Failed to reset progress: \(error)")
        }
    }
}

struct ExportDataView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var exportText = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Export Learning Data")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Your learning data will be exported as a CSV file that you can open in Excel or Google Sheets.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                ScrollView {
                    Text(exportText)
                        .font(.caption)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                }
                .frame(maxHeight: 300)
                
                Button("Copy to Clipboard") {
                    UIPasteboard.general.string = exportText
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                generateExportData()
            }
        }
    }
    
    private func generateExportData() {
        let request: NSFetchRequest<Word> = Word.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Word.text, ascending: true)]
        
        do {
            let words = try viewContext.fetch(request)
            
            var csv = "Word,Status,ReviewCount,Difficulty,LastReviewed,NextReview,SourceList\n"
            
            for word in words {
                let status = word.isLearned ? "Learned" : "Unlearned"
                let lastReviewed = word.lastReviewed?.description ?? "Never"
                let nextReview = word.nextReviewDate?.description ?? "Not scheduled"
                let sourceList = word.sourceList ?? "Unknown"
                
                csv += "\(word.text ?? ""),\(status),\(word.reviewCount),\(word.difficulty),\(lastReviewed),\(nextReview),\(sourceList)\n"
            }
            
            exportText = csv
            
        } catch {
            exportText = "Error generating export data: \(error)"
        }
    }
}

struct ImportDataView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isImporting = false
    @State private var importProgress = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Import PDF Word Lists")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Import your 10 PDF word lists to start learning. Make sure your PDF files are named wordlist1.pdf through wordlist10.pdf and are added to the app bundle.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                if isImporting {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.2)
                        
                        Text("Importing word lists...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Text(importProgress)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                } else {
                    Button("Start Import") {
                        startImport()
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func startImport() {
        isImporting = true
        importProgress = "Starting import..."
        
        DispatchQueue.global(qos: .userInitiated).async {
            let context = PersistenceController.shared.container.viewContext
            
            for i in 1...10 {
                DispatchQueue.main.async {
                    importProgress = "Importing wordlist\(i).pdf..."
                }
                
                PDFParser.shared.importWordsFromPDF(
                    pdfName: "wordlist\(i)",
                    listName: "Word List \(i)",
                    context: context
                )
            }
            
            DispatchQueue.main.async {
                importProgress = "Import completed!"
                isImporting = false
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 