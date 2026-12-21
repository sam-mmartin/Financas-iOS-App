//
//  RascunhoReceitaTests.swift
//  finance.app
//
//  Created by Samuel on 11/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoReceitaTests {
    let container: ModelContainer
    let agora = dia(2026, 11, 7)

    init() throws {
        container = try Banco.emMemoria()
    }

    private var contexto: ModelContext { container.mainContext }

    private func nova(data: Date = dia(2026, 11, 7)) -> RascunhoReceita {
        RascunhoReceita(receita: nil, dataInicial: data, agora: agora)
    }

    @Test func novaDeHojeNasceRecebida() {
        #expect(nova().recebida)
        #expect(nova().dataRecebimento == agora)
    }

    @Test func novaNoFuturoNasceAReceber() {
        #expect(!nova(data: dia(2026, 12, 1)).recebida)
    }

    @Test func mudarADataParaOFuturoDesmarcaRecebida() {
        var rascunho = nova()
        rascunho.data = dia(2026, 12, 20)
        rascunho.acompanharData(agora: agora)

        #expect(!rascunho.recebida)
        #expect(rascunho.dataRecebimento == agora)
    }

    @Test func quemJaEscolheuNaoEhContrariadoPelaData() {
        var rascunho = nova()
        rascunho.definirRecebida(true)
        rascunho.data = dia(2026, 12, 20)
        rascunho.acompanharData(agora: agora)

        #expect(rascunho.recebida)
    }

    @Test func edicaoNaoAcompanhaAData() throws {
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5),
                              origem: .salario, dataRecebimento: dia(2026, 11, 5))
        contexto.insert(salario)
        try contexto.save()

        var rascunho = RascunhoReceita(receita: salario, agora: agora)
        rascunho.data = dia(2026, 12, 20)
        rascunho.acompanharData(agora: agora)

        #expect(rascunho.recebida)
        #expect(rascunho.dataRecebimento == dia(2026, 11, 5))
    }

    @Test func salvaNovaAReceberSemDataDeRecebimento() throws {
        var rascunho = nova(data: dia(2026, 12, 1))
        rascunho.descricao = "  Freela \n"
        rascunho.valor = d("800")

        let receita = try #require(rascunho.salvar(editando: nil, em: contexto))

        #expect(receita.descricao == "Freela")
        #expect(receita.dataRecebimento == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 1)
    }
    
    // MARK: - Compara por dia, não por instante
    
    /// Formulário aberto de outro mês: a data vem ao meio-dia. Escolher hoje,
    /// às 10h, ainda é "hoje" e nasce recebida.
    @Test func dataDeHojeAoMeioDiaAntesDoMeioDiaNasceRecebida() {
        let manha = dia(2026, 11, 7, hora: 10)
        let rascunho = RascunhoReceita(receita: nil, dataInicial: dia(2026, 11, 7), agora: manha,
                                       calendario: calendarioSaoPaulo())
        
        #expect(rascunho.recebida)
        #expect(rascunho.dataRecebimento == manha)
    }
    
    @Test func escolherHojeVindoDeOutroMesMarcaRecebida() {
        let manha = dia(2026, 11, 7, hora: 10)
        var rascunho = RascunhoReceita(receita: nil, dataInicial: dia(2026, 12, 1), agora: manha,
                                       calendario: calendarioSaoPaulo())
        rascunho.data = dia(2026, 11, 7)                    // o DatePicker mantém o meio-dia
        rascunho.acompanharData(agora: manha)
        
        #expect(rascunho.recebida)
    }
    
    @Test func amanhaContinuaAReceberMesmoTarDaNoite() {
        let noite = dia(2026, 11, 7, hora: 23)
        let rascunho = RascunhoReceita(receita: nil, dataInicial: dia(2026, 11, 8), agora: noite,
                                       calendario: calendarioSaoPaulo())
        
        #expect(!rascunho.recebida)
    }
    
    // MARK: - Casas decimais

    @Test func valorComTresCasasNaoSalva() throws {
        var rascunho = nova()
        rascunho.descricao = "Salário"
        rascunho.valor = d("10.005")

        #expect(rascunho.valorComCasasDemais)
        #expect(!rascunho.podeSalvar)
        #expect(rascunho.salvar(editando: nil, em: contexto) == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Receita>()) == 0)
    }

    @Test func valorComDuasCasasSalva() {
        var rascunho = nova()
        rascunho.descricao = "Salário"
        rascunho.valor = d("10.05")

        #expect(rascunho.salvar(editando: nil, em: contexto)?.valor == d("10.05"))
    }
    
    // MARK: - Conta
    
    @Test func salvaNovaComConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        var rascunho = nova()
        rascunho.descricao = "Salário"
        rascunho.valor = d("7300")
        rascunho.conta = banco
        
        #expect(try #require(rascunho.salvar(editando: nil, em: contexto)).conta === banco)
    }
    
    @Test func edicaoTrocaAConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        let poupanca = Conta(nome: "Poupança", tipo: .poupanca)
        contexto.insert(banco)
        contexto.insert(poupanca)
        let salario = Receita(descricao: "Salário", valor: d("7300"), data: dia(2026, 11, 5), origem: .salario)
        salario.conta = banco
        contexto.insert(salario)
        
        var rascunho = RascunhoReceita(receita: salario, agora: agora)
        #expect(rascunho.conta === banco)
        
        rascunho.conta = poupanca
        _ = rascunho.salvar(editando: salario, em: contexto)
        #expect(salario.conta === poupanca)
    }
}
