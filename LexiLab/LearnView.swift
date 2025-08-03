//
//  LearnView.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI
import AVFoundation

struct LearnView: View {
    @ObservedObject var viewModel: LearningViewModel
    @State private var showSessionComplete = false
    @State private var showImportAlert = false
    @State private var isImporting = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if viewModel.isSessionActive {
                    activeSessionView
                } else {
                    sessionStartView
                }
            }
            .navigationTitle("Learn")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Import PDFs") {
                        showImportAlert = true
                    }
                    .disabled(isImporting)
                }
            }
            .alert("Import PDF Word Lists", isPresented: $showImportAlert) {
                Button("Import All") {
                    importAllPDFs()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This will import all 10 PDF word lists (wordlist1.pdf through wordlist10.pdf) into the app.")
            }
            .sheet(isPresented: $showSessionComplete) {
                SessionCompleteView(viewModel: viewModel)
            }
        }
    }
    
    private var activeSessionView: some View {
        VStack(spacing: 20) {
            // Progress bar
            ProgressView(value: viewModel.sessionProgress)
                .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                .padding(.horizontal)
            
            // Session stats
            HStack {
                let stats = viewModel.getSessionStats()
                VStack {
                    Text("\(stats.completed)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Completed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack {
                    Text("\(stats.remaining)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Remaining")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack {
                    Text("\(stats.total)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            
            Spacer()
            
            // Flashcard
            if let word = viewModel.currentWord {
                FlashcardView(
                    word: word,
                    showDefinition: viewModel.showDefinition,
                    onToggleDefinition: viewModel.toggleDefinition,
                    onCorrect: { viewModel.handleWordResponse(wasCorrect: true) },
                    onIncorrect: { viewModel.handleWordResponse(wasCorrect: false) }
                )
            }
            
            Spacer()
            
            // Session controls
            Button("End Session") {
                viewModel.endSession()
            }
            .foregroundColor(.red)
            .padding()
        }
        .padding()
    }
    
    private var sessionStartView: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // Welcome message
            VStack(spacing: 16) {
                Image(systemName: "book.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("Ready to Learn?")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Start your vocabulary journey with spaced repetition learning")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Spacer()
            
            // Start session button
            Button(action: {
                viewModel.startSession()
            }) {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start Learning Session")
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
            }
            .padding(.horizontal)
            .disabled(!viewModel.hasWordsToLearn())
            
            if !viewModel.hasWordsToLearn() {
                Text("No words available for learning. Import PDF files first.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            
            Spacer()
        }
        .padding()
    }
    
    private func importAllPDFs() {
        isImporting = true
        
        DispatchQueue.global(qos: .userInitiated).async {
            PDFParser.shared.importAllWordLists(context: PersistenceController.shared.container.viewContext)
            
            DispatchQueue.main.async {
                isImporting = false
                // Refresh the view model
                viewModel.startSession()
            }
        }
    }
}

struct FlashcardView: View {
    let word: Word
    let showDefinition: Bool
    let onToggleDefinition: () -> Void
    let onCorrect: () -> Void
    let onIncorrect: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            // Word card
            VStack(spacing: 16) {
                Text(word.text ?? "Unknown")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .textCase(.uppercase)
                
                if let phonetic = word.phonetic, !phonetic.isEmpty {
                    Text(phonetic)
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                
                Button(action: onToggleDefinition) {
                    HStack {
                        Image(systemName: showDefinition ? "eye.slash" : "eye")
                        Text(showDefinition ? "Hide Definition" : "Show Definition")
                    }
                    .foregroundColor(.blue)
                }
                .padding(.top)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(16)
            
            if showDefinition {
                // Definition card
                VStack(alignment: .leading, spacing: 12) {
                    if let definition = word.definition, !definition.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Definition")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Text(definition)
                                .font(.body)
                        }
                    }
                    
                    if let example = word.exampleSentence, !example.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Example")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Text(example)
                                .font(.body)
                                .italic()
                        }
                    }
                    
                    if let mnemonic = word.mnemonic, !mnemonic.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Mnemonic")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            Text(mnemonic)
                                .font(.body)
                                .foregroundColor(.blue)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(16)
            }
            
            // Response buttons
            HStack(spacing: 20) {
                Button(action: onIncorrect) {
                    HStack {
                        Image(systemName: "xmark")
                        Text("Don't Know")
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .cornerRadius(12)
                }
                
                Button(action: onCorrect) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Know It")
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(12)
                }
            }
        }
        .padding()
    }
}

struct SessionCompleteView: View {
    @ObservedObject var viewModel: LearningViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)
            
            Text("Session Complete!")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            let stats = viewModel.getSessionStats()
            VStack(spacing: 16) {
                Text("You reviewed \(stats.completed) words")
                    .font(.title2)
                
                Text("Great job! Keep up the learning streak.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Button("Continue") {
                dismiss()
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .cornerRadius(12)
            .padding(.horizontal)
        }
        .padding()
    }
}

#Preview {
    LearnView(viewModel: LearningViewModel(context: PersistenceController.preview.container.viewContext))
} 