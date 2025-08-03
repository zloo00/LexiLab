//
//  WordListView.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI
import CoreData

struct WordListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @State private var searchText = ""
    @State private var selectedFilter: WordFilter = .all
    @State private var selectedList: WordList?
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Word.text, ascending: true)],
        animation: .default)
    private var words: FetchedResults<Word>
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \WordList.name, ascending: true)],
        animation: .default)
    private var wordLists: FetchedResults<WordList>
    
    var filteredWords: [Word] {
        var filtered = words.filter { word in
            if !searchText.isEmpty {
                return word.text?.localizedCaseInsensitiveContains(searchText) ?? false
            }
            return true
        }
        
        // Apply filter
        switch selectedFilter {
        case .all:
            break
        case .learned:
            filtered = filtered.filter { $0.isLearned }
        case .unlearned:
            filtered = filtered.filter { !$0.isLearned }
        case .dueForReview:
            let now = Date()
            filtered = filtered.filter { word in
                guard let nextReview = word.nextReviewDate else { return false }
                return nextReview <= now
            }
        }
        
        // Apply list filter
        if let selectedList = selectedList {
            filtered = filtered.filter { $0.list == selectedList }
        }
        
        return filtered
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Filter controls
                filterControlsView
                
                // Word list
                List {
                    ForEach(filteredWords, id: \.id) { word in
                        WordRowView(word: word)
                    }
                }
                .searchable(text: $searchText, prompt: "Search words...")
            }
            .navigationTitle("Words")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Export Words") {
                            exportWords()
                        }
                        
                        Button("Reset Progress") {
                            resetProgress()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
    
    private var filterControlsView: some View {
        VStack(spacing: 12) {
            // Filter buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FilterButton(
                        title: "All",
                        isSelected: selectedFilter == .all,
                        action: { selectedFilter = .all }
                    )
                    
                    FilterButton(
                        title: "Learned",
                        isSelected: selectedFilter == .learned,
                        action: { selectedFilter = .learned }
                    )
                    
                    FilterButton(
                        title: "Unlearned",
                        isSelected: selectedFilter == .unlearned,
                        action: { selectedFilter = .unlearned }
                    )
                    
                    FilterButton(
                        title: "Due Review",
                        isSelected: selectedFilter == .dueForReview,
                        action: { selectedFilter = .dueForReview }
                    )
                }
                .padding(.horizontal)
            }
            
            // List picker
            if !wordLists.isEmpty {
                Picker("Word List", selection: $selectedList) {
                    Text("All Lists").tag(nil as WordList?)
                    ForEach(wordLists, id: \.id) { list in
                        Text(list.name ?? "Unknown List").tag(list as WordList?)
                    }
                }
                .pickerStyle(MenuPickerStyle())
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
    }
    
    private func exportWords() {
        let exportWords = filteredWords.map { word in
            "\(word.text ?? ""),\(word.isLearned ? "Learned" : "Unlearned"),\(word.reviewCount),\(word.difficulty)"
        }.joined(separator: "\n")
        
        let csv = "Word,Status,ReviewCount,Difficulty\n\(exportWords)"
        
        // In a real app, you'd save this to a file or share it
        print("Export data: \(csv)")
    }
    
    private func resetProgress() {
        // Reset all word progress
        for word in words {
            word.isLearned = false
            word.reviewCount = 0
            word.difficulty = 0
            word.nextReviewDate = nil
            word.lastReviewed = nil
        }
        
        do {
            try viewContext.save()
        } catch {
            print("❌ Failed to reset progress: \(error)")
        }
    }
}

struct WordRowView: View {
    let word: Word
    @State private var showWordDetail = false
    
    var body: some View {
        Button(action: {
            showWordDetail = true
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(word.text ?? "Unknown")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    if let phonetic = word.phonetic, !phonetic.isEmpty {
                        Text(phonetic)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    // Status indicator
                    HStack(spacing: 4) {
                        if word.isLearned {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "circle")
                                .foregroundColor(.gray)
                        }
                        
                        Text(word.isLearned ? "Learned" : "Unlearned")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    // Review count
                    Text("Reviews: \(word.reviewCount)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showWordDetail) {
            WordDetailView(word: word)
        }
    }
}

struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(8)
        }
    }
}

struct WordDetailView: View {
    let word: Word
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Word header
                    VStack(alignment: .leading, spacing: 8) {
                        Text(word.text ?? "Unknown")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .textCase(.uppercase)
                        
                        if let phonetic = word.phonetic, !phonetic.isEmpty {
                            Text(phonetic)
                                .font(.title3)
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Learning status
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Learning Status")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        HStack {
                            StatusItem(
                                title: "Status",
                                value: word.isLearned ? "Learned" : "Unlearned",
                                icon: word.isLearned ? "checkmark.circle.fill" : "circle",
                                color: word.isLearned ? .green : .gray
                            )
                            
                            Spacer()
                            
                            StatusItem(
                                title: "Reviews",
                                value: "\(word.reviewCount)",
                                icon: "repeat",
                                color: .blue
                            )
                            
                            Spacer()
                            
                            StatusItem(
                                title: "Difficulty",
                                value: "\(word.difficulty)",
                                icon: "star.fill",
                                color: .orange
                            )
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                    
                    // Definition and details
                    if let definition = word.definition, !definition.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Definition")
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            Text(definition)
                                .font(.body)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    
                    // Example sentence
                    if let example = word.exampleSentence, !example.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Example")
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            Text(example)
                                .font(.body)
                                .italic()
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    
                    // Mnemonic
                    if let mnemonic = word.mnemonic, !mnemonic.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Mnemonic")
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            Text(mnemonic)
                                .font(.body)
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }
                    
                    // Review dates
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Review Schedule")
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        if let lastReviewed = word.lastReviewed {
                            HStack {
                                Text("Last reviewed:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(lastReviewed, style: .date)
                                    .font(.caption)
                            }
                        }
                        
                        if let nextReview = word.nextReviewDate {
                            HStack {
                                Text("Next review:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text(nextReview, style: .date)
                                    .font(.caption)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .padding()
            }
            .navigationTitle("Word Details")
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
}

struct StatusItem: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            Text(value)
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
}

enum WordFilter {
    case all, learned, unlearned, dueForReview
}

#Preview {
    WordListView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
} 