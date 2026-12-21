//
//  RascunhoContaTests.swift
//  finance.app
//
//  Created by Samuel on 19/12/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoContaTests {
    let container: ModelContainer
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func conta(_ nome: String, _ tipo: TipoConta = .corrente, saldo: String = "0") -> Conta {
        let nova = Conta(nome: nome, tipo: tipo, saldoInicial: d(saldo))
        contexto.insert(nova)
        return nova
    }
    
    private func contas() throws -> [Conta] {
        try contexto.fetch(FetchDescriptor<Conta>())
    }
    
    // MARK: - Nova
    
    @Test func novaComecaVaziaComoContaCorrente() {
        let rascunho = RascunhoConta(conta: nil)
        
        #expect(rascunho.nome.isEmpty)
        #expect(rascunho.tipo == .corrente)
        #expect(rascunho.saldoInicial == nil)
        #expect(!rascunho.mudouSaldoInicial)
        #expect(!rascunho.podeSalvar(existentes: []))
    }
    
    @Test func salvaNovaComNomeLimpoESaldoVazioComoZero() throws {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = "  Nubank \n"
        
        let nova = try #require(rascunho.salvar(editando: nil, existentes: [], em: contexto))
        
        #expect(nova.nome == "Nubank")
        #expect(nova.tipo == .corrente)
        #expect(nova.saldoInicial == 0)
        #expect(try contas().count == 1)
    }
    
    @Test func saldoInicialNegativoEhAceito() throws {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = "Cartão"
        rascunho.tipo = .corrente
        rascunho.saldoInicial = d("-450.30")
        
        let nova = try #require(rascunho.salvar(editando: nil, existentes: [], em: contexto))
        
        #expect(nova.saldoInicial == d("-450.30"))
        #expect(nova.tipo == .corrente)
    }
    
    // MARK: - Nome repetido
    
    @Test func mesmoNomeEMesmoTipoEhRepetido() {
        let nubank = conta("Nubank")
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = " nubank "
        
        #expect(rascunho.nomeRepetido(em: [nubank]))
        #expect(!rascunho.podeSalvar(existentes: [nubank]))
    }
    
    @Test func mesmoNomeComOutroTipoPode() {
        let nubank = conta("Nubank", .corrente)
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = "Nubank"
        rascunho.tipo = .poupanca
        
        #expect(!rascunho.nomeRepetido(em: [nubank]))
        #expect(rascunho.podeSalvar(existentes: [nubank]))
    }
    
    @Test func editarMantendoONomeNaoEhRepetido() {
        let nubank = conta("Nubank")
        let rascunho = RascunhoConta(conta: nubank)
        
        #expect(!rascunho.nomeRepetido(em: [nubank]))
        #expect(rascunho.podeSalvar(existentes: [nubank]))
    }
    
    // MARK: - Edição
    
    @Test func salvarEditandoAtualizaSemCriarOutra() throws {
        let banco = conta("Banco", saldo: "1000")
        var rascunho = RascunhoConta(conta: banco)
        rascunho.nome = "Banco do Brasil"
        rascunho.tipo = .poupanca
        rascunho.saldoInicial = d("1200")
        
        _ = rascunho.salvar(editando: banco, existentes: [banco], em: contexto)
        
        #expect(banco.nome == "Banco do Brasil")
        #expect(banco.tipo == .poupanca)
        #expect(banco.saldoInicial == d("1200"))
        #expect(try contas().count == 1)
    }
    
    @Test func avisaQuandoOSaldoInicialMuda() {
        let banco = conta("Banco", saldo: "1000")
        var rascunho = RascunhoConta(conta: banco)
        
        #expect(!rascunho.mudouSaldoInicial)
        
        rascunho.saldoInicial = d("1000.00")
        #expect(!rascunho.mudouSaldoInicial)                 // o mesmo valor
        
        rascunho.saldoInicial = d("900")
        #expect(rascunho.mudouSaldoInicial)
        
        rascunho.saldoInicial = nil                          // vazio vale zero
        #expect(rascunho.mudouSaldoInicial)
    }
    
    @Test func rascunhoNaoTocaNaContaAteSalvar() {
        let banco = conta("Banco")
        var rascunho = RascunhoConta(conta: banco)
        rascunho.nome = "Outro"
        
        #expect(banco.nome == "Banco")
    }
    
    // MARK: - Casas decimais
    
    @Test func saldoComTresCasasNaoSalva() throws {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = "Banco"
        rascunho.saldoInicial = d("10.005")
        
        #expect(rascunho.saldoComCasasDemais)
        #expect(!rascunho.podeSalvar(existentes: []))
        #expect(rascunho.salvar(editando: nil, existentes: [], em: contexto) == nil)
        #expect(try contas().isEmpty)
    }
    
    // MARK: - Rótulo no seletor
    
    @Test func rotuloSoLevaOTipoQuandoONomeSeRepete() {
        let corrente = conta("Nubank", .corrente)
        let cartao = conta("Nubank", .poupanca)
        let carteira = conta("Carteira", .carteira)
        let todas = [corrente, cartao, carteira]
        
        #expect(PickerConta.rotulo(corrente, em: todas) == "Nubank · Conta corrente")
        #expect(PickerConta.rotulo(cartao, em: todas) == "Nubank · Poupança")
        #expect(PickerConta.rotulo(carteira, em: todas) == "Carteira")
    }
    
    // MARK: - Sinal do saldo inicial
    
    @Test func contaNegativaAbreComOInterruptorLigadoEOCampoSemSinal() {
        let banco = conta("Banco", saldo: "-450.30")
        let rascunho = RascunhoConta(conta: banco)
        
        #expect(rascunho.saldoNegativo)
        #expect(rascunho.saldoDigitado == d("450.30"))
        #expect(!rascunho.mudouSaldoInicial)
    }
    
    @Test func digitarComOInterruptorLigadoGravaNegativo() throws {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.nome = "Banco"
        rascunho.saldoNegativo = true
        rascunho.saldoDigitado = d("100")
        
        #expect(rascunho.saldoInicial == d("-100"))
        #expect(try #require(rascunho.salvar(editando: nil, existentes: [], em: contexto)).saldoInicial == d("-100"))
    }
    
    @Test func ligarEDesligarDepoisDeDigitarTrocaOSinal() {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.saldoDigitado = d("100")
        
        rascunho.saldoNegativo = true
        #expect(rascunho.saldoInicial == d("-100"))
        
        rascunho.saldoNegativo = false
        #expect(rascunho.saldoInicial == d("100"))
    }
    
    @Test func campoVazioContinuaVazio() {
        var rascunho = RascunhoConta(conta: nil)
        rascunho.saldoNegativo = true
        
        #expect(rascunho.saldoInicial == nil)
        #expect(rascunho.saldoDigitado == nil)
    }
}
