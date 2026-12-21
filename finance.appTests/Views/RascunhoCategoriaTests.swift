//
//  RascunhoCategoriaTests.swift
//  finance.app
//
//  Created by Samuel on 12/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoCategoriaTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func categoria(_ nome: String, orcamento: Decimal? = nil) -> Categoria {
        let nova = Categoria(nome: nome, orcamentoMensal: orcamento)
        contexto.insert(nova)
        return nova
    }
    
    private func categorias() throws -> Int {
        try contexto.fetchCount(FetchDescriptor<Categoria>())
    }
    
    // MARK: - Nova
    
    @Test func novaComecaVaziaComIconePadrao() {
        let rascunho = RascunhoCategoria(categoria: nil)
        
        #expect(rascunho.nome.isEmpty)
        #expect(rascunho.icone == "tag")
        #expect(rascunho.orcamento == nil)
        #expect(!rascunho.podeSalvar(existentes: []))
    }
    
    @Test func nomeRepetidoSemDistinguirMaiusculasNemEspacos() {
        let mercado = categoria("Mercado")
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "  mercado "
        
        #expect(rascunho.nomeRepetido(em: [mercado]))
        #expect(!rascunho.podeSalvar(existentes: [mercado]))
    }
    
    @Test(arguments: ["0", "-10"])
    func orcamentoZeroOuNegativoEInvalido(valor: String) {
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "Lazer"
        rascunho.orcamento = d(valor)
        
        #expect(rascunho.orcamentoInvalido)
        #expect(!rascunho.podeSalvar(existentes: []))
    }
    
    @Test func semOrcamentoEValido() {
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "Lazer"
        
        #expect(!rascunho.orcamentoInvalido)
        #expect(rascunho.podeSalvar(existentes: []))
    }
    
    @Test func salvaNovaComNomeLimpo() throws {
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "  Pets \n"
        rascunho.icone = "pawprint"
        rascunho.orcamento = d("200")
        
        let nova = try #require(rascunho.salvar(editando: nil, existentes: [], em: contexto))
        
        #expect(nova.nome == "Pets")
        #expect(nova.icone == "pawprint")
        #expect(nova.orcamentoMensal == d("200"))
        #expect(try categorias() == 1)
    }
    
    @Test func naoSalvaComNomeRepetido() throws {
        let mercado = categoria("Mercado")
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "MERCADO"
        
        #expect(rascunho.salvar(editando: nil, existentes: [mercado], em: contexto) == nil)
        #expect(try categorias() == 1)
    }
    
    // MARK: - Edição
    
    @Test func editarMantendoONomeNaoERepetido() {
        let mercado = categoria("Mercado")
        let rascunho = RascunhoCategoria(categoria: mercado)
        
        #expect(!rascunho.nomeRepetido(em: [mercado]))
        #expect(rascunho.podeSalvar(existentes: [mercado]))
    }
    
    @Test func salvarEditandoAtualizaSemCriarOutra() throws {
        let mercado = categoria("Mercado", orcamento: d("800"))
        var rascunho = RascunhoCategoria(categoria: mercado)
        #expect(rascunho.orcamento == d("800"))
        
        rascunho.nome = "Supermercado"
        rascunho.orcamento = nil
        _ = rascunho.salvar(editando: mercado, existentes: [mercado], em: contexto)
        
        #expect(mercado.nome == "Supermercado")
        #expect(mercado.orcamentoMensal == nil)
        #expect(try categorias() == 1)
    }
    
    @Test func rascunhoNaoTocaNaOriginalAteSalvar() {
        let mercado = categoria("Mercado")
        var rascunho = RascunhoCategoria(categoria: mercado)
        rascunho.nome = "Outra coisa"
        
        #expect(mercado.nome == "Mercado")
    }
    
    // MARK: - Casas decimais
    
    @Test func orcamentoComTresCasasNaoSalva() throws {
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "Mercado"
        rascunho.orcamento = d("50.123")
        
        #expect(rascunho.orcamentoComCasasDemais)
        #expect(rascunho.orcamentoInvalido)
        #expect(!rascunho.podeSalvar(existentes: []))
        #expect(rascunho.salvar(editando: nil, existentes: [], em: contexto) == nil)
        #expect(try categorias() == 0)
    }
    
    @Test func orcamentoComDuasCasasSalva() {
        var rascunho = RascunhoCategoria(categoria: nil)
        rascunho.nome = "Mercado"
        rascunho.orcamento = d("50.12")
        
        #expect(!rascunho.orcamentoComCasasDemais)
        #expect(rascunho.salvar(editando: nil, existentes: [], em: contexto)?.orcamentoMensal == d("50.12"))
    }
}
