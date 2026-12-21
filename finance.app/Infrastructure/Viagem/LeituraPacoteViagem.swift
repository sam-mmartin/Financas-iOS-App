//
//  LeituraPacoteViagem.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import ContratoViagemFinancas

nonisolated enum LeituraPacoteViagem {
    @concurrent
    static func ler(_ url: URL) async throws -> PacoteDespesasViagem {
        let acessou = url.startAccessingSecurityScopedResource()

        defer {
            if acessou {
                url.stopAccessingSecurityScopedResource()
            }
        }

        return try PacoteDespesasViagem.decodificar(Data(contentsOf: url))
    }
}
