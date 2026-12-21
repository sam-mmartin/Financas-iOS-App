//
//  RascunhoImportacaoViagemTests.swift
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
@Suite struct RascunhoImportacaoViagemTests {
    let container: ModelContainer
    let hotel = PacoteDespesasViagem.Item(id: UUID(), categoria: "hotel", descricao: "Pousada",
                                          valor: "300", data: dia(2026, 11, 18))
    let pedagio = PacoteDespesasViagem.Item(id: UUID(), categoria: "pedagio", descricao: "Pedágio",
                                            valor: "12.4", data: dia(2026, 11, 19))
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func rascunho() throws -> RascunhoImportacaoViagem {
        let pacote = PacoteDespesasViagem(viagem: .init(chave: 1, nome: "Floripa", rota: "SP -> Floripa"),
                                          despesas: [hotel, pedagio])
        return RascunhoImportacaoViagem(previa: try PreviaImportacaoViagem(pacote, em: contexto))
    }
    
    // MARK: - Seleção
    
    @Test func comecaComTodasAsNovasMarcadas() throws {
        let r = try rascunho()
        #expect(r.selecionada(hotel.id) && r.selecionada(pedagio.id))
        #expect(r.totalSelecionado == d("312.4"))
        #expect(r.podeImportar)
    }
    
    @Test func desmarcarTiraDoTotalEDaImportacao() throws {
        var r = try rascunho()
        r.alternar(hotel.id)
        
        #expect(!r.selecionada(hotel.id))
        #expect(r.totalSelecionado == d("12.4"))
        
        r.marcarTodas(false)
        #expect(!r.podeImportar)
    }
    
    @Test func jaImportadaNaoPodeSerMarcada() throws {
        let gravada = Despesa(descricao: "Pousada", valor: 300, data: dia(2026, 11, 18), formaPagamento: .credito)
        gravada.id = hotel.id
        contexto.insert(gravada)
        try contexto.save()
        
        var r = try rascunho()
        r.alternar(hotel.id)
        
        #expect(!r.selecionada(hotel.id))
        #expect(r.totalSelecionado == d("12.4"))
    }
    
    // MARK: - Categorias
    
    @Test func opcoesSemRepetirEComASugeridaQuandoNaoExiste() throws {
        let r = try rascunho()
        let opcoes = r.opcoesDeCategoria(para: "hotel", existentes: ["Moradia", "viagem", "Lazer"])
        
        #expect(opcoes == ["Lazer", "Moradia", "viagem"])          // "Viagem" já existe como "viagem"
        
        let semViagem = r.opcoesDeCategoria(para: "hotel", existentes: ["Moradia"])
        #expect(semViagem == ["Moradia", "Viagem"])
    }
    
    @Test func categoriaEscolhidaValeNaImportacao() throws {
        var r = try rascunho()
        r.definirCategoria("Moradia", para: "hotel")
        
        #expect(r.opcoes.categoria(para: "hotel") == "Moradia")
        #expect(r.seraCriada("Moradia", existentes: ["Lazer"]))
        #expect(!r.seraCriada("moradia", existentes: ["Moradia"]))
    }
    
    // MARK: - Importar
    
    @Test func importaSoAsMarcadasComAsOpcoes() throws {
        var r = try rascunho()
        r.alternar(pedagio.id)
        r.opcoes.forma = .debito
        
        #expect(try r.importar(em: contexto, agora: dia(2026, 11, 20), calendario: calendarioSaoPaulo()) == 1)
        
        let gravadas = try contexto.fetch(FetchDescriptor<Despesa>())
        #expect(gravadas.map(\.id) == [hotel.id])
        #expect(gravadas.first?.formaPagamento == .debito)
    }
    
    @Test func soAvisaQuandoFicamAPagar() throws {
        var r = try rascunho()
        #expect(!r.vaiAvisar)
        
        r.opcoes.pagas = false
        #expect(r.vaiAvisar)
    }
    
    @Test func sugeridaContinuaNaListaDepoisDeTrocar() throws {
        var r = try rascunho()
        r.definirCategoria("Moradia", para: "hotel")
        #expect(r.opcoesDeCategoria(para: "hotel", existentes: ["Moradia"]) == ["Moradia", "Viagem"])
    }

    @Test func escolhidaUsaAGrafiaQueJaExiste() throws {
        let r = try rascunho()
        #expect(r.categoriaEscolhida(para: "hotel", existentes: ["viagem"]) == "viagem")
        #expect(r.categoriaEscolhida(para: "hotel", existentes: ["Lazer"]) == "Viagem")
    }
    
    // MARK: - Conta
    
    @Test func importarLevaAConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        var r = try rascunho()
        r.opcoes.forma = .debito
        r.conta = banco
        
        try r.importar(em: contexto, agora: dia(2026, 11, 20), calendario: calendarioSaoPaulo())
        
        let gravadas = try contexto.fetch(FetchDescriptor<Despesa>())
        #expect(gravadas.count == 2)
        #expect(gravadas.allSatisfy { $0.conta === banco })
    }
}
