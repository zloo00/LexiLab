//
//  SpacedRepetitionSystem.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import Foundation
import CoreData

class SpacedRepetitionSystem: ObservableObject {
    
    static let shared = SpacedRepetitionSystem()
    
    // Spaced repetition intervals (in days)
    private let intervals = [1, 3, 7, 14, 30, 90, 180, 365]
    
    private init() {}
    
    /// Calculates the next review date based on current review count and performance
    func calculateNextReviewDate(for word: Word, wasCorrect: Bool) -> Date {
        let now = Date()
        
        if wasCorrect {
            // Move to next interval
            let currentInterval = getCurrentInterval(for: word)
            let nextInterval = getNextInterval(currentInterval: currentInterval)
            return Calendar.current.date(byAdding: .day, value: nextInterval, to: now) ?? now
        } else {
            // Reset to first interval (1 day)
            return Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now
        }
    }
    
    /// Gets the current interval for a word based on review count
    private func getCurrentInterval(for word: Word) -> Int {
        let reviewCount = Int(word.reviewCount)
        if reviewCount < intervals.count {
            return intervals[reviewCount]
        } else {
            // If we've gone through all intervals, use the last one
            return intervals.last ?? 365
        }
    }
    
    /// Gets the next interval in the sequence
    private func getNextInterval(currentInterval: Int) -> Int {
        if let currentIndex = intervals.firstIndex(of: currentInterval) {
            let nextIndex = min(currentIndex + 1, intervals.count - 1)
            return intervals[nextIndex]
        }
        return intervals.first ?? 1
    }
    
    /// Updates a word's learning progress
    func updateWordProgress(word: Word, wasCorrect: Bool, context: NSManagedObjectContext) {
        word.lastReviewed = Date()
        word.nextReviewDate = calculateNextReviewDate(for: word, wasCorrect: wasCorrect)
        
        if wasCorrect {
            word.reviewCount += 1
            // Mark as learned after 3 successful reviews
            if word.reviewCount >= 3 {
                word.isLearned = true
            }
        } else {
            // Reset review count on incorrect answer
            word.reviewCount = 0
            word.isLearned = false
        }
        
        // Update difficulty based on performance
        updateDifficulty(word: word, wasCorrect: wasCorrect)
        
        do {
            try context.save()
        } catch {
            print("❌ Failed to save word progress: \(error)")
        }
    }
    
    /// Updates word difficulty based on performance
    private func updateDifficulty(word: Word, wasCorrect: Bool) {
        let currentDifficulty = Int(word.difficulty)
        
        if wasCorrect {
            // Decrease difficulty if correct
            word.difficulty = Int16(max(0, currentDifficulty - 1))
        } else {
            // Increase difficulty if incorrect
            word.difficulty = Int16(min(5, currentDifficulty + 1))
        }
    }
    
    /// Gets words that are due for review
    func getWordsDueForReview(context: NSManagedObjectContext) -> [Word] {
        let request: NSFetchRequest<Word> = Word.fetchRequest()
        let now = Date()
        
        // Get words that are due for review (nextReviewDate <= now)
        request.predicate = NSPredicate(format: "nextReviewDate <= %@ OR nextReviewDate == nil", now as NSDate)
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \Word.nextReviewDate, ascending: true),
            NSSortDescriptor(keyPath: \Word.difficulty, ascending: false)
        ]
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Failed to fetch words due for review: \(error)")
            return []
        }
    }
    
    /// Gets words for today's learning session
    func getWordsForTodaySession(context: NSManagedObjectContext, limit: Int = 50) -> [Word] {
        let request: NSFetchRequest<Word> = Word.fetchRequest()
        
        // Get unlearned words or words due for review
        request.predicate = NSPredicate(format: "isLearned == NO OR nextReviewDate <= %@", Date() as NSDate)
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \Word.difficulty, ascending: false),
            NSSortDescriptor(keyPath: \Word.reviewCount, ascending: true)
        ]
        request.fetchLimit = limit
        
        do {
            return try context.fetch(request)
        } catch {
            print("❌ Failed to fetch words for today's session: \(error)")
            return []
        }
    }
    
    /// Creates a learning session
    func createLearningSession(words: [Word], context: NSManagedObjectContext) -> LearningSession {
        let session = LearningSession(context: context)
        session.id = UUID()
        session.date = Date()
        session.wordsReviewed = Int32(words.count)
        session.duration = 0 // Will be updated when session ends
        session.words = NSSet(array: words)
        
        return session
    }
    
    /// Updates user progress statistics
    func updateUserProgress(context: NSManagedObjectContext) {
        let request: NSFetchRequest<UserProgress> = UserProgress.fetchRequest()
        
        do {
            let progressList = try context.fetch(request)
            let progress: UserProgress
            
            if let existingProgress = progressList.first {
                progress = existingProgress
            } else {
                progress = UserProgress(context: context)
                progress.id = UUID()
                progress.dailyGoal = 200
                progress.currentStreak = 0
                progress.totalWordsLearned = 0
                progress.totalWordsReviewed = 0
            }
            
            // Update statistics
            let learnedWordsRequest: NSFetchRequest<Word> = Word.fetchRequest()
            learnedWordsRequest.predicate = NSPredicate(format: "isLearned == YES")
            
            let totalLearned = try context.count(for: learnedWordsRequest)
            progress.totalWordsLearned = Int32(totalLearned)
            
            // Update streak
            let today = Calendar.current.startOfDay(for: Date())
            if let lastStudyDate = progress.lastStudyDate {
                let lastStudyDay = Calendar.current.startOfDay(for: lastStudyDate)
                let daysDifference = Calendar.current.dateComponents([.day], from: lastStudyDay, to: today).day ?? 0
                
                if daysDifference == 1 {
                    // Consecutive day
                    progress.currentStreak += 1
                } else if daysDifference > 1 {
                    // Streak broken
                    progress.currentStreak = 1
                }
                // If daysDifference == 0, same day, don't change streak
            } else {
                // First study session
                progress.currentStreak = 1
            }
            
            progress.lastStudyDate = Date()
            
            try context.save()
            
        } catch {
            print("❌ Failed to update user progress: \(error)")
        }
    }
} 