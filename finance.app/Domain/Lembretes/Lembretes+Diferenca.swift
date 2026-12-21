//
//  Lembretes+Diferenca.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation

nonisolated extension Lembretes {
    nonisolated struct Aviso: Equatable, Sendable {
        let id: String
        let titulo: String
        let corpo: String
        let quando: Date
    }
    
    nonisolated struct Diferenca: Equatable, Sendable {
        var remover: [String] = []
        var agendar: [Aviso] = []
        var vazia: Bool {
            remover.isEmpty && agendar.isEmpty
        }
    }
    
    static func diferenca(agendados: some Sequence<Aviso>, desejados: some Sequence<Aviso>) -> Diferenca {
        let atuais = Dictionary(
            agendados.map {
                ($0.id, $0)
            },
            uniquingKeysWith: {
                primeiro, _ in primeiro
            })
        
        let desejados = Array(desejados)
        let idsDesejados = Set(desejados.map(\.id))
        
        return Diferenca(
            remover: atuais.keys.filter {
                !idsDesejados.contains($0)
            }.sorted(),
            agendar: desejados.filter {
                atuais[$0.id] != $0
            })
    }
}
