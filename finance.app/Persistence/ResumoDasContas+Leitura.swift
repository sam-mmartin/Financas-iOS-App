//
//  ResumoDasContas+Leitura.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData

extension ResumoDasContas {
    /// Todas as contas no mês, em ordem de nome (e tipo, no empate). Os movimentos
    /// vêm de uma vez (`movimentosPorConta`): o custo não cresce com o número de contas.
    @MainActor
    static func ler(mes: Mes, em contexto: ModelContext) throws -> ResumoDasContas {
        let contas = try contexto.fetch(FetchDescriptor<Conta>(sortBy: [SortDescriptor(\.nome),
                                                                       SortDescriptor(\.tipoRaw)]))
        
        guard !contas.isEmpty else {
            return ResumoDasContas(linhas: [])
        }
        
        let movimentos = try SaldoMensalDaConta.movimentosPorConta(em: contexto)
        
        return ResumoDasContas(linhas: contas.map {
            Linha(id: $0.id,
                  nome: $0.nome,
                  tipo: $0.tipo,
                  saldo: SaldoMensalDaConta(mes: mes,
                                            inicial: $0.saldoInicial,
                                            movimentos: movimentos[$0.id] ?? []))
        })
    }
}
