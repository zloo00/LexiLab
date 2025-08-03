//
//  ProgressView.swift
//  LexiLab
//
//  Created by Алуа Жолдыкан on 03.08.2025.
//

import SwiftUI

struct ProgressView: View {
    @ObservedObject var viewModel: ProgressViewModel
    @State private var showDailyGoalSheet = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header stats
                    headerStatsView
                    
                    // Daily goal progress
                    dailyGoalView
                    
                    // Learning progress
                    learningProgressView
                    
                    // Weekly chart
                    weeklyChartView
                    
                    // Achievements
                    achievementsView
                    
                    // Streak info
                    streakView
                }
                .padding()
            }
            .navigationTitle("Progress")
            .navigationBarTitleDisplayMode(.large)
            .refreshable {
                viewModel.loadProgress()
            }
        }
    }
    
    private var headerStatsView: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            StatCard(
                title: "Total Words",
                value: "\(viewModel.totalWords)",
                icon: "book.fill",
                color: .blue
            )
            
            StatCard(
                title: "Learned",
                value: "\(viewModel.learnedWords)",
                icon: "checkmark.circle.fill",
                color: .green
            )
            
            StatCard(
                title: "Due Today",
                value: "\(viewModel.wordsDueToday)",
                icon: "clock.fill",
                color: .orange
            )
        }
    }
    
    private var dailyGoalView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Daily Goal")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button("Edit") {
                    showDailyGoalSheet = true
                }
                .font(.caption)
                .foregroundColor(.blue)
            }
            
            VStack(spacing: 8) {
                HStack {
                    Text("\(viewModel.wordsReviewedToday) / \(viewModel.dailyGoal)")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Spacer()
                    
                    Text("\(Int(viewModel.dailyGoalProgress * 100))%")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                ProgressView(value: viewModel.dailyGoalProgress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .sheet(isPresented: $showDailyGoalSheet) {
            DailyGoalSheet(viewModel: viewModel)
        }
    }
    
    private var learningProgressView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Learning Progress")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 8) {
                HStack {
                    Text("Overall Progress")
                        .font(.subheadline)
                    
                    Spacer()
                    
                    Text("\(Int(viewModel.overallProgress * 100))%")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                
                ProgressView(value: viewModel.overallProgress)
                    .progressViewStyle(LinearProgressViewStyle(tint: .green))
                
                if let completionDate = viewModel.estimatedCompletionDate {
                    Text("Estimated completion: \(completionDate, style: .date)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var weeklyChartView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This Week")
                .font(.headline)
                .fontWeight(.semibold)
            
            let weeklyData = viewModel.getWeeklyProgressData()
            
            if !weeklyData.isEmpty {
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(weeklyData, id: \.date) { data in
                        VStack {
                            Text("\(data.words)")
                                .font(.caption)
                                .fontWeight(.semibold)
                            
                            Rectangle()
                                .fill(Color.blue)
                                .frame(height: max(20, CGFloat(data.words) * 2))
                                .cornerRadius(4)
                            
                            Text(formatDay(data.date))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(height: 100)
            } else {
                Text("No data available")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(height: 100)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var achievementsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Achievements")
                .font(.headline)
                .fontWeight(.semibold)
            
            let achievements = viewModel.getAchievements()
            
            if !achievements.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    ForEach(achievements) { achievement in
                        AchievementCard(achievement: achievement)
                    }
                }
            } else {
                Text("Complete your first learning session to earn achievements!")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private var streakView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Learning Streak")
                .font(.headline)
                .fontWeight(.semibold)
            
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundColor(.orange)
                    .font(.title2)
                
                VStack(alignment: .leading) {
                    Text("\(viewModel.currentStreak) days")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Current streak")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Text("\(viewModel.longestStreak)")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Longest streak")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func formatDay(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter.string(from: date)
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct AchievementCard: View {
    let achievement: Achievement
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: achievement.icon)
                .font(.title2)
                .foregroundColor(.yellow)
            
            Text(achievement.title)
                .font(.caption)
                .fontWeight(.semibold)
                .multilineTextAlignment(.center)
            
            Text(achievement.description)
                .font(.caption2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

struct DailyGoalSheet: View {
    @ObservedObject var viewModel: ProgressViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var newGoal: String = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Set Daily Goal")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("How many words do you want to learn each day?")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                
                TextField("Daily goal", text: $newGoal)
                    .keyboardType(.numberPad)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .onAppear {
                        newGoal = String(viewModel.dailyGoal)
                    }
                
                Button("Save") {
                    if let goal = Int(newGoal), goal > 0 {
                        viewModel.updateDailyGoal(goal)
                        dismiss()
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(12)
                .disabled(Int(newGoal) == nil || Int(newGoal) ?? 0 <= 0)
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    ProgressView(viewModel: ProgressViewModel(context: PersistenceController.preview.container.viewContext))
} 