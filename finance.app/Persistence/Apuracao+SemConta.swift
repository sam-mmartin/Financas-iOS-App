//
//  Apuracao+SemConta.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation

extension Apuracao {
    /// O mês só com os lançamentos sem conta. Os que têm conta entram pelo saldo
    /// da conta (comum) ou ficam de fora (cartão).
    @MainActor
    static func semConta(receitas: [Receita], despesas: [Despesa]) -> Apuracao {
        Apuracao(receitas: receitas.lazy
                    .filter { $0.conta == nil }
                    .map { ItemReceita(valor: $0.valor, recebida: $0.recebida) },
                 despesas: despesas.lazy
                    .filter { $0.conta == nil }
                    .map { ItemDespesa(valor: $0.valor, paga: $0.paga) })
    }
}

