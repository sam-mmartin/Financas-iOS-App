//
//  DesfazerTests.swift
//  finance.app
//
//  Created by Samuel on 02/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct DesfazerTests {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        container = try Banco.emMemoria()
        context = container.mainContext
        context.insert(Despesa(descricao: "Mercado", valor: d("230.50"),
                               data: .now, formaPagamento: .pix))
        try context.save()
        context.undoManager = UndoManager()   // depois do insert: só a exclusão entra no undo
    }

    private func despesas() throws -> [Despesa] {
        try context.fetch(FetchDescriptor<Despesa>())
    }

    @Test func desfazerRestauraADespesa() throws {
        let despesa = try #require(try despesas().first)
        let exclusao = context.excluirDesfazivel(despesa, descricao: "Excluir despesa")
        #expect(try despesas().isEmpty)

        #expect(context.desfazer(exclusao))
        let restaurada = try #require(try despesas().first)
        #expect(restaurada.descricao == "Mercado")
        #expect(restaurada.valor == d("230.50"))
    }

    @Test func outraExclusaoComOMesmoTextoNaoDesfaz() throws {
        let despesa = try #require(try despesas().first)
        let exclusao = context.excluirDesfazivel(despesa, descricao: "Excluir despesa")
        let outra = ExclusaoDesfazivel(descricao: "Excluir despesa")   // mesmo texto, outra exclusão

        #expect(!context.desfazer(outra))       // antes, o mesmo texto bastava
        #expect(try despesas().isEmpty)

        #expect(context.desfazer(exclusao))
        #expect(try despesas().count == 1)
    }

    @Test func semUndoManagerSoExclui() throws {
        context.undoManager = nil
        let despesa = try #require(try despesas().first)
        let exclusao = context.excluirDesfazivel(despesa, descricao: "Excluir despesa")

        #expect(!context.desfazer(exclusao))
        #expect(try despesas().isEmpty)
    }
    
    @Test func desfazerDevolveRelacoesLocalELembrete() throws {
        context.undoManager = nil

        let mercado = Categoria(nome: "Mercado")
        let aluguel = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                  diaDoMes: 5, inicio: dia(2026, 11, 5))
        context.insert(mercado)
        context.insert(aluguel)

        let despesa = Despesa(descricao: "Aluguel", valor: d("990"), data: dia(2026, 12, 5),
                              formaPagamento: .pix, categoria: mercado)
        despesa.recorrencia = aluguel
        despesa.lembrete = dia(2026, 12, 4, hora: 9)
        despesa.local = Local(latitude: -23.5505, longitude: -46.6333, nome: "Centro")
        context.insert(despesa)
        try context.save()

        let id = despesa.id
        context.undoManager = UndoManager()

        let exclusao = context.excluirDesfazivel(despesa, descricao: "Excluir despesa")
        #expect(context.desfazer(exclusao))

        let restaurada = try #require(try despesas().first { $0.id == id })
        #expect(restaurada.categoria === mercado)
        #expect(restaurada.recorrencia === aluguel)
        #expect(restaurada.lembrete == dia(2026, 12, 4, hora: 9))
        #expect(restaurada.local == Local(latitude: -23.5505, longitude: -46.6333, nome: "Centro"))
    }
}
