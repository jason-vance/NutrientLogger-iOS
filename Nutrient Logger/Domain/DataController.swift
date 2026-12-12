//
//  DataController.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 1/16/26.
//

import SwiftData
import Foundation
import CoreData
import Combine

@MainActor
class DataController: ObservableObject {

    nonisolated static let isScreenshots = ProcessInfo.processInfo.arguments.contains("-screenshots")

    static let shared = DataController()

    let container: ModelContainer

    @Inject private var remoteDatabase: RemoteDatabase
    private var cancellables = Set<AnyCancellable>()
    var onNutrientsUpdated: (([String: Double], Date) -> Void)?
    /// Called after today's totals change, with today's foods: the Apple Watch gets its new numbers
    /// from here. Set by the app; the widget extension leaves it nil.
    var onTodayUpdated: ((NutrientDataAggregator) -> Void)?

    init() {
        let schema = Schema([
            ConsumedFood.self,
            RecentSearch.self,
            Meal.self,
            DailySummary.self,
            WeightEntry.self,
            BodyFatEntry.self,
            WaistEntry.self,
            WaterEntry.self
        ])

        do {
            if Self.isScreenshots {
                let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                container = try ModelContainer(for: schema, configurations: [config])
            } else {
                container = try Self.createPersistentContainer(schema: schema)
            }
        } catch {
            fatalError("Failed to configure SwiftData container: \(error)")
        }
    }

    private static func createPersistentContainer(schema: Schema) throws -> ModelContainer {
        let fileManager = FileManager.default

        let oldStoreURL = fileManager
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("default.store")

        let groupURL = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: "group.com.jasonsapps.NutrientLogger")?
            .appendingPathComponent("default.store")

        guard let oldStoreURL, let groupURL else {
            throw NSError(domain: "DataController", code: 0, userInfo: nil)
        }

        let oldStoreExists = fileManager.fileExists(atPath: oldStoreURL.path)
        let groupStoreExists = fileManager.fileExists(atPath: groupURL.path)
        if oldStoreExists && !groupStoreExists {
            print("Migration: Old store found. Moving to App Group...")
            do {
                try migrateStore(from: oldStoreURL, to: groupURL)
            } catch {
                print("Migration Failed: \(error)")
            }
        }

        let config = ModelConfiguration(schema: schema, url: groupURL)
        return try ModelContainer(for: schema, configurations: [config])
    }
    
    func updateDailySummary() {
        let today = SimpleDate.today
        let descriptor = FetchDescriptor<ConsumedFood>(
            predicate: #Predicate { $0.dateLogged == today }
        )
        let consumedFoods = (try? container.mainContext.fetch(descriptor)) ?? []
        
        let foodItems = consumedFoods
            .compactMap { consumedFood in
                do {
                    var food = try remoteDatabase.getFood(String(consumedFood.fdcId))
                    food = try food?.applyingPortion(consumedFood.portion)
                    food?.dateLogged = consumedFood.dateLogged
                    food?.mealTime = consumedFood.mealTime
                    return food
                } catch {
                    print("Failed to fetch food with id \(consumedFood.fdcId): \(error)")
                }
                return nil
            }
        
        let aggregator = NutrientDataAggregator(foodItems)
        let waterGrams = aggregator.waterCups * 237
        saveTodaysSummary(
            calories: aggregator.calories,
            protein: aggregator.protein,
            carbs: aggregator.carbs,
            fat: aggregator.fat,
            waterGrams: waterGrams
        )

        var nutrientTotals: [String: Double] = [:]
        for (fdcNumber, pairs) in aggregator.nutrientsByNutrientNumber {
            if let combined = NutrientDataAggregator.combineNutrients(pairs.map(\.nutrient)) {
                nutrientTotals[fdcNumber] = combined.amount
            }
        }
        onNutrientsUpdated?(nutrientTotals, .now)
        onTodayUpdated?(aggregator)
    }

    /// Keeps one summary, today's, updated in place. Older ones are deleted: the widget only
    /// shows today's, and before 4.8 a new one was added after every log.
    private func saveTodaysSummary(calories: Double, protein: Double, carbs: Double, fat: Double, waterGrams: Double) {
        let context = container.mainContext
        let today = DailySummary.storageDate(for: .now)
        let existing = (try? context.fetch(FetchDescriptor<DailySummary>(predicate: #Predicate { $0.date == today })))?.first
        if let existing {
            existing.calories = calories
            existing.protein = protein
            existing.carbs = carbs
            existing.fat = fat
            existing.waterGrams = waterGrams
        } else {
            context.insert(DailySummary(
                date: today,
                calories: calories,
                protein: protein,
                carbs: carbs,
                fat: fat,
                waterGrams: waterGrams
            ))
        }
        try? context.delete(model: DailySummary.self, where: #Predicate { $0.date != today })
        try? context.save()
    }
        
    
    /// Helper to move the main DB file plus the write-ahead logs (.wal / .shm)
    private static func migrateStore(from sourceURL: URL, to destinationURL: URL) throws {
        let fileManager = FileManager.default
        
        // Helper to move a single file if it exists
        func moveFile(extension: String) throws {
            let source = URL(string: sourceURL.absoluteString + "-\(`extension`)")!
            let dest = URL(string: destinationURL.absoluteString + "-\(`extension`)")!
            
            // The .store file has no extra extension, handle that case
            let realSource = `extension`.isEmpty ? sourceURL : source
            let realDest = `extension`.isEmpty ? destinationURL : dest

            if fileManager.fileExists(atPath: realSource.path) {
                try fileManager.moveItem(at: realSource, to: realDest)
                print("Moved: \(realSource.lastPathComponent)")
            } else {
                print("Didn't Move: \(source.lastPathComponent) - it didn't exist")
            }
        }

        // Move the 3 key files
        try moveFile(extension: "")      // The main .store file
        try moveFile(extension: "wal")   // Write-Ahead Log
        try moveFile(extension: "shm")   // Shared Memory file
    }
}
