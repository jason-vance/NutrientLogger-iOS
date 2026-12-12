//
//  BundledFdcDatabase.swift
//  Nutrient Logger
//
//  Created by Jason Vance on 4/6/25.
//

import Foundation

class BundledFdcDatabase: RemoteDatabase {
    private static let portion_QuantityNotSpecified = "Quantity not specified"
    private static let portion_DefaultAmount: Double = 1
    
    private static let supportingDataDbName = "fdc_supporting_data.db"
    private static let legacyDbName = "fdc_legacy.db"
    private static let surveyDbName = "fdc_survey.db"

    private static var dbDir: URL {
        FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask)
            .first!
    }

    private let legacyData: FdcSearchableFoodDatabase!
    private let surveyData: FdcSearchableFoodDatabase!
    private let supportingData: FdcSupportingDataDatabase!
    
    private var cache: [Int: FoodItem] = [:]
    /// Foods are read on the main thread and in background tasks (onboarding's usual-day check),
    /// so the cache is locked. The SQLite connections serialize their own access.
    private let cacheLock = NSLock()

    public init() async throws {
        try await BundledFdcDatabase.transferDbFileIfNecessary(BundledFdcDatabase.legacyDbName)
        try await BundledFdcDatabase.transferDbFileIfNecessary(BundledFdcDatabase.surveyDbName)
        try await BundledFdcDatabase.transferDbFileIfNecessary(BundledFdcDatabase.supportingDataDbName)

        let dir = BundledFdcDatabase.dbDir
        legacyData = try await FdcSearchableFoodDatabase(dbPath: dir.appendingPathComponent(BundledFdcDatabase.legacyDbName))
        surveyData = try await FdcSearchableFoodDatabase(dbPath: dir.appendingPathComponent(BundledFdcDatabase.surveyDbName))
        supportingData = try FdcSupportingDataDatabase(dbPath: dir.appendingPathComponent(BundledFdcDatabase.supportingDataDbName))
    }

    private static func transferDbFileIfNecessary(_ dbName: String) async throws {
        _ = try await Task.init(priority: .userInitiated) {
            let dir = BundledFdcDatabase.dbDir
            let toURL = dir.appendingPathComponent(dbName)
            let defaults = UserDefaults.standard
            let versionKey = BundledDatabaseVersion.key(for: dbName)
            let bundledVersion = BundledDatabaseVersion.current[dbName] ?? BundledDatabaseVersion.unversioned
            let fileExists = FileManager().fileExists(atPath: toURL.path)
            guard BundledDatabaseVersion.needsCopy(
                fileExists: fileExists,
                installedVersion: defaults.object(forKey: versionKey) as? Int,
                bundledVersion: bundledVersion
            ) else { return }

            // An older copy is replaced whole, along with SQLite's side files. The search index
            // lives in the copy too and is rebuilt the first time it's opened.
            if fileExists {
                for suffix in ["", "-wal", "-shm", "-journal"] {
                    try? FileManager.default.removeItem(atPath: toURL.path + suffix)
                }
            }

            // On a fresh install the Application Support directory doesn't exist yet, and
            // copyItem won't create intermediate directories — so create it first. Without this
            // the copy fails with a misleading "file doesn't exist" (ENOENT on the destination).
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

            let fromURL = Bundle.main.url(forResource: dbName, withExtension: nil)
            try FileManager().copyItem(at: fromURL!, to: toURL)
            defaults.set(bundledVersion, forKey: versionKey)
        }.value
    }

    public func getFood(_ foodId: String) throws -> FoodItem? {
        guard let foodIdInt = Int(foodId) else {
            return nil
        }
        
        if let cached = cacheLock.withLock({ cache[foodIdInt] }) {
            return cached
        }

        var food: FoodItem?
        if let legacyFood = try legacyData.getFood(foodIdInt) {
            food = try makeFoodItem(legacyFood)
        }

        if let surveyFood = try surveyData.getFood(foodIdInt) {
            food = try makeFoodItem(surveyFood)
        }

        if let food {
            cacheLock.withLock { cache[foodIdInt] = food }
        }
        return food
    }

    private func makeFoodItem(_ food: FdcFood) throws -> FoodItem {
        let nutrientLinks = try getNutrientLinks(food.fdcId)
        let nutrients = try supportingData.getNutrients(nutrientLinks)

        var group = FdcNutrientGroupMapper.makeGroupNutrient(FdcNutrientGroupMapper.GroupNumber_Other)
        group.nutrients = nutrientsFrom(nutrients)

        var groups = [NutrientGroup]()
        groups.append(group)

        var item = FoodItem(
            fdcId: food.fdcId,
            name: food.description,
            fdcType: food.dataType,
            nutrientGroups: groups,
            gramWeight: 100
        )
        item.zeroNutrientNumbers = Self.zeroNutrientNumbers(nutrients)
        return item
    }

    /// The nutrients a food lists as 0. `nutrientsFrom` drops them, but the gap check needs to know
    /// they were measured, or a day with no B12 at all never reads as low on B12.
    static func zeroNutrientNumbers(_ nutrients: [FdcNutrientLink:FdcNutrient]) -> Set<String> {
        Set(nutrients.filter { link, _ in link.amount == 0 }.map { _, nutrient in nutrient.nutrientNumber })
    }

    private func nutrientsFrom(_ nutrients: [FdcNutrientLink:FdcNutrient]) -> [Nutrient] {
        var rv = [Nutrient]()

        for (link, nutrient) in nutrients {
            if (link.amount == 0) {
                continue
            }

            rv.append(FdcNutrientGroupMapper.makeNutrient(nutrient, link.amount))
        }

        return rv
    }

    private func getNutrientLinks(_ foodId: Int) throws -> [FdcNutrientLink] {
        let legacyLinks = try legacyData.getNutrientLinks(foodId)
        if (!legacyLinks.isEmpty) {
            return legacyLinks
        }

        let surveyLinks = try surveyData.getNutrientLinks(foodId)
        if (!surveyLinks.isEmpty) {
            return surveyLinks
        }

        return []
    }

    public func getPortions(_ food: FoodItem) throws -> [Portion] {
        let legacyPortions = try legacyData.getPortions(food.fdcId)
        if (!legacyPortions.isEmpty) {
            return BundledFdcDatabase.makePortions(legacyPortions)
        }

        let surveyPortions = try surveyData.getPortions(food.fdcId)
        if (!surveyPortions.isEmpty) {
            return BundledFdcDatabase.makePortions(surveyPortions)
        }

        return BundledFdcDatabase.makePortions()
    }

    private static func makePortions(_ portions: [FdcPortion] = []) -> [Portion] {
        var rv = [Portion]()
        
        for portion in portions {
            if (portion_QuantityNotSpecified == portion.description) {
                continue
            }

            rv.append(portionFrom(portion))
        }

        rv.append(Portion.defaultPortion)
        return rv
    }

    public static func portionFrom(_ portion: FdcPortion) -> Portion {
        let amountStr = portion.description?.split(separator: " ").first
        let parsedAmount = amountStr != nil ? Double(amountStr!) : nil
        // A stored amount of 0 (a few legacy rows) means one, like a missing amount.
        let storedAmount = portion.amount.flatMap { $0 > 0 ? $0 : nil }
        let amount = parsedAmount ?? storedAmount ?? portion_DefaultAmount

        let portionDesc = portion.description
        var description = (portionDesc == nil || portionDesc!.isEmpty) ? portion.modifier! : portionDesc!
        if (parsedAmount != nil) {
            description = String(description.dropFirst(amountStr!.count + 1))
        }

        let gramWeight = portion.gramWeight / amount
        
        return Portion(
            name: description,
            amount: amount,
            gramWeight: gramWeight
        )
    }

    public func search(_ query: String) throws -> [FdcSearchableFood] {
        let tokens = FtsQueryGenerator.tokenize(query)
        let results = FoodSearchRanker.rank(try unrankedSearch(query), tokens: tokens)

        let leads = try EverydayFoodNames.leadingDescriptions(for: query).compactMap { try food(named: $0) }
        return EverydayFoodNames.withLeads(leads, before: results)
    }

    private func food(named description: String) throws -> FdcSearchableFood? {
        try unrankedSearch(description).first { $0.description.caseInsensitiveCompare(description) == .orderedSame }
    }

    private func unrankedSearch(_ query: String) throws -> [FdcSearchableFood] {
        let prefixQuery = FtsQueryGenerator.generateFrom(query)
        let exactQuery = FtsQueryGenerator.generateExactFrom(query)
        let phraseQuery = FtsQueryGenerator.generatePhraseFrom(query)

        var foods = [FdcSearchableFood]()
        foods.append(contentsOf: try legacyData.search(
            prefixQuery: prefixQuery,
            exactQuery: exactQuery,
            phraseQuery: phraseQuery
        ))
        foods.append(contentsOf: try surveyData.search(
            prefixQuery: prefixQuery,
            exactQuery: exactQuery,
            phraseQuery: phraseQuery
        ))

        var seen = Set<Int>()
        return foods.filter { seen.insert($0.fdcId).inserted }
    }

    // Built on first use from every food name, so typos can be matched to real words.
    private var spellCorrector: SearchSpellCorrector?
    private let spellCorrectorLock = NSLock()

    private func getSpellCorrector() throws -> SearchSpellCorrector {
        spellCorrectorLock.lock()
        defer { spellCorrectorLock.unlock() }
        if let spellCorrector { return spellCorrector }
        let names = try legacyData.allFoodNames() + surveyData.allFoodNames()
        let corrector = SearchSpellCorrector(foodNames: names)
        spellCorrector = corrector
        return corrector
    }

    // A rewritten query for when the user's words find nothing: synonyms ("coke" -> "soft drink cola",
    // "cold brew" -> "iced coffee brewed") and typo fixes ("brocoli" -> "broccoli"). Nil when there's
    // nothing to change.
    public func correctedQuery(for query: String) -> String? {
        if let phrase = FtsQueryGenerator.phraseSynonyms[EverydayFoodNames.key(for: query)] {
            return phrase
        }
        guard let corrector = try? getSpellCorrector() else { return nil }
        var changed = false
        let rewritten = FtsQueryGenerator.tokenize(query).map { token -> String in
            if let synonym = FtsQueryGenerator.synonyms[token.lowercased()] {
                changed = true
                return synonym
            }
            if let fixed = corrector.correct(token) {
                changed = true
                return fixed
            }
            return token
        }
        let joined = rewritten.filter { !$0.isEmpty }.joined(separator: " ")
        return changed && !joined.isEmpty ? joined : nil
    }

    // For a search that found nothing even after correction: the foods it names, each searched on
    // its own ("bagel with cream cheese" -> bagel, cream cheese). See `SearchQuerySplitter`.
    public func searchParts(for query: String) -> [SearchQueryPart] {
        SearchQuerySplitter.parts(of: query) { [self] candidate in
            if let count = try? unrankedSearch(candidate).count, count > 0 {
                return (candidate, count)
            }
            if let corrected = correctedQuery(for: candidate),
               let count = try? unrankedSearch(corrected).count, count > 0 {
                return (corrected, count)
            }
            return nil
        }
    }

    public func searchSimilar(productName: String, brand: String?, limit: Int) throws -> [FdcSearchableFood] {
        let cleaned = FtsQueryGenerator.cleanProductName(productName, brand: brand)
        let orQuery = FtsQueryGenerator.generateOrFrom(cleaned)
        guard !orQuery.isEmpty else { return [] }

        var foods = [FdcSearchableFood]()
        foods.append(contentsOf: try legacyData.searchOr(query: orQuery, limit: limit))
        foods.append(contentsOf: try surveyData.searchOr(query: orQuery, limit: limit))

        var seen = Set<Int>()
        foods = foods.filter { seen.insert($0.fdcId).inserted }

        let tokens = FtsQueryGenerator.tokenize(cleaned)
        let ranked = FoodSearchRanker.rank(foods, tokens: tokens)
        return Array(ranked.prefix(limit))
    }

    func getNutrient(withId nutrientId: String) -> Nutrient? {
        guard let fdcNutrient = try? supportingData.getNutrient(nutrientId) else { return nil }
        return FdcNutrientGroupMapper.makeNutrient(fdcNutrient)
    }

    public func getAllNutrientsLinkedToFoods() throws -> [Nutrient] {
        let legacyCounts = try legacyData.countFoodsContainingNutrients()
        let surveyCounts = try surveyData.countFoodsContainingNutrients()

        let nutrients = try supportingData.getAllNutrients()
        
        return nutrients
            .filter { nutrient in
                (legacyCounts.keys.contains(nutrient.id) && legacyCounts[nutrient.id]!.count > 0)
                || (surveyCounts.keys.contains(nutrient.id) && surveyCounts[nutrient.id]!.count > 0)
            }
            .map { FdcNutrientGroupMapper.makeNutrient($0) }
    }

    public func getAllNutrients() throws -> [Nutrient] {
        let nutrients = try supportingData.getAllNutrients()
        return nutrients.map { FdcNutrientGroupMapper.makeNutrient($0) }
    }

    public func getFoodsContainingNutrient(_ nutrient: Nutrient) throws -> [NutrientFoodPair] {
        var pairs = [FdcNutrientFoodPair]()
        pairs.append(contentsOf: try surveyData.getFoodsContainingNutrient(nutrient))
        pairs.append(contentsOf: try legacyData.getFoodsContainingNutrient(nutrient))

        let nut = try supportingData.getNutrient(nutrient.fdcNumber)
        
        return pairs.sorted {
            $0.nutrientLink.amount > $1.nutrientLink.amount
        }.map { pair in
            let rvNut = FdcNutrientGroupMapper.makeNutrient(nut!, pair.nutrientLink.amount)
            let rvFood = FoodItem(
                fdcId: pair.food.fdcId,
                name: pair.food.description,
                fdcType: pair.food.dataType,
                gramWeight: 100,
                portionName: "Grams",
                amount: 100
            )
            return NutrientFoodPair(nutrient: rvNut, food: rvFood)
        }
    }
}
