//
//  ProgressViewModel.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import Foundation
import CoreData
import SwiftUI

class ProgressViewModel: ObservableObject {
    
    @Published var userProgress: UserProgress?
    @Published var totalWords: Int = 0
    @Published var learnedWords: Int = 0
    @Published var wordsDueToday: Int = 0
    @Published var currentStreak: Int = 0
    @Published var dailyGoal: Int = 200
    @Published var wordsReviewedToday: Int = 0
    @Published var weeklyProgress: [Date: Int] = [:]
    
    private let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
        loadProgress()
    }
    
    /// Loads user progress and statistics
    func loadProgress() {
        loadUserProgress()
        loadWordStatistics()
        loadWeeklyProgress()
    }
    
    /// Loads the user's progress record
    private func loadUserProgress() {
        let request: NSFetchRequest<UserProgress> = UserProgress.fetchRequest()
        
        do {
            let progressList = try context.fetch(request)
            if let progress = progressList.first {
                userProgress = progress
                currentStreak = Int(progress.currentStreak)
                dailyGoal = Int(progress.dailyGoal)
                learnedWords = Int(progress.totalWordsLearned)
            }
        } catch {
            print("❌ Failed to load user progress: \(error)")
        }
    }
    
    /// Loads word statistics
    private func loadWordStatistics() {
        // Total words
        let totalRequest: NSFetchRequest<Word> = Word.fetchRequest()
        do {
            totalWords = try context.count(for: totalRequest)
        } catch {
            print("❌ Failed to count total words: \(error)")
        }
        
        // Words due for review today
        let dueRequest: NSFetchRequest<Word> = Word.fetchRequest()
        dueRequest.predicate = NSPredicate(format: "nextReviewDate <= %@ OR nextReviewDate == nil", Date() as NSDate)
        do {
            wordsDueToday = try context.count(for: dueRequest)
        } catch {
            print("❌ Failed to count words due today: \(error)")
        }
        
        // Words reviewed today
        let today = Calendar.current.startOfDay(for: Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
        
        let sessionRequest: NSFetchRequest<LearningSession> = LearningSession.fetchRequest()
        sessionRequest.predicate = NSPredicate(format: "date >= %@ AND date < %@", today as NSDate, tomorrow as NSDate)
        
        do {
            let todaySessions = try context.fetch(sessionRequest)
            wordsReviewedToday = todaySessions.reduce(0) { $0 + Int($1.wordsReviewed) }
        } catch {
            print("❌ Failed to count words reviewed today: \(error)")
        }
    }
    
    /// Loads weekly progress data
    private func loadWeeklyProgress() {
        let calendar = Calendar.current
        let today = Date()
        
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                let startOfDay = calendar.startOfDay(for: date)
                let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) ?? startOfDay
                
                let request: NSFetchRequest<LearningSession> = LearningSession.fetchRequest()
                request.predicate = NSPredicate(format: "date >= %@ AND date < %@", startOfDay as NSDate, endOfDay as NSDate)
                
                do {
                    let sessions = try context.fetch(request)
                    let wordsReviewed = sessions.reduce(0) { $0 + Int($1.wordsReviewed) }
                    weeklyProgress[startOfDay] = wordsReviewed
                } catch {
                    print("❌ Failed to load progress for \(date): \(error)")
                }
            }
        }
    }
    
    /// Gets the completion percentage for today's goal
    var dailyGoalProgress: Double {
        guard dailyGoal > 0 else { return 0.0 }
        return min(Double(wordsReviewedToday) / Double(dailyGoal), 1.0)
    }
    
    /// Gets the overall learning progress percentage
    var overallProgress: Double {
        guard totalWords > 0 else { return 0.0 }
        return Double(learnedWords) / Double(totalWords)
    }
    
    /// Gets the percentage of words due for review
    var reviewProgress: Double {
        guard totalWords > 0 else { return 0.0 }
        return Double(wordsDueToday) / Double(totalWords)
    }
    
    /// Gets the average words per day
    var averageWordsPerDay: Int {
        let request: NSFetchRequest<LearningSession> = LearningSession.fetchRequest()
        
        do {
            let sessions = try context.fetch(request)
            let totalWords = sessions.reduce(0) { $0 + Int($1.wordsReviewed) }
            let totalDays = max(sessions.count, 1)
            return totalWords / totalDays
        } catch {
            print("❌ Failed to calculate average words per day: \(error)")
            return 0
        }
    }
    
    /// Gets the longest streak
    var longestStreak: Int {
        // This would need to be calculated from historical data
        // For now, return current streak as placeholder
        return currentStreak
    }
    
    /// Gets the estimated completion date for all words
    var estimatedCompletionDate: Date? {
        guard averageWordsPerDay > 0 else { return nil }
        
        let remainingWords = totalWords - learnedWords
        let daysToComplete = remainingWords / averageWordsPerDay
        
        return Calendar.current.date(byAdding: .day, value: daysToComplete, to: Date())
    }
    
    /// Gets the weekly progress data for charts
    func getWeeklyProgressData() -> [(date: Date, words: Int)] {
        return weeklyProgress.map { (date: $0.key, words: $0.value) }
            .sorted { $0.date < $1.date }
    }
    
    /// Updates the daily goal
    func updateDailyGoal(_ newGoal: Int) {
        dailyGoal = newGoal
        
        if let progress = userProgress {
            progress.dailyGoal = Int32(newGoal)
            
            do {
                try context.save()
            } catch {
                print("❌ Failed to save daily goal: \(error)")
            }
        }
    }
    
    /// Gets achievement badges based on progress
    func getAchievements() -> [Achievement] {
        var achievements: [Achievement] = []
        
        // First word learned
        if learnedWords >= 1 {
            achievements.append(Achievement(title: "First Steps", description: "Learned your first word", icon: "star.fill"))
        }
        
        // 100 words learned
        if learnedWords >= 100 {
            achievements.append(Achievement(title: "Century", description: "Learned 100 words", icon: "100.circle.fill"))
        }
        
        // 1000 words learned
        if learnedWords >= 1000 {
            achievements.append(Achievement(title: "Millennium", description: "Learned 1000 words", icon: "1000.circle.fill"))
        }
        
        // 7-day streak
        if currentStreak >= 7 {
            achievements.append(Achievement(title: "Week Warrior", description: "7-day learning streak", icon: "flame.fill"))
        }
        
        // 30-day streak
        if currentStreak >= 30 {
            achievements.append(Achievement(title: "Monthly Master", description: "30-day learning streak", icon: "crown.fill"))
        }
        
        return achievements
    }
}

// Achievement model
struct Achievement: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let icon: String
} 