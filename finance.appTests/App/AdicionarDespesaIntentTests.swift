//
//  AdicionarDespesaIntentTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import AppIntents
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct AdicionarDespesaIntentTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @Test func despesaAPagarGanhaOLembretePadrao() throws {
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Mercado",
            valor: d("230.50"),
            data: dia(2026, 12, 5),
            forma: .debito,
            categoriaID: nil,
            paga: false,
            em: contexto,
            calendario: calendario,
            agora: dia(2026, 11, 7))
        
        #expect(!despesa.paga)
        #expect(despesa.formaPagamento == .debito)
        #expect(despesa.lembrete == dia(2026, 12, 4, hora: 9))
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)
    }
    
    @Test func despesaPagaFicaPagaNaPropriaData() throws {
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Café",
            valor: d("8"),
            data: dia(2026, 11, 7),
            forma: .pix,
            categoriaID: nil,
            paga: true,
            em: contexto,
            calendario: calendario,
            agora: dia(2026, 11, 7))
        
        #expect(despesa.dataPagamento == dia(2026, 11, 7))
    }
    
    @Test func categoriaPeloIdentificador() throws {
        let mercado = Categoria(nome: "Mercado")
        contexto.insert(mercado)
        try contexto.save()
        
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Compra do mês", valor: d("500"), data: dia(2026, 11, 7), forma: .pix,
            categoriaID: mercado.id, paga: false, em: contexto, calendario: calendario)
        
        #expect(despesa.categoria === mercado)
    }
    
    /// Os títulos do AppEnum são literais (exigência do App Intents); aqui se garante
    /// que continuam iguais aos nomes que o app mostra.
    @Test func titulosDoAtalhoSaoOsNomesDoApp() throws {
        for forma in FormaPagamento.allCases {
            let representacao = try #require(FormaPagamento.caseDisplayRepresentations[forma],
                                             "Falta \(forma) no caseDisplayRepresentations")
            #expect(String(localized: representacao.title) == forma.nome)
        }
    }
    
    @Test func despesaDeHojeATardeFicaSemLembrete() throws {
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Almoço", valor: d("45"), data: dia(2026, 11, 7), forma: .pix,
            categoriaID: nil, paga: false, em: contexto,
            calendario: calendario, agora: dia(2026, 11, 7, hora: 14))
        #expect(despesa.lembrete == nil)
    }
    
    @Test func pagaComDataFuturaGravaOPagamentoAgora() throws {
        let agora = dia(2026, 11, 7)
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Viagem", valor: d("900"), data: dia(2026, 12, 20), forma: .credito,
            categoriaID: nil, paga: true, em: contexto, calendario: calendario, agora: agora)
        
        #expect(despesa.dataPagamento == agora)
    }
    
    /// O lembrete padrão é gravado mesmo na despesa paga (o texto do atalho e o README
    /// dizem isso); quem decide se avisa é o Notificador, que só agenda as a pagar.
    @Test func pagaGuardaOLembreteMasNaoAvisa() throws {
        let agora = dia(2026, 11, 7)
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Viagem", valor: d("900"), data: dia(2026, 12, 20), forma: .credito,
            categoriaID: nil, paga: true, em: contexto, calendario: calendario, agora: agora)
        
        #expect(despesa.paga)
        #expect(despesa.lembrete == dia(2026, 12, 19, hora: 9))
        #expect(try Notificador.pendentes(em: contexto, agora: agora).isEmpty)
    }
    
    // MARK: - Conta
    
    @Test func contaPeloIdentificador() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        try contexto.save()
        
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Mercado", valor: d("200"), data: dia(2026, 11, 7), forma: .debito,
            categoriaID: nil, contaID: banco.id, paga: true, em: contexto, calendario: calendario,
            agora: dia(2026, 11, 7))
        
        #expect(despesa.conta === banco)
        #expect(despesa.formaPagamento == .debito)
    }
    
    @Test func semContaEForaDoCreditoFicaSemConta() throws {
        contexto.insert(Conta(nome: "Cartão", tipo: .corrente))
        try contexto.save()
        
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Café", valor: d("8"), data: dia(2026, 11, 7), forma: .pix,
            categoriaID: nil, paga: true, em: contexto, calendario: calendario, agora: dia(2026, 11, 7))
        
        #expect(despesa.conta == nil)
    }
    
    @Test func creditoSemContaFicaSemConta() throws {
        contexto.insert(Conta(nome: "Banco", tipo: .corrente))
        try contexto.save()
        
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Jantar", valor: d("150"), data: dia(2026, 11, 7), forma: .credito,
            categoriaID: nil, paga: true, em: contexto, calendario: calendario, agora: dia(2026, 11, 7))
        
        #expect(despesa.conta == nil)
        #expect(despesa.formaPagamento == .credito)
    }
    
    /// A fatura: forma crédito, paga pela conta do banco.
    @Test func formaEContaSaoIndependentes() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        try contexto.save()
        
        let despesa = try AdicionarDespesaIntent.gravar(
            descricao: "Fatura Nubank", valor: d("1840.30"), data: dia(2026, 11, 10), forma: .credito,
            categoriaID: nil, contaID: banco.id, paga: true, em: contexto, calendario: calendario,
            agora: dia(2026, 11, 10))
        
        #expect(despesa.conta === banco)
        #expect(despesa.formaPagamento == .credito)
    }
}
