//
//  Auxiliares.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
@testable import finance_app

func d(_ texto: String) -> Decimal {
    Decimal(string: texto, locale: Locale(identifier: "en_US_POSIX"))!
}

func calendarioSaoPaulo() -> Calendar {
    var calendario = Calendar(identifier: .gregorian)
    calendario.timeZone = TimeZone(identifier: "America/Sao_Paulo")!
    return calendario
}

func dia(_ ano: Int, _ mes: Int, _ dia: Int, hora: Int = 12, minuto: Int = 0) -> Date {
    calendarioSaoPaulo().date(from: DateComponents(year: ano, month: mes, day: dia,
                                                   hour: hora, minute: minuto))!
}

// MARK: - Atalhos que só os testes usam

extension Apuracao {
    @MainActor
    init(receitas: [Receita], despesas: [Despesa]) {
        self.init(receitas: receitas.lazy.map {
            ItemReceita(valor: $0.valor, recebida: $0.recebida)
        },
                  despesas: despesas.lazy.map {
            ItemDespesa(valor: $0.valor, paga: $0.paga)
        })
    }
}

extension CSV {
    @MainActor
    static func despesas(_ despesas: some Sequence<Despesa>, fuso: TimeZone = .current) -> String {
        gerar(tabelaDespesas(despesas, fuso: fuso))
    }

    @MainActor
    static func receitas(_ receitas: some Sequence<Receita>, fuso: TimeZone = .current) -> String {
        gerar(tabelaReceitas(receitas, fuso: fuso))
    }
}
