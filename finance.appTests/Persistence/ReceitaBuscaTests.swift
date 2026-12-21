//
//  ReceitaBuscaTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ReceitaBuscaTests {
    @Test func buscaRespeitaOMes() throws {
        let container = try Banco.emMemoria()
        let contexto = container.mainContext
        contexto.insert(Receita(descricao: "Salário", valor: d("7300"),
                                data: dia(2026, 3, 5), origem: .salario))
        contexto.insert(Receita(descricao: "Salário", valor: d("7300"),
                                data: dia(2026, 4, 5), origem: .salario))
        contexto.insert(Receita(descricao: "Creche", valor: d("720"),
                                data: dia(2026, 3, 8), origem: .auxilio))
        try contexto.save()

        let marco = Mes(contendo: dia(2026, 3, 15), calendario: calendarioSaoPaulo())
        let descritor = FetchDescriptor(predicate: Receita.doMes(marco, busca: "salario"))
        let resultado = try contexto.fetch(descritor)

        #expect(resultado.map(\.descricao) == ["Salário"])
    }
}
