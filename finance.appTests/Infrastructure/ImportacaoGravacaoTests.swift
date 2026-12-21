//
//  ImportacaoGravacaoTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct ImportacaoGravacaoTests {
    let fuso = TimeZone(identifier: "America/Sao_Paulo")!
    let container: ModelContainer

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    /// Uma despesa por categoria informada, na ordem.
    private func lote(categorias: [String]) throws -> Importacao.Lote {
        let linhas = categorias.enumerated().map { indice, nome in
            "D\(indice),1,2026-03-01,pix,\(CSV.campo(nome))\r\n"
        }.joined()
        let texto = "descricao,valor,data,forma_pagamento,categoria\r\n" + linhas
        return try Importacao.ler([("d.csv", texto)], fuso: fuso)
    }

    @Test func grafiasDiferentesViramUmaCategoria() throws {
        try Importacao.gravar(try lote(categorias: ["Mercado", "mercado", "MERCADO"]), em: contexto)

        let categorias = try contexto.fetch(FetchDescriptor<Categoria>())
        #expect(categorias.map(\.nome) == ["Mercado"])        // vale a primeira grafia
        #expect(categorias.first?.despesas?.count == 3)
    }

    @Test func categoriaExistenteComOutraGrafiaEhReaproveitada() throws {
        contexto.insert(Categoria(nome: "Mercado", icone: "cart"))
        try contexto.save()

        try Importacao.gravar(try lote(categorias: ["mercado"]), em: contexto)

        let categorias = try contexto.fetch(FetchDescriptor<Categoria>())
        #expect(categorias.count == 1)
        #expect(categorias.first?.icone == "cart")
    }

    @Test func acentoContinuaDistinguindo() throws {
        try Importacao.gravar(try lote(categorias: ["Saude", "Saúde"]), em: contexto)
        #expect(try contexto.fetchCount(FetchDescriptor<Categoria>()) == 2)
    }

    @Test func importacaoNaoEntraNoDesfazer() throws {
        let desfazer = UndoManager()
        contexto.undoManager = desfazer

        try Importacao.gravar(try lote(categorias: ["Mercado"]), em: contexto)

        #expect(!desfazer.canUndo)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)
    }
}
