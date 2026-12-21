//
//  ModelContext+Desfazer.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData

struct ExclusaoDesfazivel: Equatable {
    let descricao: String
    let id: UUID
    
    init(descricao: String, id: UUID = UUID()) {
        self.descricao = descricao
        self.id = id
    }
    
    var nomeDoGrupo: String {
        "\(descricao) (\(id.uuidString))"
    }
}

extension ModelContext {
    @discardableResult
    func excluirDesfazivel(_ modelo: some PersistentModel, descricao: String) -> ExclusaoDesfazivel {
        let exclusao = ExclusaoDesfazivel(descricao: descricao)
        
        delete(modelo)
        processPendingChanges()
        undoManager?.setActionName(exclusao.nomeDoGrupo)
        
        return exclusao
    }
    
    @discardableResult
    func desfazer(_ exclusao: ExclusaoDesfazivel) -> Bool {
        guard let undoManager, undoManager.canUndo,
              undoManager.undoActionName == exclusao.nomeDoGrupo else {
            return false
        }
        
        undoManager.undo()
        
        return true
    }
}
