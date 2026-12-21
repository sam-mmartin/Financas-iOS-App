//
//  ContaQueryTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ContaQueryTests {
    let container: ModelContainer
    let cartao = Conta(nome: "Nubank", tipo: .investimento)

    init() throws {
        container = try Banco.emMemoria()
        let contexto = container.mainContext
        contexto.insert(Conta(nome: "Poupança", tipo: .poupanca))
        contexto.insert(cartao)
        contexto.insert(Conta(nome: "Carteira", tipo: .carteira))
        try contexto.save()
    }

    private var contexto: ModelContext { container.mainContext }

    @Test func todasEmOrdemDeNome() throws {
        #expect(try ContaQuery.todas(em: contexto).map(\.nome) == ["Carteira", "Nubank", "Poupança"])
    }

    @Test func porIdentificadorComTipoEIcone() throws {
        let achadas = try ContaQuery.porIdentificadores([cartao.id], em: contexto)
        
        #expect(achadas.map(\.nome) == ["Nubank"])
        #expect(achadas.first?.tipo == "Investimento")
        #expect(achadas.first?.icone == "chart.line.uptrend.xyaxis")
    }

    @Test(arguments: ["poupanca", "POUP", "  poup  "])
    func porTextoSemMaiusculasNemAcentos(texto: String) throws {
        #expect(try ContaQuery.porTexto(texto, em: contexto).map(\.nome) == ["Poupança"])
    }

    @Test func textoVazioTrazTodas() throws {
        #expect(try ContaQuery.porTexto("   ", em: contexto).count == 3)
    }
}
