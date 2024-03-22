// ModelContext.swift

import SwiftUI
import SwiftData

extension ModelContext {
    func saveIfNeeded() {
        guard hasChanges else { return }
        do {
            try save()
        } catch {
            print("saving: \(error)")
        }
    }
    
    func add(model: some PersistentModel) {
        withAnimation {
            insert(model)
            saveIfNeeded()
        }
    }
    
    func edit<Model: PersistentModel>(model: Model, _ block: (Model) -> Void) {
        withAnimation {
            block(model)
            saveIfNeeded()
        }
    }
    
    func delete(model: some PersistentModel) {
        withAnimation {
            delete(model)
            saveIfNeeded()
        }
    }
    
    func delete(models: [some PersistentModel]) {
        withAnimation {
            models.forEach { delete($0) }
            saveIfNeeded()
        }
    }
}
