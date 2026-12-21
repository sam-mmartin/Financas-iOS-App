//
//  RascunhoRecorrenciaTests.swift
//  finance.app
//
//  Created by Samuel on 09/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct RascunhoRecorrenciaTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    let agora = dia(2026, 11, 7)
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    private func rascunho(_ recorrencia: Recorrencia? = nil) -> RascunhoRecorrencia {
        RascunhoRecorrencia(recorrencia: recorrencia, agora: agora, calendario: calendario)
    }
    
    private func salvar(_ rascunho: RascunhoRecorrencia, editando recorrencia: Recorrencia? = nil) -> Recorrencia? {
        rascunho.salvar(editando: recorrencia, em: contexto, calendario: calendario)
    }
    
    private func aluguel(inicio: Date) -> Recorrencia {
        let recorrencia = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                      diaDoMes: 5, inicio: inicio)
        contexto.insert(recorrencia)
        return recorrencia
    }
    
    // MARK: - Nova
    
    @Test func novaComecaVaziaESemPrazo() {
        let nova = rascunho()
        
        #expect(!nova.podeSalvar)
        #expect(nova.inicio == agora)
        #expect(!nova.temPrazo)
        #expect(nova.total == 12)
        #expect(!nova.encerrada)
    }
    
    @Test(arguments: [("", "10"), ("   ", "10"), ("Aluguel", "0"), ("Aluguel", "-5")])
    func naoSalvaSemDescricaoOuValor(descricao: String, valor: String) throws {
        var nova = rascunho()
        nova.descricao = descricao
        nova.valor = d(valor)
        
        #expect(salvar(nova) == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Recorrencia>()) == 0)
    }
    
    @Test func salvaNovaComPrazoPeloTotal() throws {
        var nova = rascunho()
        nova.descricao = "  Empréstimo \n"
        nova.valor = d("500")
        nova.forma = .boleto
        nova.inicio = dia(2026, 11, 5)
        nova.temPrazo = true
        nova.total = 3
        
        let recorrencia = try #require(salvar(nova))
        
        #expect(recorrencia.descricao == "Empréstimo")
        #expect(recorrencia.formaPagamento == .boleto)
        #expect(recorrencia.diaDoMes == 5)
        #expect(recorrencia.fim == dia(2027, 1, 1))          // novembro, dezembro e janeiro
        #expect(try contexto.fetchCount(FetchDescriptor<Recorrencia>()) == 1)
    }
    
    @Test func semPrazoNaoTemFim() throws {
        var nova = rascunho()
        nova.descricao = "Aluguel"
        nova.valor = d("990")
        
        #expect(try #require(salvar(nova)).fim == nil)
    }
    
    // MARK: - Edição
    
    @Test func edicaoLeOPrazoComoTotalEAtualizaSemCriarOutra() throws {
        let original = aluguel(inicio: dia(2026, 11, 5))
        original.fim = AgendaRecorrencia.fim(inicio: original.inicio, totalDeLancamentos: 3, calendario: calendario)
        
        var edicao = rascunho(original)
        #expect(edicao.temPrazo)
        #expect(edicao.total == 3)
        
        edicao.valor = d("1000")
        edicao.total = 6
        _ = salvar(edicao, editando: original)
        
        #expect(original.valor == d("1000"))
        #expect(original.fim == dia(2027, 4, 1))
        #expect(try contexto.fetchCount(FetchDescriptor<Recorrencia>()) == 1)
    }
    
    // MARK: - Encerrada
    
    /// Antes, bastava abrir e salvar para o prazo ser regravado e a recorrência voltar.
    @Test func encerradaAntesDoPrimeiroLancamentoNaoVoltaAoSalvar() throws {
        let original = aluguel(inicio: dia(2026, 12, 5))
        original.encerrar(calendario: calendario)
        let fim = original.fim
        
        var edicao = rascunho(original)
        #expect(edicao.encerrada)
        
        edicao.descricao = "Aluguel antigo"
        _ = salvar(edicao, editando: original)
        
        #expect(original.descricao == "Aluguel antigo")
        #expect(original.fim == fim)
        #expect(try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: dia(2027, 3, 10), calendario: calendario) == 0)
    }
    
    /// Antes, no mês do encerramento o prazo continuava editável.
    @Test func encerradaNoMesJaGeradoNaoReabre() throws {
        let original = aluguel(inicio: dia(2026, 9, 5))
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: agora, calendario: calendario)
        original.encerrar(calendario: calendario)
        let fim = original.fim
        
        var edicao = rascunho(original)
        #expect(edicao.encerrada)
        
        edicao.temPrazo = false                               // tentaria tirar o prazo
        edicao.inicio = dia(2026, 6, 5)                       // e antecipar o início
        _ = salvar(edicao, editando: original)
        
        #expect(original.fim == fim)
        #expect(original.inicio == dia(2026, 9, 5))
    }
    
    // MARK: - Limite da data
    
    @Test func inicioMinimoEhCincoAnosAtrasOuOInicioQueJaExiste() {
        #expect(rascunho().inicioMinimo == dia(2021, 11, 1, hora: 0))
        
        let antiga = aluguel(inicio: dia(2019, 3, 5))
        #expect(rascunho(antiga).inicioMinimo == dia(2019, 3, 5))
    }
    
    @Test func adiarOInicioDescontaAsParcelasJaLancadas() throws {
        let original = aluguel(inicio: dia(2026, 9, 5))
        original.fim = AgendaRecorrencia.fim(inicio: original.inicio, totalDeLancamentos: 6, calendario: calendario)
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: agora, calendario: calendario)   // set, out e nov

        var edicao = rascunho(original)
        edicao.inicio = dia(2027, 1, 5)
        _ = salvar(edicao, editando: original)

        #expect(original.fim == dia(2027, 3, 1))          // faltavam 3: jan, fev e mar
    }
    
    // MARK: - Rótulo do prazo
    
    @Test func rotuloSemAdiarMostraSoOTotal() throws {
        let original = aluguel(inicio: dia(2026, 9, 5))
        original.fim = AgendaRecorrencia.fim(inicio: original.inicio, totalDeLancamentos: 6, calendario: calendario)
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: agora, calendario: calendario)   // set, out e nov
        
        let edicao = rascunho(original)
        
        #expect(edicao.faltamComInicioAdiado(calendario: calendario) == nil)
        #expect(edicao.rotuloDoTotal(calendario: calendario) == "6 lançamento(s)")
    }
    
    /// Antes, o Stepper dizia "6" enquanto "Último lançamento" já contava só os 3 que faltam.
    @Test func rotuloComInicioAdiadoMostraOQueFalta() throws {
        let original = aluguel(inicio: dia(2026, 9, 5))
        original.fim = AgendaRecorrencia.fim(inicio: original.inicio, totalDeLancamentos: 6, calendario: calendario)
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: agora, calendario: calendario)   // set, out e nov
        
        var edicao = rascunho(original)
        edicao.inicio = dia(2027, 1, 5)
        
        #expect(edicao.faltamComInicioAdiado(calendario: calendario) == 3)
        #expect(edicao.rotuloDoTotal(calendario: calendario) == "6 lançamento(s), faltam 3")
    }
    
    // MARK: - Casas decimais
    
    @Test func valorComTresCasasNaoSalva() throws {
        var nova = rascunho()
        nova.descricao = "Aluguel"
        nova.valor = d("990.005")
        
        #expect(nova.valorComCasasDemais)
        #expect(!nova.podeSalvar)
        #expect(salvar(nova) == nil)
        #expect(try contexto.fetchCount(FetchDescriptor<Recorrencia>()) == 0)
    }
    
    @Test func valorComDuasCasasSalva() {
        var nova = rascunho()
        nova.descricao = "Aluguel"
        nova.valor = d("990.05")
        
        #expect(salvar(nova)?.valor == d("990.05"))
    }
    
    // MARK: - Meses anteriores
    
    @Test func inicioNoMesAtualNaoTemMesesAnteriores() {
        let nova = rascunho()                                    // início: hoje
        
        #expect(!nova.temMesesAnteriores(hoje: agora, calendario: calendario))
        #expect(nova.mesesAnteriores(hoje: agora, calendario: calendario) == 0)
        #expect(!nova.pagaMesesAnteriores(hoje: agora, calendario: calendario))
        #expect(nova.rodapeMesesAnteriores(hoje: agora, calendario: calendario) == nil)
    }
    
    @Test func inicioNoPassadoContaOsMesesAntesDoAtual() {
        var nova = rascunho()
        nova.inicio = dia(2026, 9, 5)
        
        #expect(nova.temMesesAnteriores(hoje: agora, calendario: calendario))
        #expect(nova.mesesAnteriores(hoje: agora, calendario: calendario) == 2)       // set e out
        #expect(nova.pagaMesesAnteriores(hoje: agora, calendario: calendario))         // começa ligada
        #expect(nova.rodapeMesesAnteriores(hoje: agora, calendario: calendario)
                == "Os 2 lançamentos antes deste mês entram pagos.")
    }
    
    @Test func desligarDeixaAPagar() {
        var nova = rascunho()
        nova.inicio = dia(2026, 10, 5)
        nova.pagarMesesAnteriores = false
        
        #expect(!nova.pagaMesesAnteriores(hoje: agora, calendario: calendario))
        #expect(nova.rodapeMesesAnteriores(hoje: agora, calendario: calendario)
                == "1 lançamento antes deste mês entra a pagar.")
    }
    
    @Test func prazoLimitaOsMesesAnteriores() {
        var nova = rascunho()
        nova.inicio = dia(2026, 8, 5)
        nova.temPrazo = true
        nova.total = 2                                           // ago e set
        
        #expect(nova.mesesAnteriores(hoje: agora, calendario: calendario) == 2)
    }
    
    @Test func trazerOInicioParaEsteMesDesativaAOpcao() {
        var nova = rascunho()
        nova.inicio = dia(2026, 9, 5)
        nova.pagarMesesAnteriores = true
        nova.inicio = dia(2026, 11, 5)
        
        #expect(!nova.pagaMesesAnteriores(hoje: agora, calendario: calendario))
    }
    
    @Test func edicaoNaoOfereceAOpcao() {
        let original = aluguel(inicio: dia(2026, 9, 5))
        let edicao = rascunho(original)
        
        #expect(!edicao.temMesesAnteriores(hoje: agora, calendario: calendario))
        #expect(!edicao.pagaMesesAnteriores(hoje: agora, calendario: calendario))
    }
    
    // MARK: - Conta
    
    @Test func salvaNovaComContaEOsLancamentosHerdam() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        var nova = rascunho()
        nova.descricao = "Aluguel"
        nova.valor = d("990")
        nova.inicio = dia(2026, 11, 5)
        nova.conta = banco
        
        let recorrencia = try #require(salvar(nova))
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: agora, calendario: calendario)
        
        #expect(recorrencia.conta === banco)
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).first?.conta === banco)
    }
    
    @Test func encerradaAindaTrocaAConta() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        let original = aluguel(inicio: dia(2026, 12, 5))
        original.encerrar(calendario: calendario)
        
        var edicao = rascunho(original)
        edicao.conta = banco
        _ = salvar(edicao, editando: original)
        
        #expect(original.conta === banco)
    }
}
