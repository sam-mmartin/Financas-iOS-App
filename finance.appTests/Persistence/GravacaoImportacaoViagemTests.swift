//
//  GravacaoImportacaoViagemTests.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import SwiftData
import Testing
import ContratoViagemFinancas
@testable import finance_app

@MainActor
@Suite struct GravacaoImportacaoViagemTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 11, 20)

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    private func item(_ categoria: String = "hotel",
                      descricao: String = "Pousada",
                      valor: String = "300",
                      data: Date = dia(2026, 11, 18),
                      local: PacoteDespesasViagem.Local? = nil) -> PacoteDespesasViagem.Item {
        .init(id: UUID(), categoria: categoria, descricao: descricao, valor: valor, data: data, local: local)
    }

    private func previa(_ itens: [PacoteDespesasViagem.Item]) throws -> PreviaImportacaoViagem {
        try PreviaImportacaoViagem(.init(viagem: .init(chave: 1, nome: "Floripa", rota: "SP -> Floripa"),
                                         despesas: itens),
                                   em: contexto)
    }

    /// Grava todas as novas, com as opções informadas.
    @discardableResult
    private func gravar(_ previa: PreviaImportacaoViagem,
                        opcoes: OpcoesImportacaoViagem = .init()) throws -> Int {
        try previa.gravar(opcoes: opcoes, selecionados: Set(previa.novas.map(\.id)),
                          em: contexto, agora: agora, calendario: calendario)
    }

    private func despesas() throws -> [Despesa] {
        try contexto.fetch(FetchDescriptor<Despesa>(sortBy: [SortDescriptor(\.data)]))
    }

    // MARK: - Identidade e duplicatas

    @Test func gravaComOIdDoArquivo() throws {
        let hotel = item()
        #expect(try gravar(previa([hotel])) == 1)
        #expect(try despesas().map(\.id) == [hotel.id])
    }

    @Test func importarDeNovoNaoDuplica() throws {
        let itens = [item(), item("pedagio", descricao: "Pedágio", valor: "12.4")]
        try gravar(previa(itens))

        let segunda = try previa(itens)
        #expect(segunda.novas.isEmpty)
        #expect(try gravar(segunda) == 0)
        #expect(try despesas().count == 2)
    }

    @Test func previaDesatualizadaNaoDuplica() throws {
        let mesma = try previa([item()])
        try gravar(mesma)
        #expect(try gravar(mesma) == 0)           // a mesma prévia, gravada duas vezes
        #expect(try despesas().count == 1)
    }

    @Test func soEntramAsSelecionadas() throws {
        let fica = item(), sai = item("pedagio")
        let p = try previa([fica, sai])

        try p.gravar(opcoes: .init(), selecionados: [fica.id], em: contexto, agora: agora, calendario: calendario)

        #expect(try despesas().map(\.id) == [fica.id])
    }

    // MARK: - Categorias

    @Test func categoriaExistenteComOutraGrafiaEhReaproveitada() throws {
        let existente = Categoria(nome: "transporte", icone: "bus")
        contexto.insert(existente)
        try contexto.save()

        try gravar(previa([item("combustivel"), item("pedagio")]))

        #expect(try contexto.fetchCount(FetchDescriptor<Categoria>()) == 1)
        #expect(try despesas().allSatisfy { $0.categoria === existente })
    }

    @Test func viagemEhCriadaUmaVezComIcone() throws {
        try gravar(previa([item("hotel"), item("outros"), item("estacionamento")]))

        let categorias = try contexto.fetch(FetchDescriptor<Categoria>())
        #expect(categorias.map(\.nome) == ["Viagem"])
        #expect(categorias.first?.icone == "suitcase")
    }

    // MARK: - Pagamento e lembrete

    @Test func pagasSemLembrete() throws {
        let passada = item(data: dia(2026, 11, 18))
        let futura = item(data: dia(2026, 12, 5))          // reserva paga adiantado
        try gravar(previa([passada, futura]))

        let gravadas = try despesas()
        #expect(gravadas.map(\.dataPagamento) == [dia(2026, 11, 18), agora])
        #expect(gravadas.allSatisfy { $0.lembrete == nil })
    }

    @Test func aPagarGanhaOLembretePadrao() throws {
        var opcoes = OpcoesImportacaoViagem()
        opcoes.pagas = false

        try gravar(previa([item(data: dia(2026, 12, 5))]), opcoes: opcoes)

        let despesa = try #require(try despesas().first)
        #expect(!despesa.paga)
        #expect(despesa.lembrete == dia(2026, 12, 4, hora: 9))
    }

    // MARK: - Campos

    @Test func descricaoFormaELocal() throws {
        var opcoes = OpcoesImportacaoViagem()
        opcoes.forma = .debito
        let posto = item("combustivel", descricao: "Posto Shell", valor: "230.5",
                         local: .init(latitude: -27.59, longitude: -48.54, nome: " Posto Centro "))

        try gravar(previa([posto]), opcoes: opcoes)

        let despesa = try #require(try despesas().first)
        #expect(despesa.descricao == "Posto Shell · Floripa")
        #expect(despesa.valor == d("230.5"))
        #expect(despesa.formaPagamento == .debito)
        #expect(despesa.local == Local(latitude: -27.59, longitude: -48.54, nome: "Posto Centro"))
    }

    @Test func importacaoNaoEntraNoDesfazer() throws {
        let desfazer = UndoManager()
        contexto.undoManager = desfazer

        try gravar(previa([item()]))

        #expect(!desfazer.canUndo)
        #expect(!contexto.hasChanges)
    }
    
    @Test func depoisDeRestaurarOBackupNadaEntraDeNovo() throws {
        let itens = [item(), item("pedagio", descricao: "Pedágio", valor: "12.4")]
        try gravar(previa(itens))

        // Exporta o backup e restaura num banco novo, como numa troca de aparelho.
        let copia = try Backup(de: contexto)
        let restaurado = try Banco.emMemoria()
        try copia.gravar(em: restaurado.mainContext)

        let mesmoArquivo = PacoteDespesasViagem(viagem: .init(chave: 1, nome: "Floripa", rota: "SP -> Floripa"),
                                                despesas: itens)
        let previa = try PreviaImportacaoViagem(mesmoArquivo, em: restaurado.mainContext)

        #expect(previa.novas.isEmpty)
        #expect(previa.quantasJaImportadas == 2)
    }
    
    // MARK: - Conta
    
    @Test func gravaNaContaEscolhida() throws {
        let cartao = Conta(nome: "Cartão", tipo: .corrente)
        contexto.insert(cartao)
        let p = try previa([item(), item("pedagio")])
        
        try p.gravar(opcoes: .init(), selecionados: Set(p.novas.map(\.id)), conta: cartao,
                     em: contexto, agora: agora, calendario: calendario)
        
        #expect(try despesas().allSatisfy { $0.conta === cartao })
    }
    
    @Test func semContaFicamSemConta() throws {
        try gravar(previa([item()]))
        
        #expect(try despesas().first?.conta == nil)
    }
}
