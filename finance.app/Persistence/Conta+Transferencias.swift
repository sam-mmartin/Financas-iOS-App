//
//  Conta+Transferencias.swift
//  finance.app
//
//  Created by Samuel on 20/12/26.
//
import Foundation
import SwiftData

extension Conta {
    /// As transferências em que a conta é origem ou destino.
    @MainActor
    func transferencias(em contexto: ModelContext) throws -> [Transferencia] {
        let id = self.id
        return try contexto.fetch(FetchDescriptor<Transferencia>(predicate: #Predicate {
            $0.origemID == id || $0.destinoID == id
        }))
    }
    
    /// Exclui a conta e as transferências dela, para que nenhuma transferência
    /// aponte para uma conta que não existe. Os lançamentos ficam, sem conta.
    /// Não salva o contexto.
    @MainActor
    func excluir(em contexto: ModelContext) throws {
        for transferencia in try transferencias(em: contexto) {
            contexto.delete(transferencia)
        }
        
        contexto.delete(self)
    }
}

extension Transferencia {
    /// A frase a mais na confirmação de excluir uma conta. `nil` sem transferências.
    static func avisoAoExcluirConta(quantidade: Int) -> String? {
        switch quantidade {
        case 0:
            nil
        case 1:
            "A transferência dela também será apagada, e o saldo da outra conta muda."
        default:
            "As \(quantidade) transferências dela também serão apagadas, e o saldo das outras contas muda."
        }
    }
}

extension UsosConta {
    /// O aviso da exclusão com a frase das transferências, quando houver.
    func aviso(comTransferencias quantidade: Int) -> String {
        [aviso, Transferencia.avisoAoExcluirConta(quantidade: quantidade)]
            .compactMap { $0 }
            .joined(separator: " ")
    }
}

