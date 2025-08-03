//
//  PDFParser.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import Foundation
import PDFKit
import CoreData

class PDFParser: ObservableObject {
    
    static let shared = PDFParser()
    
    private init() {}
    
    /// Extracts words from a PDF file and returns them as an array of strings
    func extractWords(from pdfName: String) -> [String] {
        guard let pdfURL = Bundle.main.url(forResource: pdfName, withExtension: "pdf"),
              let pdfDocument = PDFDocument(url: pdfURL) else { 
            print("❌ Could not load PDF: \(pdfName)")
            return [] 
        }
        
        var words: [String] = []
        
        for pageIndex in 0..<pdfDocument.pageCount {
            if let page = pdfDocument.page(at: pageIndex),
               let text = page.string {
                let lines = text.components(separatedBy: .newlines)
                for line in lines {
                    let cleaned = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !cleaned.isEmpty && isValidWord(cleaned) {
                        words.append(cleaned.lowercased())
                    }
                }
            }
        }
        
        print("📄 Extracted \(words.count) words from \(pdfName)")
        return words
    }
    
    /// Validates if a string is a valid English word
    private func isValidWord(_ word: String) -> Bool {
        // Remove common punctuation and numbers
        let cleaned = word.trimmingCharacters(in: .punctuationCharacters)
        
        // Check if it's a reasonable word length and contains only letters
        return cleaned.count >= 2 && 
               cleaned.count <= 20 && 
               cleaned.range(of: "^[a-zA-Z]+$", options: .regularExpression) != nil
    }
    
    /// Imports words from a PDF into Core Data
    func importWordsFromPDF(pdfName: String, listName: String, context: NSManagedObjectContext) {
        let words = extractWords(from: pdfName)
        
        // Create or find the word list
        let wordList = getOrCreateWordList(name: listName, sourcePDF: pdfName, context: context)
        
        // Create Word entities
        for wordText in words {
            let word = Word(context: context)
            word.id = UUID()
            word.text = wordText
            word.sourceList = listName
            word.isLearned = false
            word.reviewCount = 0
            word.difficulty = 0
            word.list = wordList
        }
        
        // Update word list count
        wordList.totalWords = Int32(words.count)
        
        do {
            try context.save()
            print("✅ Successfully imported \(words.count) words from \(pdfName)")
        } catch {
            print("❌ Failed to save words: \(error)")
        }
    }
    
    /// Gets or creates a WordList entity
    private func getOrCreateWordList(name: String, sourcePDF: String, context: NSManagedObjectContext) -> WordList {
        let request: NSFetchRequest<WordList> = WordList.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@", name)
        
        do {
            let existingLists = try context.fetch(request)
            if let existingList = existingLists.first {
                return existingList
            }
        } catch {
            print("❌ Error fetching word list: \(error)")
        }
        
        // Create new word list
        let newList = WordList(context: context)
        newList.id = UUID()
        newList.name = name
        newList.sourcePDF = sourcePDF
        newList.totalWords = 0
        
        return newList
    }
    
    /// Imports all 10 PDF word lists (assuming they're named wordlist1.pdf through wordlist10.pdf)
    func importAllWordLists(context: NSManagedObjectContext) {
        for i in 1...10 {
            let pdfName = "wordlist\(i)"
            let listName = "Word List \(i)"
            importWordsFromPDF(pdfName: pdfName, listName: listName, context: context)
        }
    }
} 