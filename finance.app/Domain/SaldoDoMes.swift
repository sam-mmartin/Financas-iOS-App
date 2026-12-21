//
//  SaldoDoMes.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation

nonisolated struct SaldoDoMes: Equatable, Sendable {
    let saldoPrevisto: Decimal
    let saldoRealizado: Decimal
    let aPagar: Decimal
    let aReceber: Decimal
}

nonisolated extension SaldoDoMes {
    init(_ apuracao: Apuracao) {
        self.init(saldoPrevisto: apuracao.saldoPrevisto,
                  saldoRealizado: apuracao.saldoRealizado,
                  aPagar: apuracao.totalAPagar,
                  aReceber: apuracao.totalAReceber)
    }
}
