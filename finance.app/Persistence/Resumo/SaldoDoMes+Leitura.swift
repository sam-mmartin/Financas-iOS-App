//
//  SaldoDoMes+Leitura.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData

extension SaldoDoMes {
    nonisolated enum Leitura: Equatable, Sendable {
        case valores(SaldoDoMes)
        case vazio
        case falhou
    }
    
    /// O saldo é o do Resumo (`SaldoDoResumo`): as contas mais os lançamentos sem
    /// conta. A pagar e a receber valem para todos os lançamentos do mês, com ou
    /// sem conta. O mês é lido uma vez só: o widget tem pouco tempo e pouca memória.
    @MainActor
    static func ler(mes: Mes,
                    banco: Result<ModelContainer, any Error> = Banco.tentarDeNovo(),
                    hoje: Date = .now,
                    calendario: Calendar = .current) -> Leitura {
        do {
            let contexto = ModelContext(try banco.get())
            let doMes = try LancamentosDoMes.ler(mes, em: contexto, hoje: hoje, calendario: calendario)
            let contas = try ResumoDasContas.ler(mes: mes, em: contexto)
            
            guard !doMes.vazio() || contas.temContas else {
                return .vazio
            }
            
            let todos = doMes.apuracao()
            let saldo = SaldoDoResumo(semConta: doMes.apuracao(soSemConta: true),
                                      contas: contas,
                                      aGerarNasContas: doMes.aGerarNasContas)
            
            return .valores(SaldoDoMes(saldoPrevisto: saldo.previsto,
                                       saldoRealizado: saldo.realizado,
                                       aPagar: todos.totalAPagar,
                                       aReceber: todos.totalAReceber))
        } catch {
            return .falhou
        }
    }
}
