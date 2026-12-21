//
//  ModelContext+Lote.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import OSLog

extension ModelContext {
    @discardableResult
    func gravarEmLote<Resultado>(_ corpo: () throws -> Resultado) throws -> Resultado {
        if hasChanges {
            try save()
        }
        
        undoManager?.disableUndoRegistration()
        
        defer {
            processPendingChanges()
            undoManager?.enableUndoRegistration()
        }
        
        do {
            let resultado = try corpo()
            
            if hasChanges {
                try save()
            }
            
            return resultado
        } catch {
            rollback()
            throw error
        }
    }
    
    /// Grava agora, sem esperar o salvamento automático. Se falhar, registra no log;
    /// a alteração continua pendente e o salvamento automático tenta de novo.
    @discardableResult
    func salvarAgora() -> Bool {
        guard hasChanges else { return true }

        do {
            try save()
            return true
        } catch {
            Logger.dados.error("Falha ao salvar: \(error, privacy: .public)")
            return false
        }
    }
}
