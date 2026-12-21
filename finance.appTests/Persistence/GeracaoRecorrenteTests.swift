//
//  GeracaoRecorrenteTests.swift
//  finance.app
//
//  Created by Samuel on 05/11/26.
//
import Foundation
import SwiftData
import Testing
@testable import finance_app

@MainActor
@Suite struct GeracaoRecorrenteTests {
    let container: ModelContainer
    let calendario = calendarioSaoPaulo()
    
    init() throws {
        container = try Banco.emMemoria()
    }
    
    private var contexto: ModelContext { container.mainContext }
    
    @discardableResult
    private func gerar(hoje: Date) throws -> Int {
        try GeracaoRecorrente.gerarPendentes(em: contexto, hoje: hoje, calendario: calendario)
    }
    
    private func aluguel(inicio: Date = dia(2026, 11, 5), categoria: Categoria? = nil) -> Recorrencia {
        let recorrencia = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .debito,
                                      diaDoMes: 5, inicio: inicio, categoria: categoria)
        contexto.insert(recorrencia)
        return recorrencia
    }
    
    @Test func geraUmaVezPorMes() throws {
        _ = aluguel()
        #expect(try gerar(hoje: dia(2026, 11, 10)) == 1)
        #expect(try gerar(hoje: dia(2026, 11, 25)) == 0)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)
    }
    
    @Test func lancamentoCopiaARecorrencia() throws {
        let moradia = Categoria(nome: "Moradia")
        contexto.insert(moradia)
        let recorrencia = aluguel(categoria: moradia)
        
        try gerar(hoje: dia(2026, 11, 10))
        let despesa = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        
        #expect(despesa.descricao == "Aluguel")
        #expect(despesa.valor == d("990"))
        #expect(despesa.formaPagamento == .debito)
        #expect(despesa.categoria === moradia)
        #expect(despesa.data == dia(2026, 11, 5))
        #expect(!despesa.paga)
        #expect(despesa.recorrencia === recorrencia)
    }
    
    @Test func lancamentoExcluidoNaoVolta() throws {
        _ = aluguel()
        try gerar(hoje: dia(2026, 11, 10))
        let despesa = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        contexto.delete(despesa)
        try contexto.save()
        
        #expect(try gerar(hoje: dia(2026, 11, 20)) == 0)
    }
    
    @Test func prazoFinalPara() throws {
        let recorrencia = aluguel()
        recorrencia.fim = AgendaRecorrencia.fim(inicio: recorrencia.inicio, totalDeLancamentos: 2, calendario: calendario)
        
        #expect(try gerar(hoje: dia(2027, 3, 10)) == 2)        // novembro e dezembro
        #expect(try gerar(hoje: dia(2027, 4, 10)) == 0)
    }
    
    @Test func encerrarImpedeOsProximos() throws {
        let recorrencia = aluguel()
        try gerar(hoje: dia(2026, 11, 10))
        recorrencia.encerrar(calendario: calendario)
        
        #expect(try gerar(hoje: dia(2027, 1, 10)) == 0)
        #expect(try contexto.fetchCount(FetchDescriptor<Despesa>()) == 1)
    }
    
    @Test func lancamentoNasceComOLembretePadrao() throws {
        _ = aluguel()
        try gerar(hoje: dia(2026, 11, 1))
        let despesa = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        #expect(despesa.lembrete == dia(2026, 11, 4, hora: 9))
    }
    
    @Test func mesGeradoFicaGravadoAoMeioDia() throws {
        let recorrencia = aluguel()
        try gerar(hoje: dia(2026, 11, 10))
        #expect(recorrencia.ultimoMesGerado == dia(2026, 11, 1))
    }
    
    /// Abrir o app no mês novo não pode virar uma ação de desfazer: o aviso de
    /// desfazer é só para a exclusão por swipe.
    @Test func geracaoNaoEntraNoDesfazer() throws {
        contexto.insert(Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .pix,
                                    diaDoMes: 5, inicio: dia(2026, 11, 5)))
        try contexto.save()
        
        // Ligado só agora, com nada pendente: o desfazer registra no
        // processPendingChanges/save, não no insert.
        let desfazer = UndoManager()
        contexto.undoManager = desfazer
        
        let criados = try GeracaoRecorrente.gerarPendentes(em: contexto,
                                                           hoje: dia(2026, 12, 2),
                                                           calendario: calendario)
        
        #expect(criados == 2)
        #expect(!desfazer.canUndo)
        #expect(!contexto.hasChanges)
    }
    
    /// Um início de 2010 (só chega por backup) não cria 200 lançamentos.
    @Test func inicioMuitoAntigoGeraNoMaximoCincoAnos() throws {
        _ = aluguel(inicio: dia(2010, 1, 5))
        #expect(try gerar(hoje: dia(2026, 11, 10)) == 61)       // nov/2021 a nov/2026
    }
    
    // MARK: - Meses anteriores pagos
    
    @Test func recorrenciaNovaComMesesAnterioresPagos() throws {
        let recorrencia = aluguel(inicio: dia(2026, 9, 5))
        
        let criados = try GeracaoRecorrente.gerarPendentes(em: contexto,
                                                           pagasAntesDoMesAtual: recorrencia,
                                                           hoje: dia(2026, 11, 10),
                                                           calendario: calendario)
        
        let despesas = try contexto.fetch(FetchDescriptor<Despesa>(sortBy: [SortDescriptor(\.data)]))
        
        #expect(criados == 3)                                        // set, out e nov
        #expect(despesas.map(\.dataPagamento) == [dia(2026, 9, 5), dia(2026, 10, 5), nil])
        #expect(despesas.prefix(2).allSatisfy { $0.lembrete == nil })
    }
    
    @Test func mesAtualContinuaAPagarComLembrete() throws {
        let recorrencia = aluguel(inicio: dia(2026, 10, 5))
        
        try GeracaoRecorrente.gerarPendentes(em: contexto,
                                             pagasAntesDoMesAtual: recorrencia,
                                             hoje: dia(2026, 11, 1),
                                             calendario: calendario)
        
        let novembro = try #require(try contexto.fetch(FetchDescriptor<Despesa>())
            .first { $0.data == dia(2026, 11, 5) })
        
        #expect(!novembro.paga)
        #expect(novembro.lembrete == dia(2026, 11, 4, hora: 9))
    }
    
    @Test func outrasRecorrenciasContinuamAPagar() throws {
        let nova = aluguel(inicio: dia(2026, 9, 5))
        let internet = Recorrencia(descricao: "Internet", valor: d("110"), formaPagamento: .pix,
                                   diaDoMes: 10, inicio: dia(2026, 10, 10))
        contexto.insert(internet)
        
        try GeracaoRecorrente.gerarPendentes(em: contexto,
                                             pagasAntesDoMesAtual: nova,
                                             hoje: dia(2026, 11, 20),
                                             calendario: calendario)
        
        let daInternet = try contexto.fetch(FetchDescriptor<Despesa>())
            .filter { $0.recorrencia === internet }
        
        #expect(daInternet.count == 2)                               // out e nov
        #expect(daInternet.allSatisfy { !$0.paga })
    }
    
    @Test func lancamentoHerdaAContaDaRecorrencia() throws {
        let banco = Conta(nome: "Banco", tipo: .corrente)
        contexto.insert(banco)
        let recorrencia = aluguel()
        recorrencia.conta = banco
        
        try gerar(hoje: dia(2026, 11, 10))
        
        let despesa = try #require(try contexto.fetch(FetchDescriptor<Despesa>()).first)
        #expect(despesa.conta === banco)
    }
    
    @Test func recorrenciaSemContaGeraSemConta() throws {
        _ = aluguel()
        
        try gerar(hoje: dia(2026, 11, 10))
        
        #expect(try contexto.fetch(FetchDescriptor<Despesa>()).first?.conta == nil)
    }
    
    @Test func doisAparelhosGeramOLancamentoComOMesmoId() throws {
        let recorrencia = aluguel()
        try gerar(hoje: dia(2026, 11, 10))
        
        let outro = try Banco.emMemoria()
        let copia = Recorrencia(descricao: "Aluguel", valor: d("990"), formaPagamento: .debito,
                                diaDoMes: 5, inicio: dia(2026, 11, 5))
        copia.id = recorrencia.id
        outro.mainContext.insert(copia)
        try GeracaoRecorrente.gerarPendentes(em: outro.mainContext,
                                             hoje: dia(2026, 11, 20),
                                             calendario: calendario)
        
        let daqui = try contexto.fetch(FetchDescriptor<Despesa>()).map(\.id)
        let deLa = try outro.mainContext.fetch(FetchDescriptor<Despesa>()).map(\.id)
        #expect(daqui == deLa)
    }
}
