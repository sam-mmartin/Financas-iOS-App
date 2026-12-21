//
//  ImportacaoViagemTests.swift
//  finance.app
//
//  Created by Samuel on 21/11/26.
//
import Foundation
import Testing
import ContratoViagemFinancas
@testable import finance_app

@Suite struct ImportacaoViagemTests {
    private let viagem = PacoteDespesasViagem.Viagem(chave: 1, nome: "Floripa", rota: "SP -> Floripa")
    
    private func item(_ descricao: String, categoria: String = "outros") -> PacoteDespesasViagem.Item {
        .init(id: UUID(), categoria: categoria, descricao: descricao, valor: "10", data: dia(2026, 11, 20))
    }
    
    // MARK: - Categorias
    
    @Test(arguments: [("combustivel", "Transporte"), ("pedagio", "Transporte"),
                      ("alimentacao", "Alimentação"), ("hotel", "Viagem"), ("outros", "Viagem")])
    func mapaPadrao(codigo: String, esperado: String) {
        #expect(OpcoesImportacaoViagem().categoria(para: codigo) == esperado)
    }
    
    @Test func codigoDesconhecidoVaiParaViagem() {
        #expect(OpcoesImportacaoViagem().categoria(para: "estacionamento") == "Viagem")
    }
    
    @Test func escolhaDaPessoaVale() {
        var opcoes = OpcoesImportacaoViagem()
        opcoes.categorias["hotel"] = "Moradia"
        #expect(opcoes.categoria(para: "hotel") == "Moradia")
    }
    
    @Test(arguments: [("Viagem", "suitcase"), ("viagem", "suitcase"), ("Transporte", "car"),
                      ("Alimentação", "fork.knife"), ("Lazer", "tag")])
    func iconeDaCategoriaNova(nome: String, esperado: String) {
        #expect(MapaCategorias.icone(paraNovaCategoria: nome) == esperado)
    }
    
    @Test func nomesDeOrigem() {
        #expect(MapaCategorias.nomeDeOrigem("pedagio") == "Pedágio")
        #expect(MapaCategorias.nomeDeOrigem("estacionamento") == "Estacionamento")
    }
    
    // MARK: - Descrição
    
    @Test func descricaoLevaONomeDaViagem() {
        #expect(OpcoesImportacaoViagem().descricao(de: item(" Posto Shell "), viagem: viagem)
                == "Posto Shell · Floripa")
    }
    
    @Test func descricaoSemONomeDaViagem() {
        var opcoes = OpcoesImportacaoViagem()
        opcoes.nomeDaViagemNaDescricao = false
        #expect(opcoes.descricao(de: item("Posto Shell"), viagem: viagem) == "Posto Shell")
    }
    
    @Test func padroesDaFaseZero() {
        let opcoes = OpcoesImportacaoViagem()
        #expect(opcoes.forma == .pix)
        #expect(opcoes.pagas)
        #expect(opcoes.nomeDaViagemNaDescricao)
    }
    
    // MARK: - Aviso do crédito
    
    @Test func semAvisoForaDoCredito() {
        var opcoes = OpcoesImportacaoViagem()
        #expect(opcoes.avisoDoCredito == nil)                // PIX, o padrão
        
        opcoes.forma = .debito
        #expect(opcoes.avisoDoCredito == nil)
    }
    
    @Test func creditoAvisaQueAsDespesasEstaoNaFatura() throws {
        var opcoes = OpcoesImportacaoViagem()
        opcoes.forma = .credito
        
        let aviso = try #require(opcoes.avisoDoCredito)
        #expect(aviso.contains("fatura"))
        #expect(aviso.contains("duas vezes"))
    }
}
