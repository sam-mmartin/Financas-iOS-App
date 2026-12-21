//
//  RascunhoDespesaTests.swift
//  finance.app
//
//  Created by Samuel on 07/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoDespesaTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 11, 7)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func novo(data: Date = dia(2026, 12, 5)) -> RascunhoDespesa {
        RascunhoDespesa(despesa: nil, dataInicial: data, agora: agora, calendario: calendario)
    }
    
    private func salvar(_ rascunho: RascunhoDespesa, editando despesa: Despesa? = nil) -> Despesa? {
        rascunho.salvar(editando: despesa, em: contexto, agora: agora, calendario: calendario)
    }
    
    private func despesas() throws -> [Despesa] {
        try contexto.fetch(FetchDescriptor<Despesa>())
    }
    
    private func aluguel() throws -> Despesa {
        let despesa = Despesa(descricao: "Aluguel", valor: d("990"), data: dia(2026, 12, 5), formaPagamento: .pix)
        despesa.lembrete = dia(2026, 12, 5, hora: 9)
        contexto.insert(despesa)
        try contexto.save()
        return despesa
    }
    
    // MARK: - Nova
    
    @Test func novoComecaVazioComOLembretePadrao() {
        let rascunho = novo()
        #expect(rascunho.descricao.isEmpty)
        #expect(rascunho.valor == nil)
        #expect(!rascunho.podeSalvar)
        #expect(rascunho.opcaoLembrete == .umDiaAntes)
        #expect(rascunho.lembrete(calendario: calendario) == dia(2026, 12, 4, hora: 9))
    }
    
    @Test(arguments: [("", "10"), ("   ", "10"), ("Mercado", "0"), ("Mercado", "-5")])
    func naoSalvaSemDescricaoOuValor(descricao: String, valor: String) throws {
        var rascunho = novo()
        rascunho.descricao = descricao
        rascunho.valor = d(valor)
        
        #expect(!rascunho.podeSalvar)
        #expect(salvar(rascunho) == nil)
        #expect(try despesas().isEmpty)
    }
    
    @Test func salvaNovaComTextoLimpoELembrete() throws {
        var rascunho = novo()
        rascunho.descricao = "  Mercado \n"
        rascunho.valor = d("230.50")
        rascunho.forma = .debito
        
        let despesa = try #require(salvar(rascunho))
        
        #expect(despesa.descricao == "Mercado")
        #expect(despesa.formaPagamento == .debito)
        #expect(!despesa.paga)
        #expect(despesa.lembrete == dia(2026, 12, 4, hora: 9))
        #expect(rascunho.vaiAvisar(calendario: calendario))
        #expect(try despesas().count == 1)
    }
    
    @Test func pagaGuardaADataDoPagamentoENaoAvisa() throws {
        var rascunho = novo()
        rascunho.descricao = "Luz"
        rascunho.valor = d("120")
        rascunho.paga = true
        rascunho.dataPagamento = dia(2026, 12, 3)
        
        let despesa = try #require(salvar(rascunho))
        
        #expect(despesa.dataPagamento == dia(2026, 12, 3))
        #expect(!rascunho.vaiAvisar(calendario: calendario))
    }
    
    @Test func lembreteAutomaticoAcompanhaAData() {
        var rascunho = novo()
        rascunho.data = dia(2026, 12, 20)
        #expect(rascunho.lembrete(calendario: calendario) == dia(2026, 12, 19, hora: 9))
    }
    
    // MARK: - Edição
    
    @Test func edicaoReconheceOLembreteEAtualizaSemCriarOutra() throws {
        let original = try aluguel()
        var rascunho = RascunhoDespesa(despesa: original, agora: agora, calendario: calendario)
        #expect(rascunho.opcaoLembrete == .noDia)
        
        rascunho.valor = d("1000")
        rascunho.opcaoLembrete = .nenhum
        _ = salvar(rascunho, editando: original)
        
        #expect(try despesas().count == 1)
        #expect(original.valor == d("1000"))
        #expect(original.lembrete == nil)
    }
    
    @Test func rascunhoNaoTocaNoOriginalAteSalvar() throws {
        let original = try aluguel()
        var rascunho = RascunhoDespesa(despesa: original, agora: agora, calendario: calendario)
        
        rascunho.descricao = "Outra coisa"
        rascunho.valor = d("1")
        
        #expect(original.descricao == "Aluguel")
        #expect(original.valor == d("990"))
    }
    
    @Test func pagoEmSugereADataDaDespesaOuHoje() {
        var rascunho = novo(data: dia(2026, 10, 15))        // agora: 7/11
        rascunho.sugerirDataPagamento(agora: agora)
        #expect(rascunho.dataPagamento == dia(2026, 10, 15))
        
        rascunho.data = dia(2026, 12, 20)                   // despesa futura paga adiantado
        rascunho.sugerirDataPagamento(agora: agora)
        #expect(rascunho.dataPagamento == agora)
    }

    // MARK: - "Pago em" acompanha a data na despesa nova
    
    /// Antes, depois de ligar "Já foi paga", mudar a data não mexia no "Pago em".
    @Test func mudarADataDepoisDeMarcarPagaAcompanhaOPagoEm() {
        var rascunho = novo(data: dia(2026, 12, 5))        // futura: "Pago em" sugere hoje
        rascunho.paga = true
        rascunho.sugerirDataPagamento(agora: agora)
        #expect(rascunho.dataPagamento == agora)
        
        rascunho.data = dia(2026, 10, 15)                   // a pessoa corrige para outubro
        rascunho.acompanharData(agora: agora)
        
        #expect(rascunho.dataPagamento == dia(2026, 10, 15))
    }
    
    @Test func dataFuturaNaDespesaNovaSugereHojeComoPagoEm() {
        var rascunho = novo(data: dia(2026, 10, 15))
        rascunho.data = dia(2026, 12, 20)
        rascunho.acompanharData(agora: agora)
        
        #expect(rascunho.dataPagamento == agora)
    }
    
    @Test func edicaoNaoMexeNoPagoEmAoMudarAData() throws {
        let original = try aluguel()
        var rascunho = RascunhoDespesa(despesa: original, agora: agora, calendario: calendario)
        rascunho.paga = true
        rascunho.dataPagamento = dia(2026, 12, 1)
        
        rascunho.data = dia(2026, 12, 20)
        rascunho.acompanharData(agora: agora)
        
        #expect(rascunho.dataPagamento == dia(2026, 12, 1))
    }
    
    // MARK: - Nome do local
    
    @Test func nomeDoLocalSaiSemEspacosNasPontas() throws {
        var rascunho = novo(data: dia(2026, 11, 7))
        rascunho.descricao = "Café"
        rascunho.valor = d("8")
        rascunho.local = Local(latitude: -23.55, longitude: -46.63, nome: "  Padaria do Zé \n")
        
        let despesa = try #require(rascunho.salvar(editando: nil, em: contexto, agora: agora, calendario: calendario))
        
        #expect(despesa.local?.nome == "Padaria do Zé")
    }
    
    @Test func nomeDoLocalSoComEspacosViraSemNome() throws {
        var rascunho = novo(data: dia(2026, 11, 7))
        rascunho.descricao = "Café"
        rascunho.valor = d("8")
        rascunho.local = Local(latitude: -23.55, longitude: -46.63, nome: "   ")
        
        let despesa = try #require(rascunho.salvar(editando: nil, em: contexto, agora: agora, calendario: calendario))
        
        #expect(despesa.local == Local(latitude: -23.55, longitude: -46.63, nome: nil))
    }
    
    // MARK: - Casas decimais
    
    @Test func valorComTresCasasNaoSalva() throws {
        var rascunho = novo()
        rascunho.descricao = "Mercado"
        rascunho.valor = d("10.005")
        
        #expect(rascunho.valorComCasasDemais)
        #expect(!rascunho.podeSalvar)
        #expect(salvar(rascunho) == nil)
        #expect(try despesas().isEmpty)
    }
    
    @Test func valorComDuasCasasSalva() throws {
        var rascunho = novo()
        rascunho.descricao = "Mercado"
        rascunho.valor = d("10.05")
        
        #expect(!rascunho.valorComCasasDemais)
        #expect(salvar(rascunho)?.valor == d("10.05"))
    }
    
    // MARK: - Conta
    
    private func conta(_ nome: String, _ tipo: TipoConta) -> Conta {
        let nova = Conta(nome: nome, tipo: tipo)
        contexto.insert(nova)
        return nova
    }
    
    @Test func salvaNovaComConta() throws {
        let banco = conta("Banco", .corrente)
        var rascunho = novo()
        rascunho.descricao = "Mercado"
        rascunho.valor = d("230.50")
        rascunho.conta = banco
        
        #expect(try #require(salvar(rascunho)).conta === banco)
    }
    
    @Test func edicaoTrocaEtiraAConta() throws {
        let banco = conta("Banco", .corrente)
        let original = try aluguel()
        original.conta = banco
        
        var rascunho = RascunhoDespesa(despesa: original, agora: agora, calendario: calendario)
        #expect(rascunho.conta === banco)
        
        rascunho.conta = nil
        _ = salvar(rascunho, editando: original)
        #expect(original.conta == nil)
    }
}
