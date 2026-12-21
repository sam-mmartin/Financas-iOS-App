//
//  SaldoDoResumo.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation

/// O saldo do Resumo: o das contas (com o que sobrou do mês anterior) mais o
/// resultado do mês dos lançamentos sem conta. Sem contas, é o mesmo saldo de
/// antes, só com receitas e despesas do mês.
nonisolated struct SaldoDoResumo: Equatable, Sendable {
    let previsto: Decimal
    let realizado: Decimal
    
    /// - Parameters:
    ///   - semConta: o mês só com os lançamentos sem conta.
    ///   - contas: as contas no mês.
    ///   - aGerarNasContas: despesas de recorrências com conta que ainda não
    ///     foram geradas no mês (só o widget as conhece).
    init(semConta: Apuracao, contas: ResumoDasContas?, aGerarNasContas: Decimal = 0) {
        previsto = semConta.saldoPrevisto + (contas?.disponivelPrevisto ?? 0) - aGerarNasContas
        realizado = semConta.saldoRealizado + (contas?.disponivel ?? 0)
    }
}
