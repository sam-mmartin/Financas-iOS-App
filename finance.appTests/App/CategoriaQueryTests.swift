//
//  CategoriaQueryTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct CategoriaQueryTests {
    let container: ModelContainer
    let mercado = Categoria(nome: "Mercado", icone: "cart")

    init() throws {
        container = try Banco.emMemoria()
        let contexto = container.mainContext
        contexto.insert(Categoria(nome: "Saúde", icone: "cross.case"))
        contexto.insert(mercado)
        contexto.insert(Categoria(nome: "Moradia", icone: "house"))
        try contexto.save()
    }

    private var contexto: ModelContext { container.mainContext }

    @Test func todasEmOrdemDeNome() throws {
        #expect(try CategoriaQuery.todas(em: contexto).map(\.nome) == ["Mercado", "Moradia", "Saúde"])
    }

    @Test func porIdentificador() throws {
        let achadas = try CategoriaQuery.porIdentificadores([mercado.id], em: contexto)
        #expect(achadas.map(\.nome) == ["Mercado"])
        #expect(achadas.first?.icone == "cart")
    }

    @Test(arguments: ["saude", "SAÚ", "  saú  "])
    func porTextoSemMaiusculasNemAcentos(texto: String) throws {
        #expect(try CategoriaQuery.porTexto(texto, em: contexto).map(\.nome) == ["Saúde"])
    }

    @Test func textoVazioTrazTodas() throws {
        #expect(try CategoriaQuery.porTexto("   ", em: contexto).count == 3)
    }
}
